import SwiftUI

/// A live audio-style waveform of capsules whose heights ripple continuously.
/// Driven by `TimelineView(.animation)` + a sine function rather than an
/// `Animation` curve, so it stays smooth without `.linear`/`.easeInOut`.
struct PulsingWaveform: View {
    var color: Color = Theme.Palette.recording
    var barCount: Int = 5
    var barWidth: CGFloat = 3
    var minHeight: CGFloat = 5
    var maxHeight: CGFloat = 22
    var speed: Double = 5.5

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: barWidth) {
                ForEach(0..<barCount, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(color)
                        .frame(width: barWidth, height: height(for: index, at: t))
                }
            }
            .frame(height: maxHeight)
        }
        .accessibilityLabel("Recording")
    }

    private func height(for index: Int, at time: TimeInterval) -> CGFloat {
        let phase = Double(index) * 0.7
        let normalized = (sin(time * speed + phase) + 1) / 2 // 0...1
        return minHeight + (maxHeight - minHeight) * CGFloat(normalized)
    }
}

/// A pulsing filled dot — the classic "recording" glyph. Continuous pulse via
/// `TimelineView`.
struct PulsingDot: View {
    var color: Color = Theme.Palette.recording
    var size: CGFloat = 10

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let scale = 0.8 + 0.2 * (sin(t * 4) + 1) / 2
            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .scaleEffect(scale)
                .shadow(color: color.opacity(0.6), radius: 4)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        HStack(spacing: 24) {
            PulsingDot()
            PulsingWaveform()
        }
    }
}
