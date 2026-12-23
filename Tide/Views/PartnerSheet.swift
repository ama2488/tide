import SwiftUI

/// Settings → share with a partner: turn it on, send one link, and their page
/// keeps up by itself.
struct PartnerView: View {
    @EnvironmentObject private var store: CycleStore
    @EnvironmentObject private var partner: PartnerSync
    @State private var name = ""
    @State private var asking: Question?
    @State private var failed = false
    @State private var copied = false
    @FocusState private var naming: Bool

    private enum Question: String, Identifiable {
        case stop, replace
        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 40) {
                    intro
                    toggle
                    if partner.isSharing {
                        nameField
                        feelings
                        invite
                        if partner.link != nil { newLink }
                    }
                    if !partner.isSharing, partner.hasUnfinishedDeletes {
                        quiet("sharing is off. their page goes away as soon as you're online.")
                    }
                }
                .padding(28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear { name = partner.name }
        .onDisappear(perform: saveName)
        .onChange(of: naming) { if !naming { saveName() } }
        .onChange(of: name) {
            if name.count > PartnerRecord.longestName { name = String(name.prefix(PartnerRecord.longestName)) }
        }
        .sheet(item: $asking) { question in
            switch question {
            case .stop:
                InkConfirm(title: "stop sharing?",
                           message: "their page goes away, and the link stops working.",
                           yes: "stop sharing", no: "keep sharing") {
                    withAnimation(.easeInOut(duration: 0.3)) { partner.stop() }
                }
            case .replace:
                InkConfirm(title: "replace the link?",
                           message: "the old one stops working, and you'll send your partner a new one.",
                           yes: "replace it", no: "keep this one") {
                    attempt { try partner.newLink() }
                }
            }
        }
    }

    // MARK: sections

    private var intro: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("share with a partner")
                .font(TideFont.display(34))
                .italic()
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("they get their own page: where you are in your cycle, what's going on in your body, and good ways to be there today.")
                .font(TideFont.body(17))
                .lineSpacing(3)
                .foregroundStyle(Palette.soft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var toggle: some View {
        VStack(alignment: .leading, spacing: 16) {
            Toggle(isOn: Binding(
                get: { partner.isSharing },
                set: { on in
                    if on {
                        withAnimation(.easeInOut(duration: 0.3)) { attempt { try partner.start() } }
                        if !partner.hasName { naming = true }
                    } else {
                        asking = .stop
                    }
                }
            )) {
                Text("share my cycle")
                    .font(TideFont.body(17))
                    .foregroundStyle(Palette.ink)
            }
            .tint(Phase.menstrual.color)
            if failed { quiet("that didn't work. try again in a moment.") }
            quiet("shared: your latest period's first day, your cycle and period lengths, and what would help today, if you pick something in the check-in.")
            quiet("never shared: flow, past periods, your patterns, your rituals.")
            if store.healthConnected {
                quiet("this includes a period start that came from apple health.")
            }
        }
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("what they call you")
            TextField("your name", text: $name, prompt: Text("your name").foregroundStyle(Palette.faint))
                .font(TideFont.body(20))
                .foregroundStyle(Palette.ink)
                .focused($naming)
                .submitLabel(.done)
                .onSubmit(saveName)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    WobblyLine(seed: 12, amplitude: 1)
                        .stroke(Palette.ink.opacity(0.4), lineWidth: 1)
                        .frame(height: 4)
                }
        }
    }

    private var feelings: some View {
        Toggle(isOn: $partner.sharesFeelings) {
            VStack(alignment: .leading, spacing: 4) {
                Text("how you feel")
                    .font(TideFont.body(17))
                    .foregroundStyle(Palette.ink)
                Eyebrow("today's check-in, just for that day")
            }
        }
        .tint(Phase.menstrual.color)
    }

    @ViewBuilder
    private var invite: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let link = partner.link {
                ShareLink(item: link) {
                    InkButtonLabel(title: "send the invite", filled: true, seed: 53)
                }
                .buttonStyle(PressStyle())
                // plain text, so it pastes anywhere. the share sheet's own copy
                // only pastes where a link is expected
                InkLink(title: copied ? "copied" : "copy the link") {
                    UIPasteboard.general.string = link.absoluteString
                    copied = true
                }
                .frame(maxWidth: .infinity)
                .sensoryFeedback(.success, trigger: copied) { _, now in now }
                .task(id: copied) {
                    guard copied else { return }
                    try? await Task.sleep(for: .seconds(2))
                    copied = false
                }
                PartnerNote()
            } else if !partner.hasName {
                quiet("add what they call you, and your invite will be ready.")
            } else if partner.status == .waiting {
                InkButton(title: "try again", seed: 53) { Task { await partner.sync(store: store) } }
                quiet("couldn't get your invite ready. check your connection.")
            } else {
                quiet("getting your invite ready…")
            }
            quiet("you send it once. after that their page keeps up when you log a period or check in. it's scrambled before it leaves your phone, and only their link can open it. anyone with the link can see the page.")
        }
    }

    private var newLink: some View {
        VStack(alignment: .leading, spacing: 12) {
            InkLink(title: "replace the link") { asking = .replace }
            quiet("if the old one went somewhere it shouldn't have.")
        }
    }

    private func quiet(_ text: String) -> some View {
        Text(text)
            .font(TideFont.body(15))
            .lineSpacing(3)
            .foregroundStyle(Palette.soft)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: actions

    /// Saved when you're done typing, so half a name is never sent.
    private func saveName() {
        name = PartnerRecord.clean(name)
        if partner.name != name { partner.name = name }
    }

    private func attempt(_ change: () throws -> Void) {
        do {
            try change()
            failed = false
        } catch { failed = true }
    }
}

/// "shared with your partner", wherever something you do changes their page.
/// Shows nothing when sharing is off.
struct PartnerNote: View {
    @EnvironmentObject private var partner: PartnerSync

    var body: some View {
        if partner.link != nil {
            switch partner.status {
            case .sent: Eyebrow("shared with your partner")
            case .waiting: Eyebrow("will share when you're back online")
            case .idle, .sending: Eyebrow("sharing…")
            }
        }
    }
}
