import SwiftUI

/// Minimal, self-contained styling for the widget extension. (The app's `Theme`
/// lives in the app target and isn't compiled here, so the small subset the
/// Live Activity needs is duplicated.)
enum WidgetTheme {
    static let recording = Color(red: 0.94, green: 0.27, blue: 0.23)
    static let processing = Color(red: 0.36, green: 0.62, blue: 0.98)
    static let success = Color(red: 0.20, green: 0.84, blue: 0.46)
    static let primaryText = Color.white
    static let secondaryText = Color(white: 0.65)
    static let transcript = Color(red: 1.0, green: 0.58, blue: 0.18)

    static let spring: Animation = .spring(duration: 0.4, bounce: 0.2)

    static func tint(for phase: CapturePhase) -> Color {
        switch phase {
        case .idle, .recording: recording
        case .processing: processing
        case .saved, .notes: success
        }
    }

    static func glyph(for phase: CapturePhase) -> String {
        switch phase {
        case .idle: "mic"
        case .recording: "mic.fill"
        case .processing: "sparkles"
        case .saved: "checkmark.circle.fill"
        case .notes: "list.bullet"
        }
    }
}
