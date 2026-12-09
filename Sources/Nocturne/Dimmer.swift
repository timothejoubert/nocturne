import AppKit
import CoreGraphics
import Observation

/// Turns the single slider value into native brightness + gamma dimming.
///
/// Slider layout (when native brightness control is available):
///
///     0 ─────────── threshold ─────────────────── 1
///     gamma dimming,          native brightness,
///     native brightness at    gamma untouched
///     its lowest lit step
///
/// `@Observable` makes every stored property reactive, like a Pinia store.
/// `@MainActor` means this code always runs on the main (UI) thread.
@MainActor
@Observable
final class Dimmer {
    /// Share of the slider (from the top) driving the native brightness.
    private static let nativeShare = 0.6
    /// Lowest native brightness that keeps the backlight on: 0 turns it off.
    /// Matches the last step of the keyboard brightness keys (1/16).
    private static let minimumNativeBrightness = 1.0 / 16
    /// Darkest gamma factor allowed, so the screen never goes fully black.
    private static let minimumGammaFactor: Float = 0.05
    /// macOS resets the gamma now and then (display change, Night Shift): reapply it at this pace.
    private static let reapplyInterval: TimeInterval = 2
    /// How often to check whether the native brightness was changed outside Nocturne (keys, Control Center).
    private static let watchInterval: TimeInterval = 0.5
    /// Ignore changes for this long after Nocturne sets the brightness, while macOS settles the new value.
    private static let ownChangeGracePeriod: TimeInterval = 1
    /// Smallest difference treated as an outside change (one keyboard step is 1/16 ≈ 0.06).
    private static let changeTolerance: Float = 0.01

    /// Slider value, from 0 (darkest) to 1 (full brightness). `didSet` is a watcher.
    var level: Double = 1 {
        didSet {
            if !isFollowingSystem { apply() }
        }
    }

    private(set) var hasBuiltInDisplay = false

    private let brightness = NativeBrightness()
    private var displayID: CGDirectDisplayID?
    private var gamma: DisplayGamma?
    private var gammaFactor: Float = 1
    private var reapplyTimer: Timer?
    private var watchTimer: Timer?
    /// Last native brightness Nocturne set or read, to tell its own changes from outside ones.
    private var expectedNative: Float?
    private var lastNativeWrite = Date.distantPast
    /// True while `level` mirrors the system, so `didSet` does not write the value back.
    private var isFollowingSystem = false

    init() {
        attachToBuiltInDisplay()
        syncWithSystem()
        observeSystemEvents()
        startWatchingNativeBrightness()
    }

    var percentLabel: String {
        "\(Int((level * 100).rounded())) %"
    }

    var isBelowSystemMinimum: Bool {
        level < threshold
    }

    /// Slider position (0 to 1) where the native minimum is reached, to mark it in the UI.
    /// Nil when the native brightness cannot be controlled (the whole slider is then gamma).
    var systemMinimumMark: Double? {
        brightness.isAvailable ? threshold : nil
    }

    /// Below this slider value, the native brightness is at its minimum and gamma takes over.
    private var threshold: Double {
        brightness.isAvailable ? 1 - Self.nativeShare : 1
    }

    /// Moves the slider to the current native brightness, unless Nocturne is dimming below it.
    func syncWithSystem() {
        guard gammaFactor >= 1 else { return }
        followNativeBrightness()
    }

    /// Drops the extra dimming and mirrors the native brightness on the slider, without writing it back.
    private func followNativeBrightness() {
        guard let displayID, let current = brightness.get(displayID) else { return }
        expectedNative = current

        let floor = Self.minimumNativeBrightness
        let progress = max(0, (Double(current) - floor) / (1 - floor))
        isFollowingSystem = true
        level = threshold + (1 - threshold) * progress
        isFollowingSystem = false

        gammaFactor = 1
        gamma?.apply(factor: gammaFactor)
        updateReapplyTimer()
    }

    private func setNative(_ value: Double, on displayID: CGDirectDisplayID) {
        brightness.set(Float(value), on: displayID)
        expectedNative = Float(value)
        lastNativeWrite = Date()
    }

    private func apply() {
        guard let displayID else { return }

        if level >= threshold {
            let progress = (level - threshold) / (1 - threshold)
            let native = Self.minimumNativeBrightness + (1 - Self.minimumNativeBrightness) * progress
            setNative(native, on: displayID)
            gammaFactor = 1
        } else {
            setNative(Self.minimumNativeBrightness, on: displayID)
            // Squared curve: the eye is more sensitive in the dark, so give more slider room there.
            let progress = Float(level / threshold)
            gammaFactor = Self.minimumGammaFactor + (1 - Self.minimumGammaFactor) * progress * progress
        }

        gamma?.apply(factor: gammaFactor)
        updateReapplyTimer()
    }

    private func attachToBuiltInDisplay() {
        displayID = DisplayGamma.builtInDisplayID()
        hasBuiltInDisplay = displayID != nil
        // Capture the untouched gamma table once, so dimming always scales the original.
        if let displayID, gamma == nil || gamma?.displayID != displayID {
            gamma = DisplayGamma(displayID: displayID)
        }
    }

    private func updateReapplyTimer() {
        if gammaFactor < 1, reapplyTimer == nil {
            reapplyTimer = Timer.scheduledTimer(withTimeInterval: Self.reapplyInterval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.reapplyGamma() }
            }
        } else if gammaFactor >= 1 {
            reapplyTimer?.invalidate()
            reapplyTimer = nil
        }
    }

    /// macOS sends no event when the brightness changes, so poll it (one cheap call twice a second).
    private func startWatchingNativeBrightness() {
        guard brightness.isAvailable else { return }
        watchTimer = Timer.scheduledTimer(withTimeInterval: Self.watchInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkForOutsideChange() }
        }
    }

    private func checkForOutsideChange() {
        guard
            let displayID,
            let expectedNative,
            Date().timeIntervalSince(lastNativeWrite) > Self.ownChangeGracePeriod,
            let current = brightness.get(displayID),
            abs(current - expectedNative) > Self.changeTolerance
        else { return }

        followNativeBrightness()
    }

    private func reapplyGamma() {
        gamma?.apply(factor: gammaFactor)
    }

    /// Like `addEventListener` on system events: screen plugged / lid opened, and wake from sleep.
    private func observeSystemEvents() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.attachToBuiltInDisplay()
                self?.apply()
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.reapplyGamma() }
        }
    }
}
