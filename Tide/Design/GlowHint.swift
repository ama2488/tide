import SwiftUI

// A quiet hint that something can be tapped: a soft paper-coloured glow
// swells behind it and it lifts a little, like a button about to be pressed.
// On the home page, three things take turns at random until the first tap.

enum GlowTarget: Hashable, CaseIterable {
    case eat, mermaid, rituals
}

/// Which glow targets are on screen right now. A plain reference, not state,
/// so scrolling can update it without re-rendering the page.
final class GlowSpots {
    var visible: Set<GlowTarget> = []
    /// Height of the visible page.
    var viewport: CGFloat = 800
}

extension View {
    /// Glow and lift while `on`.
    func glowHint(_ on: Bool) -> some View {
        modifier(GlowHint(on: on))
    }

    /// Keeps `spots` up to date with whether this view is on screen, in the
    /// home page's scroll space.
    func glowSpot(_ target: GlowTarget, in spots: GlowSpots) -> some View {
        func record(_ frame: CGRect) {
            if frame.maxY > 80 && frame.minY < spots.viewport - 60 {
                spots.visible.insert(target)
            } else {
                spots.visible.remove(target)
            }
        }
        return self
            .background {
                GeometryReader { proxy in
                    Color.clear.onAppear { record(proxy.frame(in: .named("todayScroll"))) }
                }
            }
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named("todayScroll"))
            } action: { frame in
                record(frame)
            }
    }
}

struct GlowHint: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        content
            .background {
                Ellipse()
                    .fill(Palette.paper.opacity(on ? 0.85 : 0))
                    .padding(.horizontal, -26)
                    .padding(.vertical, -14)
                    .blur(radius: 14)
                    .allowsHitTesting(false)
            }
            .scaleEffect(on ? 1.035 : 1)
            .offset(y: on ? -2.5 : 0)
            .shadow(color: .black.opacity(on ? 0.12 : 0), radius: on ? 8 : 0, y: on ? 4 : 0)
    }
}
