import CoreGraphics
import Darwin

/// Reads and sets the built-in screen's native brightness (the one the keyboard keys change).
///
/// Apple offers no public API for this, so we load the private DisplayServices framework at runtime
/// (`dlopen`, a bit like a dynamic `import()`). If a macOS update removes it, `isAvailable` is false
/// and Nocturne falls back to gamma dimming only.
struct NativeBrightness {
    // C function signatures, as declared inside DisplayServices.
    private typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private let getBrightness: GetBrightness?
    private let setBrightness: SetBrightness?

    init() {
        let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
        getBrightness = dlsym(handle, "DisplayServicesGetBrightness").map { unsafeBitCast($0, to: GetBrightness.self) }
        setBrightness = dlsym(handle, "DisplayServicesSetBrightness").map { unsafeBitCast($0, to: SetBrightness.self) }
    }

    var isAvailable: Bool {
        getBrightness != nil && setBrightness != nil
    }

    /// Current brightness from 0 to 1, or nil if unavailable.
    func get(_ displayID: CGDirectDisplayID) -> Float? {
        guard let getBrightness else { return nil }
        var value: Float = 0
        return getBrightness(displayID, &value) == 0 ? value : nil
    }

    func set(_ value: Float, on displayID: CGDirectDisplayID) {
        _ = setBrightness?(displayID, min(max(value, 0), 1))
    }
}
