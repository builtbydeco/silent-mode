import AppKit

/// Lifts one window above other notch apps (Alcove included).
///
/// A normal window level is not enough: Alcove keeps its windows in a private
/// window-server "space" that sits over every ordinary window. This does the
/// same for our pill, one step higher, using the same window-server calls
/// Alcove uses. They are not public API, so every call is looked up at run
/// time; if macOS ever drops one, the pill simply stays at its normal level.
/// Nothing here touches Alcove.
final class TopSpace {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SpaceCreate = @convention(c) (Int32, Int, Int) -> UInt64
    private typealias SetLevel = @convention(c) (Int32, UInt64, Int32) -> Int32
    private typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Int32
    private typealias AddWindows = @convention(c) (Int32, UInt64, CFArray, Int32) -> Int32
    private typealias SpaceDestroy = @convention(c) (Int32, UInt64) -> Int32

    private static let skyLight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
    private static func find<T>(_ name: String, as type: T.Type) -> T? {
        guard let skyLight, let symbol = dlsym(skyLight, name) else { return nil }
        return unsafeBitCast(symbol, to: type)
    }

    private var connection: Int32 = 0
    private var space: UInt64 = 0

    /// Returns false if the window could not be lifted.
    @discardableResult
    func lift(_ window: NSWindow, level: Int32) -> Bool {
        guard let main = Self.find("SLSMainConnectionID", as: MainConnection.self),
              let create = Self.find("SLSSpaceCreate", as: SpaceCreate.self),
              let setLevel = Self.find("SLSSpaceSetAbsoluteLevel", as: SetLevel.self),
              let show = Self.find("SLSShowSpaces", as: ShowSpaces.self),
              let add = Self.find("SLSSpaceAddWindowsAndRemoveFromSpaces", as: AddWindows.self)
        else { return false }

        if space == 0 {
            connection = main()
            space = create(connection, 1, 0)
            guard space != 0 else { return false }
            _ = setLevel(connection, space, level)
            _ = show(connection, [NSNumber(value: space)] as CFArray)
        }
        _ = add(connection, space, [NSNumber(value: window.windowNumber)] as CFArray, 7)
        return true
    }

    deinit {
        if space != 0, let destroy = Self.find("SLSSpaceDestroy", as: SpaceDestroy.self) {
            _ = destroy(connection, space)
        }
    }
}
