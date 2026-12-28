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
    @State private var showsPlaybook = false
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
                        pronouns
                        feelings
                        playbook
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
        .popUp(item: $asking, height: .points(400)) { question in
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

    /// Filled in next to the link when it's shared, ready to edit. Opened from the
    /// home screen, their page fills the screen like an app.
    private static let note = "here's my tidaily page, just for you. to keep it like an app: open it, tap share (it might be under the ••• button), then \"add to home screen\"."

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
            quiet("shared: your latest period's first day, your cycle and period lengths, what would help today, if you pick something in the check-in, and your playbook, if you write one.")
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

    private var pronouns: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow("how their page talks about you")
            FlowLayout(spacing: 12, lineSpacing: 14) {
                ForEach(Pronouns.allCases) { p in
                    let on = partner.pronouns == p
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { partner.pronouns = p }
                    } label: {
                        Text(p.word)
                            .font(TideFont.body(18))
                            .foregroundStyle(Palette.ink)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 17)
                            .background {
                                ZStack {
                                    WobblyCapsule(seed: 31, amount: 1, cornerRadius: 12)
                                        .fill(on ? Color(hex: 0xE2AE52).opacity(0.6) : Palette.paper.opacity(0.35))
                                    WobblyCapsule(seed: 31, amount: 1, cornerRadius: 12)
                                        .stroke(Palette.ink.opacity(on ? 0.8 : 0.5), lineWidth: 1.1)
                                }
                            }
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: partner.pronouns)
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

    private var playbook: some View {
        Button { showsPlaybook = true } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("your playbook")
                        .font(TideFont.body(17))
                        .foregroundStyle(Palette.ink)
                    Eyebrow("things worth knowing about you")
                }
                Spacer()
                Text("→")
                    .font(TideFont.body(17))
                    .foregroundStyle(Palette.soft)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showsPlaybook) { PlaybookView() }
    }

    @ViewBuilder
    private var invite: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let link = partner.link {
                ShareLink(item: link, message: Text(Self.note)) {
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
                if partner.isBehind { PartnerNote() }
            } else if !partner.hasName {
                quiet("add what they call you, and your invite will be ready.")
            } else if partner.status == .waiting {
                InkButton(title: "try again", seed: 53) { Task { await partner.sync(store: store) } }
                quiet("couldn't get your invite ready. check your connection.")
            } else {
                quiet("getting your invite ready…")
            }
            if partner.link != nil { quiet("the invite tells them how to add their page to their home screen, so it opens like an app.") }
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

/// What a partner sees of the period log, or that they'll see it later.
/// Shows nothing when sharing is off.
struct PartnerNote: View {
    static let behind = "will share when you're back online"
    @EnvironmentObject private var partner: PartnerSync

    var body: some View {
        if partner.link != nil {
            Eyebrow(partner.isBehind ? Self.behind : "your partner only sees the latest start")
        }
    }
}
