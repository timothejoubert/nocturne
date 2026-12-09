import AppKit
import SwiftUI

// `@main` marks the entry point, like `main.ts` creating the Vue app.
// `App` is SwiftUI's root protocol: `body` lists the app's "scenes" (windows, menu bar items).
@main
struct NocturneApp: App {
    // Bridge to AppKit's old-style delegate, needed to react to "app will quit".
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    // `@State` owns a value for the lifetime of the app, like `ref()` at the root.
    @State private var dimmer: Dimmer

    init() {
        // Checked before creating the Dimmer, which would otherwise touch the screen settings
        // the running copy is managing.
        if Self.isAlreadyRunning {
            exit(0)
        }
        _dimmer = State(initialValue: Dimmer())
    }

    /// Two copies (e.g. /Applications and build.noindex) would fight over the gamma and brightness.
    private static var isAlreadyRunning: Bool {
        guard let bundleID = Bundle.main.bundleIdentifier else { return false }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        return NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .contains { $0.processIdentifier != ownPID }
    }

    var body: some Scene {
        // The moon icon in the menu bar. `.window` style shows a small panel instead of a plain menu.
        MenuBarExtra("Nocturne", systemImage: "moon.fill") {
            DimmerView(dimmer: dimmer)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillTerminate(_ notification: Notification) {
        // macOS already resets the gamma when the process ends; this makes it explicit.
        DisplayGamma.restoreSystemSettings()
    }
}
