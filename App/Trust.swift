import Foundation

/// macOS refuses the Control Center control's action ("not trusted for
/// binding") unless the app is registered with Launch Services as trusted.
/// `install.sh` does that for a copy built from source. A copy dragged out of
/// the disk image has nobody to do it, so the app does it itself the first
/// time it is opened from an Applications folder.
enum Trust {
    static let doneKey = "trustedRegistration"
    static let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

    /// Only an installed copy registers: a build folder or a copy still on
    /// the disk image must never answer the control.
    static func shouldRegister(bundlePath: String, home: String = NSHomeDirectory()) -> Bool {
        bundlePath.hasPrefix("/Applications/") || bundlePath.hasPrefix(home + "/Applications/")
    }

    /// What was last registered: the place and the version, so a moved or
    /// updated copy registers again and an unchanged one does nothing.
    static func stamp(bundlePath: String, version: String) -> String { "\(version) \(bundlePath)" }

    static func registerIfNeeded(bundle: Bundle = .main, store: UserDefaults = .standard) {
        let path = bundle.bundlePath
        guard shouldRegister(bundlePath: path) else { return }
        let version = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        let now = stamp(bundlePath: path, version: version)
        guard store.string(forKey: doneKey) != now else { return }
        DispatchQueue.global(qos: .utility).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: lsregister)
            task.arguments = ["-f", "-R", "-trusted", path]
            task.standardOutput = FileHandle.nullDevice
            task.standardError = FileHandle.nullDevice
            do {
                try task.run()
                task.waitUntilExit()
                if task.terminationStatus == 0 { store.set(now, forKey: doneKey) }
            } catch {}
        }
    }
}
