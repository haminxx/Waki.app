import SwiftUI

/// Renders the LLM's markdown summary. Uses `AttributedString`'s markdown
/// parser with whitespace/line-break preservation so multi-line notes keep
/// their structure, while still honoring inline **bold** / *italic* styling.
struct MarkdownText: View {
    let markdown: String
    var font: Font = Theme.Typography.body
    var color: Color = Theme.Palette.primaryText

    var body: some View {
        Text(attributedString)
            .font(font)
            .foregroundStyle(color)
            .tint(Theme.Palette.accent)
            .textSelection(.enabled)
    }

    private var attributedString: AttributedString {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        if let parsed = try? AttributedString(markdown: markdown, options: options) {
            return parsed
        }
        return AttributedString(markdown)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        MarkdownText(markdown: "**Design inspiration**\n\nA brutalist building — raw *concrete* texture against morning light.")
            .padding()
    }
}
