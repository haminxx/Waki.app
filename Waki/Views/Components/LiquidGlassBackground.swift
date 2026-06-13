import SwiftUI

/// The "liquid glass" surface used for popovers and expanded island views:
/// ultra-thin material with a soft, low-opacity drop shadow and a hairline
/// stroke for definition against pure black.
struct LiquidGlassBackground: ViewModifier {
    var cornerRadius: CGFloat = Theme.Layout.glassCornerRadius
    var strokeOpacity: Double = 0.12

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.strokeBorder(.white.opacity(strokeOpacity), lineWidth: 0.75))
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

extension View {
    /// Wraps the view in the standard liquid-glass surface.
    func liquidGlass(cornerRadius: CGFloat = Theme.Layout.glassCornerRadius) -> some View {
        modifier(LiquidGlassBackground(cornerRadius: cornerRadius))
    }
}

#Preview {
    ZStack {
        Theme.Palette.background.ignoresSafeArea()
        VStack(spacing: 8) {
            Text("Liquid Glass")
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Palette.primaryText)
            Text("ultra-thin material + soft shadow")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Palette.secondaryText)
        }
        .padding(28)
        .liquidGlass()
    }
}
