import XCTest

final class FakeVolume: AlertVolume {
    var level: Float?
    init(_ level: Float?) { self.level = level }
    func read() -> Float? { level }
    func write(_ level: Float) -> Bool { self.level = level; return true }
}

final class SilentModeTests: XCTestCase {
    private func make(_ level: Float?) -> (SilentMode, FakeVolume, UserDefaults) {
        let name = "silentmode.tests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: name)!
        addTeardownBlock { store.removePersistentDomain(forName: name) }
        let fake = FakeVolume(level)
        return (SilentMode(volume: fake, store: store), fake, store)
    }

    func testOnMutesAndOffRestoresThePreviousLevel() {
        let (mode, fake, _) = make(0.6)
        XCTAssertFalse(mode.isOn)
        mode.set(true)
        XCTAssertEqual(fake.level, 0)
        XCTAssertTrue(mode.isOn)
        mode.set(false)
        XCTAssertEqual(fake.level, 0.6)
        XCTAssertFalse(mode.isOn)
    }

    func testOnTwiceKeepsTheRememberedLevel() {
        let (mode, fake, _) = make(0.4)
        mode.set(true)
        mode.set(true)
        mode.set(false)
        XCTAssertEqual(fake.level, 0.4)
    }

    func testOffWhenNotSilentLeavesTheLevelAlone() {
        let (mode, fake, _) = make(0.3)
        mode.set(false)
        XCTAssertEqual(fake.level, 0.3)
    }

    func testOffWithNothingRememberedGoesToFull() {
        let (mode, fake, _) = make(0)
        XCTAssertTrue(mode.isOn)
        mode.set(false)
        XCTAssertEqual(fake.level, 1)
    }

    func testTheLevelIsRememberedByANewInstance() {
        let (mode, fake, store) = make(0.7)
        mode.set(true)
        SilentMode(volume: fake, store: store).set(false)
        XCTAssertEqual(fake.level, 0.7)
    }
}
