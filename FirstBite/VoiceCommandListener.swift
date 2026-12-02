import Foundation
import Speech
import AVFoundation

/// Passes microphone audio to whichever recognition request is current. Called on the audio thread.
private final class AudioBufferSink: @unchecked Sendable {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    func set(_ request: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock(); self.request = request; lock.unlock()
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); request?.append(buffer); lock.unlock()
    }
}

/// Listens for short spoken commands ("next", "back", "repeat", "timer") while cooking.
@MainActor
final class VoiceCommandListener {
    enum ListenerError: LocalizedError {
        case unavailable, noMicrophone
        var errorDescription: String? {
            switch self {
            case .unavailable: "Speech recognition isn't available on this device."
            case .noMicrophone: "No microphone was found."
            }
        }
    }

    private let onCommand: (VoiceCommand, String) -> Void
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let engine = AVAudioEngine()
    private let sink = AudioBufferSink()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var generation = 0
    private var processedWords = 0
    private var running = false
    private var lastCommandAt = Date.distantPast

    init(onCommand: @escaping (VoiceCommand, String) -> Void) {
        self.onCommand = onCommand
    }

    func requestAuthorization() async -> Bool {
        let speechAllowed: Bool = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        guard speechAllowed else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    func start() throws {
        guard let recognizer, recognizer.isAvailable else { throw ListenerError.unavailable }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListenerError.noMicrophone }
        input.removeTap(onBus: 0)
        let sink = self.sink
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in sink.append(buffer) }
        engine.prepare()
        try engine.start()
        running = true
        beginRecognition()
    }

    func stop() {
        running = false
        generation += 1
        task?.cancel()
        task = nil
        request?.endAudio()
        request = nil
        sink.set(nil)
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
    }

    /// Starts a fresh transcript, so old words can't trigger a command twice.
    private func beginRecognition() {
        guard running, let recognizer else { return }
        generation += 1
        let current = generation
        task?.cancel()
        request?.endAudio()

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .confirmation
        request.contextualStrings = ["next", "back", "repeat", "timer"]
        if recognizer.supportsOnDeviceRecognition { request.requiresOnDeviceRecognition = true }
        self.request = request
        sink.set(request)
        processedWords = 0

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let words = result?.bestTranscription.segments.map(\.substring) ?? []
            let finished = error != nil || (result?.isFinal ?? false)
            Task { @MainActor in
                self?.process(words: words, finished: finished, generation: current)
            }
        }
    }

    private func process(words: [String], finished: Bool, generation: Int) {
        guard running, generation == self.generation else { return }
        if words.count > processedWords {
            let newWords = words[processedWords...]
            processedWords = words.count
            for word in newWords {
                guard let command = Self.command(for: word) else { continue }
                guard Date().timeIntervalSince(lastCommandAt) > 1 else { continue }
                lastCommandAt = Date()
                onCommand(command, word.lowercased())
                beginRecognition()
                return
            }
        }
        if finished {
            // Recognition tasks end after a pause or about a minute; start a new one after a short delay.
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(400))
                guard let self, generation == self.generation else { return }
                self.beginRecognition()
            }
        }
    }

    static func command(for word: String) -> VoiceCommand? {
        switch word.lowercased().trimmingCharacters(in: .punctuationCharacters) {
        case "next", "forward", "continue", "skip": .next
        case "back", "previous", "backward", "backwards": .back
        case "repeat", "again": .repeatStep
        case "timer": .startTimer
        default: nil
        }
    }
}
