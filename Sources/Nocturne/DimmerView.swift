import AppKit
import SwiftUI

// A SwiftUI view is a struct with a `body`, like a Vue component's template.
// It is re-rendered whenever an observed property it reads changes.
struct DimmerView: View {
    // `@Bindable` lets the view create two-way bindings (`$dimmer.level`), like `v-model`.
    @Bindable var dimmer: Dimmer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Nocturne")
                    .font(.headline)
                Spacer()
                Text(dimmer.percentLabel)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }

            if dimmer.hasBuiltInDisplay {
                HStack(spacing: 8) {
                    Image(systemName: "moon.fill")
                        .accessibilityHidden(true)
                    VStack(spacing: 2) {
                        Slider(value: $dimmer.level, in: 0...1)
                            .accessibilityLabel("Luminosité")
                            .accessibilityValue(dimmer.percentLabel)
                        if let mark = dimmer.systemMinimumMark {
                            SystemMinimumTick(position: mark)
                        }
                    }
                    Image(systemName: "sun.max.fill")
                        .accessibilityHidden(true)
                }

                Text(dimmer.isBelowSystemMinimum ? "Sous le minimum du Mac" : "Luminosité du Mac")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Écran intégré introuvable (capot fermé ?)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button("Quitter Nocturne") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding()
        .frame(width: 280)
        // Like `onMounted`: runs each time the panel opens, to catch changes made with the brightness keys.
        .onAppear {
            dimmer.syncWithSystem()
        }
    }
}

/// Small tick under the slider where the native brightness reaches its minimum:
/// above it the slider drives the Mac brightness, below it Nocturne dims further.
private struct SystemMinimumTick: View {
    /// Position on the slider, from 0 to 1.
    let position: Double

    /// The slider track starts and ends about half a knob away from its edges.
    private let trackInset: CGFloat = 10
    private let height: CGFloat = 6

    var body: some View {
        // GeometryReader gives the available width, like measuring an element with getBoundingClientRect().
        GeometryReader { proxy in
            let x = trackInset + (proxy.size.width - 2 * trackInset) * position
            Capsule()
                .fill(.secondary)
                .frame(width: 2, height: height)
                .position(x: x, y: height / 2)
        }
        .frame(height: height)
        // Decorative: the caption under the slider already says which zone you are in.
        .accessibilityHidden(true)
    }
}
