import SwiftUI

struct LessonView: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let trail: Trail
    let round: Round
    @State private var typedAnswer = ""
    @State private var heardPhrase = false
    @State private var useTranslation = false
    private var card: Card { round.current }
    private var advancedChallenge: Bool { trail.language != nil && store.book.languageLevel == .advanced }
    private var listeningChallenge: Bool { advancedChallenge && round.isListeningChallenge && !useTranslation }
    private var questionText: String {
        guard advancedChallenge else { return round.feedback }
        if useTranslation && !round.isSolved && round.missed.isEmpty { return round.question }
        return round.advancedPrompt
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height * 1.1
            let big = min(geo.size.width, geo.size.height) > 615
            let short = geo.size.height < 665
            let available = max(195, geo.size.height - 87)
            VStack(spacing: 8) {
                HStack {
                    RoundButton(icon: "chevron.left", label: "Save and go to lessons") { store.openLessons(trail) }
                        .disabled(voice.reading)
                    Spacer(minLength: 4)
                    progress
                    Spacer(minLength: 4)
                    SoundButton()
                }.frame(maxWidth: 995)

                ScrollView(showsIndicators: false) {
                    Group {
                        if wide {
                            HStack(spacing: big ? 30 : 18) {
                                question(size: min(available * 0.55,geo.size.width * 0.23,310),
                                         font: big ? 29 : 19)
                                    .frame(maxWidth: .infinity)
                                options(size: big ? 79 : 51, height: big ? 158 : 96)
                                    .frame(maxWidth: .infinity)
                            }
                            .frame(maxWidth: 1050)
                        } else {
                            VStack(spacing: big ? 30 : (short ? 13 : 21)) {
                                question(size: min(available * 0.39,geo.size.width * 0.6,310),
                                         font: big ? 32 : short ? 21 : 25)
                                options(size: big ? 85 : short ? 50 : 63,
                                        height: big ? 172 : short ? 97 : 125)
                            }.frame(maxWidth: 740)
                        }
                    }
                    .frame(minHeight: available)
                    .padding(.horizontal, 2)
                    .padding(.bottom, 9)
                    .id(card.id)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, big ? 30 : 14).padding(.top, 8)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: round.chosen.count)
        .onChange(of: card.id) { _, _ in
            typedAnswer = ""
            heardPhrase = false
            useTranslation = false
        }
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0..<round.cards.count, id: \.self) { index in
                Image(systemName: index < round.chosen.count ? "star.fill" : "star")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundStyle(index < round.chosen.count ? Color(garden: 0xF39E0E) : Color.ink.opacity(0.25))
            }
        }
        .padding(.vertical, 10).padding(.horizontal, 15)
        .bubble(corner: 24, depth: 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(trail.title), \(round.chosen.count) of \(round.cards.count) stars")
    }

    private func question(size: CGFloat, font: CGFloat) -> some View {
        VStack(spacing: font * 0.5) {
            if card.artwork.isEmpty || (listeningChallenge && !round.isSolved) {
                BloomPortrait(size: size, cheering: round.isSolved)
            } else {
                HStack(spacing: 1) {
                    BloomPortrait(size: size * 0.57, cheering: round.isSolved)
                    FocusArt(trail: trail, card: card, size: size * 0.91,
                             reveal: !round.missed.isEmpty || round.isSolved)
                }
                .frame(maxWidth: .infinity)
            }
            Text(store.book.dragonSpeech(questionText))
                .font(.system(size: font, weight: .heavy, design: .rounded))
                .foregroundStyle(round.isSolved ? Color.fern : .ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 15).padding(.horizontal, 13)
                .frame(maxWidth: .infinity, minHeight: 74)
                .bubble(round.isSolved ? Color(garden: 0xD8FFDE) : .cream, corner: 25)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func options(size: CGFloat, height: CGFloat) -> some View {
        if advancedChallenge {
            advancedOptions
        } else {
            standardOptions(size: size, height: height)
        }
    }

    private var advancedOptions: some View {
        VStack(spacing: 14) {
            Label(listeningChallenge ? "Listening challenge" : "Translation challenge",
                  systemImage: listeningChallenge ? "headphones" : "character.book.closed")
                .font(.headline).foregroundStyle(Color.fern)
            if round.isSolved {
                Text(card.goal ?? "")
                    .font(.title2.bold()).foregroundStyle(Color.fern)
                    .multilineTextAlignment(.center)
                    .padding(14).frame(maxWidth: .infinity)
                    .bubble(Color(garden: 0xD8FFDE), corner: 20)
                ActionButton(text: round.isLast ? "See my flower" : "Next",
                             icon: round.isLast ? "camera.macro" : "arrow.right") { store.next(trail) }
                    .disabled(voice.reading)
            } else {
                // Written responses remain local; no partial answer can earn a reward.
                if listeningChallenge || !round.missed.isEmpty {
                    ActionButton(text: listeningChallenge ? "Hear the phrase" : "Hear the answer", icon: "speaker.wave.2.fill") {
                        if let language = trail.language, let goal = card.goal {
                            heardPhrase = true
                            voice.say(goal, force: true, language: language)
                        }
                    }
                    .disabled(voice.reading || voice.micActive)
                }
                if listeningChallenge {
                    Button("Use translation instead") { useTranslation = true }
                        .font(.subheadline.bold()).foregroundStyle(Color.fern)
                        .disabled(voice.reading)
                }
                if !listeningChallenge && !round.missed.isEmpty {
                    Text(round.question).font(.subheadline.bold()).multilineTextAlignment(.center)
                }
                TextField("Type the complete phrase", text: $typedAnswer, axis: .vertical)
                    .font(.body.bold()).foregroundStyle(Color.ink)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .lineLimit(2...4)
                    .padding(14).frame(maxWidth: .infinity)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.ink, lineWidth: 1.5))
                    .disabled(voice.reading || (listeningChallenge && !heardPhrase))
                    .accessibilityLabel("Type the complete phrase")
                ActionButton(text: "Check answer", icon: "checkmark.circle.fill") {
                    store.chooseTyped(typedAnswer, trail, cardID: card.id)
                    typedAnswer = ""
                }
                .disabled(voice.reading || typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (listeningChallenge && !heardPhrase))
                if trail == .japanese {
                    Text("Japanese characters or romaji are accepted.").font(.footnote).foregroundStyle(Color.ink)
                }
            }
            if voice.reading {
                Label("Listen to \(store.book.profile.dragonName)…", systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.bold()).foregroundStyle(Color.fern)
            }
        }
    }

    private func standardOptions(size: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(card.choices) { pick in
                    answer(pick, size: size, height: height)
                }
            }
            if trail == .talk && !round.isSolved && !voice.reading && voice.enabled {
                Text("Try a sentence: “\(Lessons.sentenceExample(for: card.id))”")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
            }
            if voice.reading {
                Label("Listen to \(store.book.profile.dragonName)…", systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.fern)
            }
            if !voice.notice.isEmpty {
                Text(voice.notice)
                    .font(.system(.subheadline, design:.rounded, weight:.bold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.cream, in: RoundedRectangle(cornerRadius: 12))
            }
            if let language = trail.language, let word = card.goal {
                ActionButton(text: "Hear the word", icon: "speaker.wave.2.fill") {
                    voice.say(word, force: true, language: language)
                }
                .disabled(voice.reading || voice.micActive)
                if trail == .japanese, let reading = card.choices.first(where: { $0.title == word })?.aliases.first {
                    Text("Reading: \(reading)").font(.subheadline.bold()).foregroundStyle(Color.fern)
                }
            }
            HStack(spacing: 12) {
                RoundButton(icon: "speaker.wave.2.fill", label: "Hear \(store.book.profile.dragonName) again") {
                    voice.say(store.book.dragonSpeech(round.feedback), force: true)
                }
                .disabled(voice.reading)
                if round.isSolved {
                    ActionButton(text: round.isLast ? "See my flower" : "Next",
                                 icon: round.isLast ? "camera.macro" : "arrow.right") {
                        store.next(trail)
                    }
                    .disabled(voice.reading)
                } else {
                    ActionButton(text: micTitle, icon: micSymbol,
                                 color: voice.micActive ? Color(garden: 0xA03368) : .deepBlue) {
                        microphone()
                    }
                    .disabled(voice.reading)
                    .accessibilityHint(voice.enabled ? (trail == .talk ? "Say your answer in your own words" : "Say one of the choices") : "Grown-ups can turn on spoken answers")
                }
            }
        }
    }

    private var micTitle: String {
        if voice.preparing { return "Getting ready…" }
        if voice.listening { return "Listening… Tap to stop" }
        return voice.enabled ? (trail == .talk ? "Say a sentence" : "Say an answer") : "Turn on voice"
    }
    private var micSymbol: String {
        if voice.micActive { return "stop.circle.fill" }
        return voice.enabled ? "mic.fill" : "lock.fill"
    }

    private func microphone() {
        guard voice.enabled else { store.adult(); return }
        guard !voice.micActive else { voice.stop(); return }
        let original = card
        let currentTrail = trail
        let controller = store
        voice.listen(for: original.choices, language: trail.language ?? "en-US", practiceWord: trail.language == nil ? nil : original.goal) { [weak controller] label in
            controller?.choose(label, currentTrail, cardID: original.id)
        }
    }

    private func answer(_ pick: Answer, size: CGFloat, height: CGFloat, longPhrase: Bool = false) -> some View {
        let missed = round.missed.contains(pick.title)
        let won = round.isSolved && round.chosen.last?.title == pick.title
        let showClue = !round.isSolved && round.missed.count >= 2 && card.goal == pick.title
        let hasLabel = pick.symbol != "digit" && pick.symbol != "letter"
        let face = won ? Color(garden: 0xCFFFBE) : showClue ? .honey : .cream
        return Button {
            store.choose(pick.title, trail, cardID: card.id)
        } label: {
            Group {
                if longPhrase {
                    HStack(spacing: 10) {
                        AnswerArt(answer: pick, size: size)
                        Text(pick.title)
                            .font(.system(.body, design: .rounded, weight: .heavy))
                            .foregroundStyle(Color.ink)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3).minimumScaleFactor(0.8)
                        Spacer(minLength: 14)
                    }
                    .padding(.horizontal, 10)
                } else {
                    VStack(spacing: 5) {
                        AnswerArt(answer: pick, size: size)
                        if hasLabel {
                            Text(pick.title)
                                .font(.system(size: min(23,size*0.33),weight:.heavy,design:.rounded))
                                .foregroundStyle(Color.ink)
                                .lineLimit(2).minimumScaleFactor(0.58)
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .frame(height: pick.symbol == "paint" ? height + size * 0.4 : height)
            .bubble(face, rim: won ? .lagoon : trail.rim, corner: min(27,height*0.23))
            .overlay(alignment: .topTrailing) {
                if won || showClue {
                    Image(systemName: won ? "checkmark.circle.fill" : "sparkles")
                        .font(.title2.bold()).symbolRenderingMode(.palette)
                        .foregroundStyle(Color.fern,Color.white)
                        .padding(4)
                }
            }
            .opacity(missed || (round.isSolved && !won) ? 0.5 : 1)
        }
        .buttonStyle(PressDown())
        .accessibilityLabel(Text(pick.title))
        .disabled(round.isSolved || missed || voice.reading)
    }
}

private struct FocusArt: View {
    let trail: Trail
    let card: Card
    let size: CGFloat
    let reveal: Bool
    @EnvironmentObject private var voice: BloomVoice
    @State private var counted = 0

    var body: some View {
        Group {
            if card.count > 0 {
                counter
            } else if card.artwork == "balloon" {
                VStack(spacing: 4) {
                    Image("Color-" + (card.goal ?? "Blue")).resizable().scaledToFit()
                        .frame(height: size * 0.29)
                    Image("Balloon-" + (card.goal ?? "Blue")).resizable().scaledToFit()
                        .frame(height: size * 0.67)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(card.goal ?? "") balloon")
            } else {
                VStack(spacing: 2) {
                    Text(card.artwork).font(.system(size: size*0.63)).minimumScaleFactor(0.6)
                    if trail == .letters && reveal,
                       let choice = card.choices.first(where: { $0.title == card.goal }),
                       choice.aliases.count > 1 {
                        Text(choice.aliases[1].uppercased()).font(.system(size: size * 0.13, weight:.black,design:.rounded))
                            .foregroundStyle(Color.ink).minimumScaleFactor(0.5).lineLimit(1)
                    }
                }
            }
        }
        .frame(width: size, height: size)
    }

    private var counter: some View {
        let columns = card.count <= 4 ? 2 : (card.count <= 9 ? 3 : 4)
        let rows = (card.count + columns - 1) / columns
        let diameter = size * 0.9 / CGFloat(max(columns,rows))
        return Button {
            counted = counted >= card.count ? 1 : counted + 1
            voice.say(String(counted), force: true)
        } label: {
            VStack(spacing: 1) {
                ForEach(0..<rows, id: \.self) { y in
                    HStack(spacing: 1) {
                        ForEach(0..<columns, id: \.self) { x in
                            let number = columns*y+x+1
                            Text(number <= card.count ? card.artwork : "")
                                .font(.system(size: diameter*0.72))
                                .frame(width: diameter,height: diameter)
                                .background {
                                    if number <= counted { Circle().fill(Color.honey) }
                                }
                        }
                    }
                }
            }
            .frame(width: size,height: size)
            .bubble(Color.white.opacity(0.87),corner: 22,depth: 3)
        }
        .buttonStyle(PressDown())
        .disabled(voice.reading)
        .accessibilityLabel("Count the pictures together")
        .accessibilityHint("Tap once per picture to hear Bloom count.")
    }
}
