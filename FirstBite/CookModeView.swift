import SwiftUI

/// Full-screen, step-by-step cooking view with big text, timers, read-aloud and hands-free voice control.
struct CookModeView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe

    var body: some View {
        @Bindable var session = CookSession.shared

        VStack(spacing: 0) {
            header
            ProgressView(value: Double(session.page), total: Double(max(session.lastPage, 1)))
                .tint(Theme.accent)
                .padding(.horizontal, 20)
                .accessibilityLabel("Progress")
            timerBanner

            TabView(selection: $session.page) {
                IngredientsPage(recipe: recipe).tag(0)
                ForEach(Array(recipe.steps.enumerated()), id: \.offset) { i, step in
                    StepPage(number: i + 1, total: recipe.steps.count, text: step).tag(i + 1)
                }
                DonePage(recipe: recipe) { dismiss() }.tag(recipe.steps.count + 1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: session.page)

            voiceStatus
            controls
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear { CookSession.shared.start(recipe) }
        .onDisappear {
            CookSession.shared.end()
            UIApplication.shared.isIdleTimerDisabled = state.keepScreenOn
        }
        .onChange(of: session.page) { CookSession.shared.pageDidChange() }
    }

    // MARK: Header

    private var header: some View {
        let session = CookSession.shared
        return HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.title3.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: Circle())
            }
            .accessibilityLabel("Exit cook mode")

            VStack(spacing: 2) {
                Text(recipe.name).font(.serif(.headline, weight: .semibold)).lineLimit(1)
                Text(pageLabel).font(.caption).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)

            Button { session.readAloud.toggle() } label: {
                Image(systemName: session.readAloud ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: Circle())
            }
            .accessibilityLabel(session.readAloud ? "Turn off read aloud" : "Turn on read aloud")
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private var pageLabel: String {
        let session = CookSession.shared
        if session.page == 0 { return "Ingredients" }
        if let i = session.stepIndex { return "Step \(i + 1) of \(session.stepCount)" }
        return "Done"
    }

    // MARK: Timer

    @ViewBuilder
    private var timerBanner: some View {
        let session = CookSession.shared
        if let end = session.timerEnd {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, Int(end.timeIntervalSince(context.date).rounded(.up)))
                HStack(spacing: 12) {
                    Image(systemName: "timer").font(.title2)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                            .font(.title2.weight(.bold)).monospacedDigit()
                        Text(session.timerLabel).font(.caption)
                    }
                    Spacer()
                    Button("Cancel") { session.cancelTimer() }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Color(hex: 0x4E7F33), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityElement(children: .combine)
            }
            .padding(.horizontal, 20).padding(.top, 10)
        } else if session.timerFinished {
            HStack(spacing: 12) {
                Image(systemName: "bell.fill").font(.title2)
                Text("Time's up! \(session.timerLabel)").font(.headline)
                Spacer()
                Button("OK") { session.timerFinished = false }
                    .font(.headline).frame(minWidth: 44, minHeight: 44)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 20).padding(.top, 10)
        }
    }

    // MARK: Voice

    @ViewBuilder
    private var voiceStatus: some View {
        let session = CookSession.shared
        Group {
            if let error = session.voiceError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.accent)
            } else if session.listening {
                HStack(spacing: 8) {
                    Image(systemName: "waveform").symbolEffect(.variableColor.iterative)
                    Text(session.lastHeard.map { "Heard \"\($0)\". Say next, back, repeat or timer." }
                         ?? "Listening. Say next, back, repeat or timer.")
                }
                .foregroundStyle(Color(hex: 0x4E7F33))
            } else {
                Text("Hands full? Tap the mic and say \"next\", or say \"Hey Siri, next step in First Bite.\"")
                    .foregroundStyle(Theme.muted)
            }
        }
        .font(.footnote.weight(.medium))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    private var controls: some View {
        let session = CookSession.shared
        return HStack(spacing: 14) {
            Button { session.back() } label: {
                Image(systemName: "chevron.left").font(.title2.weight(.bold))
                    .frame(width: 64, height: 64)
                    .background(Theme.card, in: Circle())
            }
            .disabled(session.page == 0)
            .opacity(session.page == 0 ? 0.4 : 1)
            .accessibilityLabel("Previous step")

            Button { Task { await session.toggleListening() } } label: {
                Image(systemName: session.listening ? "mic.fill" : "mic.slash.fill")
                    .font(.title2)
                    .foregroundStyle(session.listening ? .white : Theme.ink)
                    .frame(width: 64, height: 64)
                    .background(session.listening ? Color(hex: 0x4E7F33) : Theme.card, in: Circle())
            }
            .accessibilityLabel(session.listening ? "Turn off hands-free mode" : "Turn on hands-free mode")

            Button { session.next() } label: {
                HStack {
                    Text(session.page == 0 ? "Start" : (session.page >= session.lastPage ? "Done" : "Next"))
                    Image(systemName: "chevron.right")
                }
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Theme.accent, in: Capsule())
            }
            .disabled(session.page >= session.lastPage)
            .opacity(session.page >= session.lastPage ? 0.4 : 1)
            .accessibilityLabel("Next step")
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }
}

