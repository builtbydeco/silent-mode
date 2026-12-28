import AppKit
import CoreServices

/// Why the app was started. Only a launch by hand may show the window: the
/// control's link works with no window, and a start at login (a login item,
/// or macOS reopening what was open before a restart) shows nothing and quits.
enum Launch: String {
    case byHand, byControl, atLogin

    /// Read from the Apple event that started the app, so it is known at once
    /// and not guessed from how soon the control's link turns up.
    static func kind(eventClass: AEEventClass?, eventID: AEEventID?, launchData: OSType?) -> Launch {
        if eventClass == AEEventClass(kInternetEventClass), eventID == AEEventID(kAEGetURL) { return .byControl }
        if launchData == OSType(keyAELaunchedAsLogInItem) { return .atLogin }
        return .byHand
    }

    static var current: Launch {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return kind(eventClass: event?.eventClass,
                    eventID: event?.eventID,
                    launchData: event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue)
    }
}
