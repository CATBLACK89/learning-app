import SwiftUI

// A distinct lesson menu for every activity and every vocabulary level.
struct TopicMenu: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    let trail: Trail
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                RoundButton(icon: "house.fill", label: "Home", action: store.home)
                Spacer()
                SoundButton()
            }
            Image(trail.icon).resizable().scaledToFit().frame(width: 85, height: 85)
                .accessibilityHidden(true)
            Text(trail.title + " lessons").font(.largeTitle.weight(.black))
                .multilineTextAlignment(.center)
            if trail.language != nil {
                Text(store.book.languageLevel.title).font(.headline).foregroundStyle(Color.fern)
                if store.book.languageLevel == .advanced {
                    Text("Translate and listen · type the complete phrase")
                        .font(.subheadline.bold()).multilineTextAlignment(.center).foregroundStyle(Color.ink)
                }
            }
            ScrollView {
                VStack(spacing: 12) {
                    Button { store.start(trail) } label: {
                        lessonRow(title: "Random practice", subtitle: "A different mix each round", count: 5,
                                  solved: store.book.topicRound(trail, topic: nil)?.chosen.count ?? 0, finished: false)
                    }
                    ForEach(Lessons.topics(trail, level: store.book.languageLevel)) { topic in
                        Button { store.start(trail, topic: topic.id) } label: {
                            lessonRow(title: topic.name, subtitle: trail.language != nil && store.book.languageLevel == .advanced ? "Translation and listening practice" : topic.summary, count: topic.cards.count,
                                      solved: store.book.topicRound(trail, topic: topic.id)?.chosen.count ?? 0,
                                      finished: store.book.topicFinished(trail, topic: topic.id))
                        }
                    }
                }.padding(4)
            }.scrollBounceBehavior(.basedOnSize)
            .disabled(voice.reading)
        }
        .buttonStyle(PressDown())
        .padding(20).frame(maxWidth: 700).frame(maxWidth: .infinity)
    }

    private func lessonRow(title: String, subtitle: String, count: Int, solved: Int, finished: Bool) -> some View {
        HStack(spacing: 15) {
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(.title3.weight(.heavy)).foregroundStyle(Color.ink)
                if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(Color.ink).lineLimit(2) }
                HStack(spacing: 6) {
                    ForEach(0..<count, id: \.self) { i in
                        Circle().fill(finished || i < solved ? Color.lagoon : trail.paper)
                            .overlay(Circle().strokeBorder(Color.ink.opacity(0.8), lineWidth: 1.25))
                            .frame(width: 13, height: 13)
                    }
                }
            }
            Spacer()
            Image(systemName: finished ? "checkmark.circle.fill" : "chevron.right")
                .font(.title2.bold()).foregroundStyle(Color.fern)
        }
        .padding(15).frame(maxWidth: .infinity).bubble(trail.paper, rim: trail.rim, corner: 20)
        .accessibilityElement(children: .combine)
    }
}