// MARK: - Pages

private struct IngredientsPage: View {
    let recipe: Recipe

    var body: some View {
        let session = CookSession.shared
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FoodImage(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, emojiSize: 80)
                    .frame(height: 170)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                Text("Gather your ingredients").font(.serif(.title, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("Tap each one as you set it out. \(recipe.servings) servings · \(recipe.timeLabel)")
                    .font(.subheadline).foregroundStyle(Theme.muted)
                VStack(spacing: 0) {
                    ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { i, item in
                        let checked = session.checkedIngredients.contains(i)
                        Button {
                            if checked { session.checkedIngredients.remove(i) } else { session.checkedIngredients.insert(i) }
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundStyle(checked ? Color(hex: 0x4E7F33) : Theme.muted)
                                Text(item).font(.title3)
                                    .strikethrough(checked)
                                    .foregroundStyle(checked ? Theme.muted : Theme.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(checked ? .isSelected : [])
                        Divider().overlay(Theme.divider)
                    }
                }
            }
            .padding(20)
        }
    }
}

private struct StepPage: View {
    let number: Int
    let total: Int
    let text: String

    var body: some View {
        let session = CookSession.shared
        let seconds = CookSession.timerSeconds(in: text)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("STEP \(number) OF \(total)")
                    .font(.subheadline.weight(.bold)).tracking(1.5)
                    .foregroundStyle(Theme.accent)
                Text(text)
                    .font(.serif(.largeTitle))
                    .foregroundStyle(Theme.ink)
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                if let seconds {
                    Button {
                        if session.stepIndex == number - 1 { _ = session.startCurrentStepTimer() }
                        else { session.startTimer(seconds: seconds, label: "Step \(number) · \(CookSession.format(seconds))") }
                    } label: {
                        Label("Start \(CookSession.format(seconds)) timer", systemImage: "timer")
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.bordered)
                    .tint(Color(hex: 0x4E7F33))
                }
                Button { session.speakCurrent(force: true) } label: {
                    Label("Read this step aloud", systemImage: "speaker.wave.2")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.accent)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct DonePage: View {
    @Environment(AppState.self) private var state
    let recipe: Recipe
    let onFinish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                FoodImage(emoji: recipe.emoji, tint: recipe.cuisine.tint, photo: recipe.photo, emojiSize: 90)
                    .frame(width: 220, height: 220)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Theme.mustard, lineWidth: 6))
                Text("Enjoy your \(recipe.name)!")
                    .font(.serif(.largeTitle, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink)
                Text("You just cooked a dish from \(recipe.cuisine.country) \(recipe.cuisine.flag)")
                    .font(.title3).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                Button {
                    if !state.isCooked(recipe) { state.toggleCooked(recipe) }
                    onFinish()
                } label: {
                    Label(state.isCooked(recipe) ? "Finish" : "I cooked this", systemImage: "checkmark.circle.fill")
                        .font(.title3.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(hex: 0x4E7F33))
            }
            .padding(24)
        }
    }
}
