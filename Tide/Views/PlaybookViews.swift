import SwiftUI

/// Every question and your answers, from the partner settings.
struct PlaybookView: View {
    @EnvironmentObject private var partner: PartnerSync
    @Environment(\.dismiss) private var dismiss
    @State private var editing: PlaybookQuestion?

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    SheetHeader(title: "") { dismiss() }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("how to help me")
                            .font(TideFont.display(38))
                            .italic()
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("answer once. your partner sees each one when it fits.")
                            .font(TideFont.body(18))
                            .italic()
                            .foregroundStyle(Palette.soft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(PlaybookQuestion.allCases) { q in
                            Button { editing = q } label: { row(q) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                .padding(28)
            }
        }
        .sheet(item: $editing) { q in
            PlaybookQuestionView(question: q, asked: false)
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
    }

    private func row(_ q: PlaybookQuestion) -> some View {
        let answer = partner.playbook.answer(to: q)
        return VStack(alignment: .leading, spacing: 5) {
            Text(q.words)
                .font(TideFont.display(23))
                .italic()
                .foregroundStyle(Palette.ink)
            Text(partner.whenSeen(q))
                .font(TideFont.body(15))
                .italic()
                .foregroundStyle(Palette.soft)
            if !answer.isEmpty {
                Text(answer)
                    .font(TideFont.body(19))
                    .foregroundStyle(Palette.ink)
                    .padding(.top, 3)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 18)
        .overlay(alignment: .top) {
            Rectangle().fill(Palette.ink.opacity(0.15)).frame(height: 1)
        }
        .contentShape(Rectangle())
    }
}

/// One question, with how the answer will look on a partner's page.
struct PlaybookQuestionView: View {
    @EnvironmentObject private var partner: PartnerSync
    @Environment(\.dismiss) private var dismiss
    let question: PlaybookQuestion
    /// Opened from the check-in, where it can also be turned down for good.
    let asked: Bool
    @State private var text = ""
    @FocusState private var writing: Bool

    private var clean: String { Playbook.clean(text) }
    private var hadAnswer: Bool { !partner.playbook.answer(to: question).isEmpty }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 26) {
                    SheetHeader(title: "") { dismiss() }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(question.words)
                            .font(TideFont.display(38))
                            .italic()
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("tap what's true, or write your own.")
                            .font(TideFont.body(18))
                            .italic()
                            .foregroundStyle(Palette.soft)
                    }
                    ideas
                    field
                    if !clean.isEmpty { preview }
                    actions
                }
                .padding(28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear { text = partner.playbook.answer(to: question) }
        .onChange(of: text) {
            var short = text
            while !short.isEmpty, !Playbook.fits(Playbook.plain(short)) { short.removeLast() }
            if short != text { text = short }
        }
        .presentationDetents([.large])
        .presentationBackground(Palette.paper)
    }

    private var ideas: some View {
        FlowLayout(spacing: 12, lineSpacing: 14) {
            ForEach(question.ideas, id: \.self) { idea in
                let on = Playbook.has(idea, in: text)
                let full = !on && Playbook.toggling(idea, in: text) == text
                InkPill(word: idea, on: on, fill: Color(hex: 0xE2AE52).opacity(0.6)) {
                    writing = false
                    withAnimation(.easeInOut(duration: 0.2)) { text = Playbook.toggling(idea, in: text) }
                }
                .disabled(full)
                .opacity(full ? 0.4 : 1)
            }
        }
        .sensoryFeedback(.selection, trigger: question.ideas.filter { Playbook.has($0, in: text) })
    }

    private var field: some View {
        TextField("your answer", text: $text, prompt: Text("in your words").foregroundStyle(Palette.faint), axis: .vertical)
            .font(TideFont.body(20))
            .foregroundStyle(Palette.ink)
            .lineLimit(2...6)
            .focused($writing)
            .padding(18)
            .background {
                WobblyCapsule(seed: 17, amount: 1, cornerRadius: 14)
                    .stroke(Palette.ink.opacity(0.5), lineWidth: 1.1)
            }
    }

    private var preview: some View {
        let seen = question.seen(clean, from: partner.name)
        return VStack(alignment: .leading, spacing: 12) {
            Eyebrow("what your partner sees")
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(seen.label)
                Text(seen.words)
                    .font(TideFont.body(21))
                    .italic()
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
            .background {
                WobblyCapsule(seed: 23, amount: 1, cornerRadius: 12)
                    .fill(Color(hex: 0x5B7F86).opacity(0.26))
            }
            Text(partner.whenSeen(question))
                .font(TideFont.body(15))
                .foregroundStyle(Palette.soft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 18) {
            if !clean.isEmpty {
                InkButton(title: "save it", seed: 53) {
                    partner.playbook.set(text, for: question)
                    dismiss()
                }
            }
            if hadAnswer {
                InkLink(title: "take it out") {
                    partner.playbook.set("", for: question)
                    dismiss()
                }
            } else if asked {
                InkLink(title: "not this one") {
                    partner.playbook.skip(question)
                    dismiss()
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private extension PartnerSync {
    func whenSeen(_ q: PlaybookQuestion) -> String {
        q.needsFeelings && !sharesFeelings ? "sent only if you share how you feel. that's off right now." : q.shows
    }
}
