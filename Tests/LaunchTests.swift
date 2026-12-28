import XCTest
import CoreServices

final class LaunchTests: XCTestCase {
    func testTheControlsLinkIsNotALaunchByHand() {
        XCTAssertEqual(Launch.kind(eventClass: AEEventClass(kInternetEventClass), eventID: AEEventID(kAEGetURL), launchData: nil), .byControl)
    }

    func testALoginItemStartIsAtLogin() {
        XCTAssertEqual(Launch.kind(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEOpenApplication), launchData: OSType(keyAELaunchedAsLogInItem)), .atLogin)
    }

    func testAPlainOpenIsByHand() {
        XCTAssertEqual(Launch.kind(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEOpenApplication), launchData: nil), .byHand)
        XCTAssertEqual(Launch.kind(eventClass: nil, eventID: nil, launchData: nil), .byHand)
    }
}
