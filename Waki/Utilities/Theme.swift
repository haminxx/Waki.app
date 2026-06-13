import SwiftUI

/// LiveNote-inspired dark palette: charcoal cards, green accents, glass surfaces.
enum Theme {
    enum Palette {
        static let background = Color.black
        static let card = Color(red: 0.11, green: 0.11, blue: 0.12)
        static let cardElevated = Color(red: 0.15, green: 0.15, blue: 0.16)
        static let tile = Color(red: 0.13, green: 0.13, blue: 0.14)
        static let stroke = Color.white.opacity(0.08)

        static let primaryText = Color.white
        static let secondaryText = Color(white: 0.58)
        static let tertiaryText = Color(white: 0.38)

        static let liveGreen = Color(red: 0.20, green: 0.84, blue: 0.46)
        static let accent = liveGreen
        static let proGold = Color(red: 0.98, green: 0.78, blue: 0.18)
        static let recording = Color(red: 0.94, green: 0.27, blue: 0.23)
        static let processing = Color(red: 0.36, green: 0.62, blue: 0.98)

        static let settingsGrouped = Color(red: 0.11, green: 0.11, blue: 0.12)
        static let tabBarGlass = Color.white.opacity(0.06)
        static let tabSelection = Color(white: 0.18)
    }

    enum Layout {
        static let screenPadding: CGFloat = 16
        static let cardRadius: CGFloat = 22
        static let tileRadius: CGFloat = 18
        static let pillRadius: CGFloat = 14
        static let tabBarRadius: CGFloat = 28
        static let glassCornerRadius: CGFloat = 28
    }

    enum Typography {
        static let largeTitle = Font.system(size: 34, weight: .bold)
        static let title = Font.system(.title3, weight: .bold)
        static let section = Font.system(size: 13, weight: .regular)
        static let body = Font.system(.body)
        static let task = Font.system(.body, weight: .medium)
        static let checklist = Font.system(.callout, weight: .medium)
        static let caption = Font.system(.caption, weight: .medium)
        static let monoCaption = Font.system(.caption, design: .monospaced, weight: .medium)
    }
}

extension View {
    func liveCard(radius: CGFloat = Theme.Layout.cardRadius) -> some View {
        background(Theme.Palette.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
