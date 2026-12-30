import SwiftUI
import UIKit

// MARK: - Palette
// Warm paper + soft ink by day (a nod to Nobody Wants This' 70s warmth),
// near-black night mode with cream ink (a nod to Co–Star).

enum Palette {
    static let paper = Color.dynamic(light: 0xF3ECE0, dark: 0x141210)
    static let ink = Color.dynamic(light: 0x1F1B17, dark: 0xEEE6D8)
    static var soft: Color { ink.opacity(0.58) }
    static var faint: Color { ink.opacity(0.16) }
}

extension Color {
    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

extension Color {
    /// A fixed (non-adaptive) color from a hex value, for artwork.
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Type
// Serif (New York) for voice, small monospaced lowercase labels for structure.

enum TideFont {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .serif) }
    static func body(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .regular, design: .serif) }
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .medium, design: .monospaced) }
}

/// Small lowercase, letter‑spaced label. Used everywhere as quiet structure.
struct Eyebrow: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.lowercased())
            .font(TideFont.label())
            .tracking(1.6)
            .foregroundStyle(Palette.soft)
    }
}

/// A paragraph with an eyebrow above it.
struct Prose: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(title)
            Text(text)
                .font(TideFont.body(17))
                .lineSpacing(5)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The one disclaimer in the app. It lives in settings.
struct Disclaimer: View {
    var body: some View {
        Text("everything in tidaily is a suggestion to support your cycle. none of it is meant to diagnose, treat, heal or cure anything. if you're pregnant, nursing or taking medication, check with your clinician before adding herbs.")
            .font(TideFont.label(10))
            .lineSpacing(3)
            .foregroundStyle(Palette.soft)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Controls

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// A hand-drawn pill button.
struct InkButton: View {
    let title: String
    var seed: UInt64 = 7
    /// nil = a pill; a number gives a hand-drawn rounded rectangle.
    var cornerRadius: Double? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            InkButtonLabel(title: title, seed: seed, cornerRadius: cornerRadius)
        }
        .buttonStyle(PressStyle())
    }
}

/// The look of an InkButton, for use inside a ShareLink.
struct InkButtonLabel: View {
    let title: String
    var seed: UInt64 = 7
    var cornerRadius: Double? = nil

    var body: some View {
        Text(title)
            .font(TideFont.body(18))
            .foregroundStyle(Palette.ink)
            .padding(.vertical, 17)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    WobblyCapsule(seed: seed, cornerRadius: cornerRadius)
                        .stroke(Palette.ink, lineWidth: 1.2)
                    WobblyCapsule(seed: seed &+ 11, amount: 2.2, cornerRadius: cornerRadius)
                        .stroke(Palette.ink.opacity(0.25), lineWidth: 0.8)
                }
            }
            .contentShape(Rectangle())
    }
}

/// A hand-placed label to tap on and off: slightly crooked, with a soft
/// painted wash when picked.
struct InkPill: View {
    let word: String
    let on: Bool
    let fill: Color
    var line: Color = Palette.ink
    let action: () -> Void

    var body: some View {
        let seed = UInt64(word.count * 7 + 3)
        let tilt = Double(Int(seed % 5) - 2) * 0.45
        Button(action: action) {
            Text(word)
                .font(TideFont.body(18))
                .foregroundStyle(Palette.ink)
                .padding(.vertical, 9)
                .padding(.horizontal, 17)
                .background {
                    ZStack {
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 12)
                            .fill(on ? fill : Palette.paper.opacity(0.35))
                        WobblyCapsule(seed: seed, amount: 1, cornerRadius: 12)
                            .stroke(line.opacity(on ? 0.8 : 0.5), lineWidth: 1.1)
                    }
                }
                .rotationEffect(.degrees(tilt))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Italic serif text link with a hand-drawn underline.
struct InkLink: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { InkLinkLabel(title: title) }
            .buttonStyle(PressStyle())
    }
}

/// The look of an InkLink, for use inside a NavigationLink.
struct InkLinkLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(TideFont.body(17))
            .italic()
            .foregroundStyle(Palette.ink)
            .padding(.bottom, 6)
            .overlay(alignment: .bottom) {
                WobblyLine(seed: UInt64(title.count), amplitude: 1)
                    .stroke(Palette.ink.opacity(0.55), lineWidth: 1)
                    .frame(height: 4)
            }
            .contentShape(Rectangle())
    }
}

/// "are you sure?" on tidaily's own paper, in place of the phone's pop-up.
struct InkConfirm: View {
    @Environment(\.popUp) private var popUp
    let title: String
    let message: String
    let yes: String
    let no: String
    let action: () -> Void

    var body: some View {
        ZStack {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Text(title)
                        .font(TideFont.display(32))
                        .italic()
                        .foregroundStyle(Palette.ink)
                    Text(message)
                        .font(TideFont.body(17))
                        .lineSpacing(3)
                        .foregroundStyle(Palette.soft)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

                InkButton(title: yes, seed: 61) {
                    popUp.close()
                    action()
                }
                InkLink(title: no) { popUp.close() }
            }
            .padding(28)
        }
        .tidePopUp()
    }
}

/// A big number with a quiet note beneath, for values tide has learned.
struct LearnedValue: View {
    let value: Int
    let note: String

    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(TideFont.display(58))
                .monospacedDigit()
            Eyebrow(note)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Eyebrow title with a quiet "close" on the right, for sheets.
struct SheetHeader: View {
    let title: String
    let close: () -> Void
    @Environment(\.popUp) private var popUp

    var body: some View {
        HStack {
            Eyebrow(title)
            Spacer()
            Button(action: close) {
                Text("close")
                    .font(TideFont.label(12))
                    .tracking(1.2)
                    .foregroundStyle(Palette.ink)
                    .padding(8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .named(PopUpSpace.name)).minY
        } action: { popUp.headerMoved($0) }
    }
}

/// Big number between two hand-drawn circle buttons.
struct InkStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: String

    var body: some View {
        HStack(spacing: 28) {
            circle("–", seed: 21) { if value > range.lowerBound { value -= 1 } }
                .opacity(value > range.lowerBound ? 1 : 0.3)
            VStack(spacing: 2) {
                Text("\(value)")
                    .font(TideFont.display(58))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Eyebrow(unit)
            }
            .frame(minWidth: 96)
            circle("+", seed: 34) { if value < range.upperBound { value += 1 } }
                .opacity(value < range.upperBound ? 1 : 0.3)
        }
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.selection, trigger: value)
        .animation(.snappy, value: value)
    }

    private func circle(_ symbol: String, seed: UInt64, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(TideFont.body(24))
                .foregroundStyle(Palette.ink)
                .frame(width: 52, height: 52)
                .background(WobblyCircle(seed: seed, wobble: 0.06).stroke(Palette.ink, lineWidth: 1.2))
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
    }
}
