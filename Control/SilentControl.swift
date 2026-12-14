import AppIntents
import SwiftUI
import WidgetKit

@main
struct SilentControlBundle: WidgetBundle {
    var body: some Widget {
        SilentModeControl()
    }
}

struct SilentModeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: SilentModeLink.controlKind, provider: Provider()) { isOn in
            ControlWidgetToggle("Silent Mode", isOn: isOn, action: SetSilentModeIntent()) { isOn in
                Label(isOn ? "On" : "Off", systemImage: isOn ? "bell.slash.fill" : "bell.fill")
            }
            .tint(.red)
        }
        .displayName("Silent Mode")
        .description("Mute alert and notification sounds. Music keeps playing.")
    }

    struct Provider: ControlValueProvider {
        var previewValue: Bool { false }
        func currentValue() async throws -> Bool { SystemAlertVolume().isSilent }
    }
}
