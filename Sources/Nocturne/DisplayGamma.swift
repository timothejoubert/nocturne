import CoreGraphics

/// Dims a display below its minimum by scaling its gamma table (public CoreGraphics API).
///
/// The gamma table maps each color value to the value actually sent to the screen.
/// Multiplying it by 0.3 makes white become 30% white: everything gets darker, blacks stay black.
struct DisplayGamma {
    let displayID: CGDirectDisplayID
    private let red: [CGGammaValue]
    private let green: [CGGammaValue]
    private let blue: [CGGammaValue]

    /// Captures the current (untouched) table. Returns nil if the display does not expose one.
    init?(displayID: CGDirectDisplayID) {
        let capacity = CGDisplayGammaTableCapacity(displayID)
        guard capacity > 0 else { return nil }

        var red = [CGGammaValue](repeating: 0, count: Int(capacity))
        var green = red
        var blue = red
        var count: UInt32 = 0
        let result = CGGetDisplayTransferByTable(displayID, capacity, &red, &green, &blue, &count)
        guard result == .success, count > 0 else { return nil }

        self.displayID = displayID
        self.red = Array(red.prefix(Int(count)))
        self.green = Array(green.prefix(Int(count)))
        self.blue = Array(blue.prefix(Int(count)))
    }

    func apply(factor: Float) {
        let clamped = min(max(factor, 0), 1)
        CGSetDisplayTransferByTable(
            displayID,
            UInt32(red.count),
            red.map { $0 * clamped },
            green.map { $0 * clamped },
            blue.map { $0 * clamped }
        )
    }

    static func restoreSystemSettings() {
        CGDisplayRestoreColorSyncSettings()
    }

    static func builtInDisplayID() -> CGDirectDisplayID? {
        var count: UInt32 = 0
        CGGetOnlineDisplayList(0, nil, &count)
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetOnlineDisplayList(count, &displays, &count)
        return displays.first { CGDisplayIsBuiltin($0) != 0 }
    }
}
