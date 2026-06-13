import SwiftUI

/// Spring-only motion vocabulary. Per the product spec we deliberately avoid
/// `.linear` and `.easeInOut`; every state change uses iOS 17+ spring physics
/// so transitions feel fluid and physical.
enum Motion {
    /// Default for toggles, card insertions, and island expansions.
    static let standard: Animation = .spring(duration: 0.4, bounce: 0.2)

    /// Slightly faster + tighter for small control state changes.
    static let snappy: Animation = .spring(duration: 0.3, bounce: 0.15)

    /// Extra bounce for celebratory moments (e.g. the "saved" checkmark).
    static let bouncy: Animation = .spring(duration: 0.5, bounce: 0.38)

    /// Used when morphing the Dynamic Island between compact and expanded.
    static let islandMorph: Animation = .spring(duration: 0.45, bounce: 0.25)
}

extension View {
    /// Applies the standard spring to value changes.
    func springy<V: Equatable>(_ value: V) -> some View {
        animation(Motion.standard, value: value)
    }
}
