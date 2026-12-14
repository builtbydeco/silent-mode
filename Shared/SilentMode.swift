import Foundation

/// Silent mode: alert volume at zero, with the level it had before remembered
/// so turning it off puts it back. Runs in the app only.
struct SilentMode {
    static let savedLevelKey = "levelBeforeSilent"

    var volume: AlertVolume = SystemAlertVolume()
    var store: UserDefaults = .standard

    var isOn: Bool { volume.isSilent }

    /// Returns false if the Mac refused the change.
    @discardableResult
    func set(_ on: Bool) -> Bool {
        if on {
            // Remember the level only if there is one to remember, so a
            // second "on" never replaces it with zero.
            if let level = volume.read(), level > 0.0001 {
                store.set(level, forKey: Self.savedLevelKey)
            }
            return volume.write(0)
        } else {
            guard isOn else { return true } // already audible: leave it alone
            let saved = store.object(forKey: Self.savedLevelKey) as? Float ?? 1
            return volume.write(saved > 0.0001 ? saved : 1)
        }
    }
}
