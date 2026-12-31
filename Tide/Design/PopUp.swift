import SwiftUI

// tidaily's own pop-up. The phone's version floats in from the edges inside a
// glass box (since iOS 26), which boxes in the painted top. This one is only
// the paper: it slides up over the page, edge to edge, with the page dimmed
// behind it. Used for everything that comes partway up; pages that fill the
// screen are still ordinary sheets.

/// What a pop-up tells the views inside it.
struct PopUpActions {
    /// Slides it away. Does nothing outside a pop-up.
    var close: () -> Void = {}
    /// Where the words are now, so a pull down only closes from the top.
    var wordsMoved: (CGFloat) -> Void = { _ in }
}

private struct PopUpActionsKey: EnvironmentKey {
    static let defaultValue = PopUpActions()
}

extension EnvironmentValues {
    var popUp: PopUpActions {
        get { self[PopUpActionsKey.self] }
        set { self[PopUpActionsKey.self] = newValue }
    }
}

/// How far up a pop-up comes to begin with.
enum PopUpHeight: Equatable {
    /// Just past halfway, with room to pull it taller.
    case half
    /// This many points, plus the bit under the home bar.
    case points(CGFloat)

    /// All the way up from the start, for a longer read.
    static let tall = PopUpHeight.points(.infinity)
}

enum PopUpLayout {
    /// Page left showing above a pop-up that's all the way up.
    static let topGap: CGFloat = 64
    /// How far a pull has to go to count.
    static let pull: CGFloat = 90

    static func height(_ height: PopUpHeight, expanded: Bool, screen: CGFloat) -> CGFloat {
        let tallest = max(screen - topGap, 0)
        if expanded { return tallest }
        switch height {
        case .half: return min(screen * 0.58, tallest)
        case .points(let points): return min(points, tallest)
        }
    }

    enum Move: Equatable { case close, shrink, grow, stay }

    /// What letting go of the painted top does.
    static func move(pulled: CGFloat, expanded: Bool, canGrow: Bool) -> Move {
        if pulled > pull { return expanded ? .shrink : .close }
        if pulled < -pull / 2, canGrow, !expanded { return .grow }
        return .stay
    }
}

private struct PopUpLayer<Content: View>: View {
    let height: PopUpHeight
    let onClosed: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var isUp = false
    @State private var isClosing = false
    @State private var expanded = false
    @State private var pulled: CGFloat = 0
    @State private var words = WordsSpot()
    /// Where the latest pull on the words began, and whether they were at the top then.
    @State private var pullStart: CGPoint?
    @State private var pullFromTop = false

    /// Where the words are. Kept outside the view's state: they move on every
    /// frame of a scroll, and nothing needs redrawing when they do.
    private final class WordsSpot {
        /// Before any scrolling.
        var rest: CGFloat?
        var now: CGFloat = 0
    }

    private var atTop: Bool {
        guard let rest = words.rest else { return true }
        return words.now >= rest - 2
    }

    var body: some View {
        GeometryReader { screen in
            let tall = PopUpLayout.height(height, expanded: expanded, screen: screen.size.height)

            ZStack(alignment: .bottom) {
                Color.black.opacity(isUp ? 0.24 : 0)
                    .contentShape(Rectangle())
                    .onTapGesture { close() }
                    .accessibilityHidden(true)

                content()
                    .environment(\.popUp, PopUpActions(close: close, wordsMoved: wordsMoved))
                    .coordinateSpace(name: PopUpSpace.name)
                    .simultaneousGesture(pullOnWords)
                    .overlay(alignment: .top) { handle }
                    .frame(height: tall)
                    .offset(y: isUp ? max(pulled, 0) : tall + 40)
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { close() }
            }
            .frame(width: screen.size.width, height: screen.size.height, alignment: .bottom)
        }
        .ignoresSafeArea()
        .background { PageHold().allowsHitTesting(false).accessibilityHidden(true) }
        .onAppear {
            withAnimation(.spring(duration: 0.42, bounce: 0)) { isUp = true }
        }
    }

    /// The painted top is the handle: pull it down to close, up for more.
    private var handle: some View {
        Color.clear
            .frame(height: CGFloat(TidePainting.dry - 4))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .global)
                    .onChanged { pulled = $0.translation.height }
                    .onEnded { drag in
                        settle(PopUpLayout.move(pulled: drag.translation.height,
                                                expanded: expanded, canGrow: height == .half))
                    }
            )
            .accessibilityHidden(true)
    }

    /// Pulling down on the words closes it too, but only from the top.
    private var pullOnWords: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .onChanged { drag in
                if pullStart != drag.startLocation {
                    pullStart = drag.startLocation
                    pullFromTop = atTop
                }
            }
            .onEnded { drag in
                let down = drag.translation.height
                let mostlyDown = down > abs(drag.translation.width) * 1.5
                if pullFromTop, mostlyDown, down > PopUpLayout.pull { close() }
            }
    }

    private func wordsMoved(_ y: CGFloat) {
        if words.rest == nil { words.rest = y }
        words.now = y
    }

    private func settle(_ move: PopUpLayout.Move) {
        switch move {
        case .close:
            close()
        case .grow, .shrink, .stay:
            withAnimation(.spring(duration: 0.35, bounce: 0)) {
                if move == .grow { expanded = true }
                if move == .shrink { expanded = false }
                pulled = 0
            }
        }
    }

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        withAnimation(.easeIn(duration: 0.24)) { isUp = false } completion: { onClosed() }
    }
}

/// Keeps the page under a pop-up where it is. When that page is a sheet, the
/// phone lets any pull move it, even one that can't close it, so a pull on the
/// pop-up took the page along. Its pull is switched off until the pop-up goes.
private struct PageHold: UIViewRepresentable {
    func makeUIView(context: Context) -> PageHoldView { PageHoldView() }
    func updateUIView(_ view: PageHoldView, context: Context) {}
}

final class PageHoldView: UIView {
    /// Only the ones this pop-up switched off, so it puts back no others.
    private var held: [UIGestureRecognizer] = []

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil { letGo() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { hold() }
    }

    private func hold() {
        var above = superview
        while let view = above, !(view is UIWindow) {
            // a scroll view's own pan is for scrolling, not for moving the page
            if !(view is UIScrollView) {
                for pull in view.gestureRecognizers ?? [] where pull is UIPanGestureRecognizer && pull.isEnabled {
                    pull.isEnabled = false
                    held.append(pull)
                }
            }
            above = view.superview
        }
    }

    private func letGo() {
        held.forEach { $0.isEnabled = true }
        held = []
    }
}

enum PopUpSpace {
    static let name = "popUp"
}

private struct OnePopUp: Identifiable { let id = 0 }

extension View {
    /// The same, for a page with only one thing to pop up.
    func popUp<Content: View>(
        isPresented: Binding<Bool>,
        height: PopUpHeight = .half,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        popUp(item: Binding<OnePopUp?>(get: { isPresented.wrappedValue ? OnePopUp() : nil },
                                       set: { isPresented.wrappedValue = $0 != nil }),
              height: height) { _ in content() }
    }

    /// Shows a pop-up over this whole page while `item` has something in it.
    /// Close it from inside with `@Environment(\.popUp)`.
    func popUp<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        height: PopUpHeight = .half,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        overlay {
            if let value = item.wrappedValue {
                PopUpLayer(height: height, onClosed: { item.wrappedValue = nil }) {
                    content(value)
                }
                .id(value.id)
            }
        }
        // on a page that's a sheet itself, a pull belongs to the pop-up
        .interactiveDismissDisabled(item.wrappedValue != nil)
    }
}
