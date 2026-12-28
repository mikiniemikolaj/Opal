import AppKit

@MainActor
final class LockScreenSpace {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias CreateSpace = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias SetLevel = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Int32
    private typealias MoveWindows = @convention(c) (Int32, Int32, CFArray, Int32) -> Int32

    private static let levelAboveLockScreen: Int32 = 400
    private static let allSpaces: Int32 = 7

    private let connection: Int32
    private let space: Int32
    private let moveWindows: MoveWindows

    init?() {
        guard let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
              let mainConnection = Self.function("SLSMainConnectionID", in: library, as: MainConnection.self),
              let createSpace = Self.function("SLSSpaceCreate", in: library, as: CreateSpace.self),
              let setLevel = Self.function("SLSSpaceSetAbsoluteLevel", in: library, as: SetLevel.self),
              let showSpaces = Self.function("SLSShowSpaces", in: library, as: ShowSpaces.self),
              let moveWindows = Self.function("SLSSpaceAddWindowsAndRemoveFromSpaces", in: library, as: MoveWindows.self) else {
            return nil
        }
        connection = mainConnection()
        space = createSpace(connection, 1, 0)
        self.moveWindows = moveWindows
        guard space != 0 else { return nil }
        _ = setLevel(connection, space, Self.levelAboveLockScreen)
        _ = showSpaces(connection, [space] as CFArray)
    }

    func add(_ window: NSWindow) {
        _ = moveWindows(connection, space, [window.windowNumber] as CFArray, Self.allSpaces)
    }

    private static func function<T>(_ name: String, in library: UnsafeMutableRawPointer, as type: T.Type) -> T? {
        dlsym(library, name).map { unsafeBitCast($0, to: type) }
    }
}
