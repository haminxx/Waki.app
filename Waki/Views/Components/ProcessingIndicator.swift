import SwiftUI

/// A "liquid glass" morphing spinner used for the `processing` state. A blurred,
/// rotating gradient blob whose corner radius and scale breathe continuously,
/// reading as a soft morphing shape rather than a hard spinner.
struct ProcessingIndicator: View {
    var tint: Color = Theme.Palette.processing
    var size: CGFloat = 26

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let rotation = Angle.degrees((t * 90).truncatingRemainder(dividingBy: 360))
            let morph = (sin(t * 2.2) + 1) / 2 // 0...1
            let corner = size * (0.28 + 0.22 * morph)
            let scale = 0.9 + 0.12 * morph

            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    AngularGradient(
                        colors: [tint, tint.opacity(0.35), tint, tint.opacity(0.5), tint],
                        center: .center
                    )
                )
                .frame(width: size, height: size)
                .scaleEffect(scale)
                .rotationEffect(rotation)
                .blur(radius: 0.5)
        }
        .accessibilityLabel("Processing")
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ProcessingIndicator(size: 60)
    }
}
