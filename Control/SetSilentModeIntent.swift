import AppIntents
import AppKit

struct SetSilentModeIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Set Silent Mode"
    static let description = IntentDescription("Mutes alert and notification sounds. Music and banners are not affected.")

    @Parameter(title: "Silent")
    var value: Bool

    struct NotApplied: Error {}

    func perform() async throws -> some IntentResult {
        // The control is sandboxed and cannot change the alert volume, so it
        // asks the app (opened in the background, no window) and then waits
        // until the Mac's own setting shows the change.
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.addsToRecentItems = false
        _ = try await NSWorkspace.shared.open(SilentModeLink.url(on: value), configuration: config)

        let volume = SystemAlertVolume()
        for _ in 0..<40 {
            if volume.isSilent == value { return .result() }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw NotApplied()
    }
}
