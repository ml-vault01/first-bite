import SwiftUI
import AVFoundation
import AudioToolbox

enum VoiceCommand {
    case next, back, repeatStep, startTimer
}

/// The recipe currently being cooked in Cook Mode. Shared so Siri can move through the steps.
@MainActor
@Observable
final class CookSession {
    static let shared = CookSession()

    private(set) var recipe: Recipe?
    /// 0 = ingredients, 1...steps.count = steps, steps.count + 1 = done.
    var page = 0
    var checkedIngredients: Set<Int> = []
    var readAloud = true { didSet { if !readAloud { synth.stopSpeaking(at: .immediate) } } }

    private(set) var listening = false
    private(set) var lastHeard: String?
    var voiceError: String?

    private(set) var timerEnd: Date?
    private(set) var timerLabel = ""
    var timerFinished = false

    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var listener: VoiceCommandListener?
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var silenceNextPageChange = false
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?

    var isActive: Bool { recipe != nil }
    var stepCount: Int { recipe?.steps.count ?? 0 }
    var lastPage: Int { stepCount + 1 }
    var stepIndex: Int? { page >= 1 && page <= stepCount ? page - 1 : nil }
    var currentStep: String? { stepIndex.flatMap { recipe?.steps[$0] } }
    var currentStepTimer: Int? { currentStep.flatMap(Self.timerSeconds(in:)) }

    /// What gets read aloud (or spoken by Siri) for the current page.
    var spokenText: String {
        guard let recipe else { return "" }
        if page == 0 { return "Let's make \(recipe.name). First, gather your \(recipe.ingredients.count) ingredients. Say next when you're ready." }
        if let i = stepIndex { return "Step \(i + 1) of \(stepCount). \(recipe.steps[i])" }
        return "That was the last step. Enjoy your \(recipe.name)!"
    }

    // MARK: Lifecycle

    func start(_ recipe: Recipe) {
        end()
        self.recipe = recipe
        page = 0
        checkedIngredients = []
        timerFinished = false
        configureAudio(record: false)
        UIApplication.shared.isIdleTimerDisabled = true
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue
            Task { @MainActor in if ended { self?.resumeListeningAfterInterruption() } }
        }
        speakCurrent()
    }

    func end() {
        stopListening()
        synth.stopSpeaking(at: .immediate)
        cancelTimer()
        timerFinished = false
        recipe = nil
        if let interruptionObserver { NotificationCenter.default.removeObserver(interruptionObserver) }
        interruptionObserver = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: Moving through steps

    func next() { if isActive, page < lastPage { page += 1 } }
    func back() { if isActive, page > 0 { page -= 1 } }

    /// Called by the view whenever the page changes (buttons, swipes, voice or Siri).
    func pageDidChange() {
        if silenceNextPageChange { silenceNextPageChange = false; return }
        speakCurrent()
    }

    func speakCurrent(force: Bool = false) {
        guard isActive, readAloud || force else { return }
        say(spokenText)
    }

    private func say(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.48
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        synth.speak(utterance)
    }

    // MARK: Timers

    func startCurrentStepTimer() -> Bool {
        guard let seconds = currentStepTimer, let i = stepIndex else { return false }
        startTimer(seconds: seconds, label: "Step \(i + 1) · \(Self.format(seconds))")
        return true
    }

    func startTimer(seconds: Int, label: String) {
        timerTask?.cancel()
        timerLabel = label
        timerFinished = false
        timerEnd = Date().addingTimeInterval(TimeInterval(seconds))
        timerTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.timerDone()
        }
    }

    func cancelTimer() {
        timerTask?.cancel()
        timerTask = nil
        timerEnd = nil
    }

    private func timerDone() {
        timerEnd = nil
        timerFinished = true
        AudioServicesPlayAlertSound(SystemSoundID(1005))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        say("Time's up! \(timerLabel) is done.")
    }

    /// Finds the first cooking time in a step, like "15 minutes" or "3–4 minutes" (uses the longer time).
    static func timerSeconds(in text: String) -> Int? {
        let pattern = #"(\d+)(?:\s*[–-]\s*(\d+))?\s*(seconds?|minutes?|mins?|hours?|hrs?)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func group(_ i: Int) -> String? {
            let r = match.range(at: i)
            return r.location == NSNotFound ? nil : (text as NSString).substring(with: r)
        }
        guard let amount = Int(group(2) ?? group(1) ?? ""), let unit = group(3)?.lowercased() else { return nil }
        if unit.hasPrefix("s") { return amount }
        if unit.hasPrefix("h") { return amount * 3600 }
        return amount * 60
    }

    static func format(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds) sec" }
        if seconds % 60 == 0 { return "\(seconds / 60) min" }
        return "\(seconds / 60) min \(seconds % 60) sec"
    }

    // MARK: Hands-free voice commands

    func toggleListening() async {
        if listening { stopListening() } else { await startListening() }
    }

    func startListening() async {
        let listener = self.listener ?? VoiceCommandListener { [weak self] command, word in
            self?.handleVoice(command, heard: word)
        }
        self.listener = listener
        guard await listener.requestAuthorization() else {
            voiceError = "To use hands-free mode, allow Microphone and Speech Recognition for First Bite in the Settings app."
            return
        }
        do {
            configureAudio(record: true)
            try listener.start()
            listening = true
            voiceError = nil
        } catch {
            configureAudio(record: false)
            voiceError = "Hands-free mode isn't available right now. \(error.localizedDescription)"
        }
    }

    func stopListening() {
        listener?.stop()
        if listening { configureAudio(record: false) }
        listening = false
        lastHeard = nil
    }

    private func resumeListeningAfterInterruption() {
        guard listening, let listener else { return }
        listener.stop()
        configureAudio(record: true)
        do { try listener.start() } catch { listening = false }
    }

    private func handleVoice(_ command: VoiceCommand, heard word: String) {
        lastHeard = word
        perform(command, fromSiri: false)
    }

    /// Runs a command from the in-app mic or from Siri. Returns what Siri should say back.
    @discardableResult
    func perform(_ command: VoiceCommand, fromSiri: Bool) -> String {
        guard isActive else {
            return "Open a recipe in First Bite and tap Start cooking, then ask me again."
        }
        // Siri reads the step itself, so don't also read it in the app.
        switch command {
        case .next:
            guard page < lastPage else { return "You're on the last step. Enjoy your \(recipe!.name)!" }
            silenceNextPageChange = fromSiri
            next()
            return spokenText
        case .back:
            guard page > 0 else { return "You're at the start. \(spokenText)" }
            silenceNextPageChange = fromSiri
            back()
            return spokenText
        case .repeatStep:
            if !fromSiri { speakCurrent(force: true) }
            return spokenText
        case .startTimer:
            if startCurrentStepTimer() {
                if !fromSiri { say("Started a \(timerLabel.components(separatedBy: " · ").last ?? "") timer.") }
                return "Started a \(Self.format(currentStepTimer ?? 0)) timer."
            }
            if !fromSiri { say("This step doesn't have a timer.") }
            return "This step doesn't have a timer."
        }
    }

    private func configureAudio(record: Bool) {
        let session = AVAudioSession.sharedInstance()
        if record {
            try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .duckOthers])
        } else {
            try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try? session.setActive(true)
    }
}
