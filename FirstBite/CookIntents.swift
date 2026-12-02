import AppIntents

// Siri and Shortcuts commands for Cook Mode, so people can move through a recipe with their hands full.
// Example: "Hey Siri, next step in First Bite".

struct NextStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Next step"
    static var description = IntentDescription("Goes to the next step of the recipe you're cooking and reads it to you.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = CookSession.shared.perform(.next, fromSiri: true)
        return .result(dialog: "\(reply)")
    }
}

struct PreviousStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Previous step"
    static var description = IntentDescription("Goes back one step in the recipe you're cooking.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = CookSession.shared.perform(.back, fromSiri: true)
        return .result(dialog: "\(reply)")
    }
}

struct RepeatStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Repeat step"
    static var description = IntentDescription("Reads the current step again.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = CookSession.shared.perform(.repeatStep, fromSiri: true)
        return .result(dialog: "\(reply)")
    }
}

struct StartStepTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "Start step timer"
    static var description = IntentDescription("Starts a timer for the current step, like \"rest for 15 minutes\".")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = CookSession.shared.perform(.startTimer, fromSiri: true)
        return .result(dialog: "\(reply)")
    }
}

struct FirstBiteShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: NextStepIntent(),
                    phrases: ["Next step in \(.applicationName)",
                              "\(.applicationName) next step",
                              "Go to the next step in \(.applicationName)"],
                    shortTitle: "Next step", systemImageName: "forward.fill")
        AppShortcut(intent: PreviousStepIntent(),
                    phrases: ["Previous step in \(.applicationName)",
                              "Go back in \(.applicationName)",
                              "\(.applicationName) go back"],
                    shortTitle: "Previous step", systemImageName: "backward.fill")
        AppShortcut(intent: RepeatStepIntent(),
                    phrases: ["Repeat step in \(.applicationName)",
                              "\(.applicationName) repeat that",
                              "Read the step again in \(.applicationName)"],
                    shortTitle: "Repeat step", systemImageName: "arrow.counterclockwise")
        AppShortcut(intent: StartStepTimerIntent(),
                    phrases: ["Start timer in \(.applicationName)",
                              "\(.applicationName) start the timer"],
                    shortTitle: "Start step timer", systemImageName: "timer")
    }

    static var shortcutTileColor: ShortcutTileColor = .orange
}
