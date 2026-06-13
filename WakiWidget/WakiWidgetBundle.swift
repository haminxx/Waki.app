import SwiftUI
import WidgetKit

/// Entry point for the widget extension. Hosts the capture Live Activity that
/// drives the Dynamic Island. (A Home Screen widget could be added here later.)
@main
struct WakiWidgetBundle: WidgetBundle {
    var body: some Widget {
        RecordingLiveActivity()
        TodoLiveActivity()
    }
}
