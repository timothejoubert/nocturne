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
                    Slider(value: $dimmer.level, in: 0...1)
                        .accessibilityLabel("Luminosité")
                        .accessibilityValue(dimmer.percentLabel)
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
