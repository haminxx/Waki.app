import Foundation

/// The three capture modes selectable from the expanded Dynamic Island while
/// recording via the Action Button. Determines how the finished transcript is
/// routed once recording stops.
enum CaptureAction: String, Codable, Hashable, Sendable, CaseIterable {
    case reminder
    case todo
    case request

    var title: String {
        switch self {
        case .reminder: "Reminder"
        case .todo: "Task"
        case .request: "Request"
        }
    }

    var systemImage: String {
        switch self {
        case .reminder: "bell.fill"
        case .todo: "checklist"
        case .request: "person.2.fill"
        }
    }
}
