import SwiftUI

// Temporary, for finding what makes the home page scroll slowly. In builds run
// from Xcode a small button turns off one part of the page at a time and shows
// how smoothly it's going. TestFlight and the App Store never show it, and
// there the page is always `asIs`.

enum ScrollTest: Int, CaseIterable {
    case asIs, noPainting, paintingInPieces, noPatches, noFade, stillArt, noMoon

    var name: String {
        switch self {
        case .asIs: "as it is"
        case .noPainting: "no painting"
        case .paintingInPieces: "painting in pieces"
        case .noPatches: "no soft patches"
        case .noFade: "no top fade"
        case .stillArt: "nothing moving"
        case .noMoon: "no moon"
        }
    }

    var next: ScrollTest { ScrollTest(rawValue: rawValue + 1) ?? .asIs }
}

private struct ScrollTestKey: EnvironmentKey {
    static let defaultValue = ScrollTest.asIs
}

extension EnvironmentValues {
    var scrollTest: ScrollTest {
        get { self[ScrollTestKey.self] }
        set { self[ScrollTestKey.self] = newValue }
    }
}

#if DEBUG
/// Counts screen updates, and how often the painting gets painted.
final class ScrollMeter: NSObject, ObservableObject {
    static let shared = ScrollMeter()

    @Published private(set) var reading = ""

    private var link: CADisplayLink?
    private var began: CFTimeInterval = 0
    private var last: CFTimeInterval = 0
    private var frames = 0
    private var longest: CFTimeInterval = 0
    private var paintings = 0
    private let lock = NSLock()

    /// Called from wherever the painting is drawn, which isn't the main thread.
    func painted() {
        lock.lock()
        paintings += 1
        lock.unlock()
    }

    func start() {
        guard link == nil else { return }
        let new = CADisplayLink(target: self, selector: #selector(tick(_:)))
        new.add(to: .main, forMode: .common)
        link = new
    }

    /// A fresh count of paintings for each test.
    func reset() {
        lock.lock()
        paintings = 0
        lock.unlock()
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        if began == 0 { began = now; last = now }
        frames += 1
        longest = max(longest, now - last)
        last = now
        guard now - began >= 1 else { return }
        lock.lock()
        let painted = paintings
        lock.unlock()
        let speed = Int((Double(frames) / (now - began)).rounded())
        reading = "\(speed) fps · longest wait \(Int(longest * 1000)) ms · painted \(painted)"
        began = now
        frames = 0
        longest = 0
    }
}

struct ScrollTestButton: View {
    @Binding var test: ScrollTest
    @ObservedObject private var meter = ScrollMeter.shared

    var body: some View {
        Button {
            ScrollMeter.shared.reset()
            test = test.next
        } label: {
            VStack(spacing: 2) {
                Text("test \(test.rawValue + 1) of \(ScrollTest.allCases.count) · \(test.name)")
                Text(meter.reading)
                if ProcessInfo.processInfo.isLowPowerModeEnabled { Text("low power mode is on") }
            }
            .font(.system(size: 12, weight: .medium, design: .monospaced))
            .foregroundStyle(Color.black)
            .padding(10)
            .background(Color.white)
        }
        .buttonStyle(.plain)
        .padding(.bottom, 30)
        .onAppear { ScrollMeter.shared.start() }
    }
}
#endif
