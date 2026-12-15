import AudioToolbox
import Foundation

/// Where the Mac's alert volume is read and written. A protocol so the tests
/// can run the on/off rules without touching the real setting.
protocol AlertVolume {
    func read() -> Float?
    func write(_ level: Float) -> Bool
}

extension AlertVolume {
    /// Silent means the alert volume is at zero, however it got there.
    var isSilent: Bool {
        guard let level = read() else { return false }
        return level <= 0.0001
    }
}

/// The real setting: the "Alert volume" slider in System Settings, Sound.
/// 'ssvl' is the property AppleScript's `set volume alert volume` uses. It
/// only changes alerts and notification sounds, never the output volume.
///
/// Reading works anywhere. Writing only sticks from a program that is NOT
/// sandboxed: inside the sandbox the call reports success and changes
/// nothing (observed on macOS 27). That is why the Control Center
/// control asks the app to write instead of writing itself.
struct SystemAlertVolume: AlertVolume {
    private let property: AudioServicesPropertyID = 0x7373_766C // 'ssvl'

    func read() -> Float? {
        var level: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        let status = AudioServicesGetProperty(property, 0, nil, &size, &level)
        return status == noErr ? level : nil
    }

    func write(_ level: Float) -> Bool {
        var level = Float32(level)
        let size = UInt32(MemoryLayout<Float32>.size)
        return AudioServicesSetProperty(property, 0, nil, size, &level) == noErr
    }
}

enum SilentModeLink {
    /// The control's kind is the extension's bundle identifier, which is the
    /// app's identifier plus ".control".
    static var controlKind: String {
        let id = Bundle.main.bundleIdentifier ?? "local.silentmode"
        return id.hasSuffix(".control") ? id : id + ".control"
    }
    /// The control asks the app to switch by opening one of these.
    static func url(on: Bool) -> URL { URL(string: on ? "silentmode://on" : "silentmode://off")! }
    static func wantsOn(_ url: URL) -> Bool? {
        guard url.scheme == "silentmode" else { return nil }
        switch url.host { case "on": return true; case "off": return false; default: return nil }
    }
}
