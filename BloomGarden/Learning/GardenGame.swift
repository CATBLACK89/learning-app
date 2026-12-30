import Foundation
import SwiftData
import CryptoKit

enum LearningLevel: String, Codable, CaseIterable, Identifiable {
    case beginner, medium, advanced
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var recommendation: String {
        switch self {
        case .beginner: return "Ages 5+ · first words"
        case .medium: return "Ages 9+ · everyday words"
        case .advanced: return "Ages 13+ · translation and listening"
        }
    }
}

enum Trail: String, Codable, CaseIterable, Identifiable {
    case animals, colors, numbers, letters, shapes, talk, spanish, french, german, japanese
    var id: String { rawValue }
    var title: String {
        switch self {
        case .animals: return "Animals"
        case .colors: return "Colors"
        case .numbers: return "Counting"
        case .letters: return "Letters"
        case .shapes: return "Shapes"
        case .talk: return "Let’s talk"
        case .spanish: return "Spanish"
        case .french: return "French"
        case .german: return "German"
        case .japanese: return "Japanese"
        }
    }
    var icon: String { language == nil ? "Activity-" + rawValue : "Activity-talk" }
    var language: String? {
        switch self {
        case .spanish: return "es-ES"
        case .french: return "fr-FR"
        case .german: return "de-DE"
        case .japanese: return "ja-JP"
        default: return nil
        }
    }
    var bloom: String {
        switch self {
        case .animals: return "🌻"
        case .colors: return "🌷"
        case .numbers: return "🌼"
        case .letters: return "🌸"
        case .shapes: return "🌺"
        case .talk: return "🪻"
        case .spanish: return "🌹"
        case .french: return "🪻"
        case .german: return "🌻"
        case .japanese: return "🌸"
        }
    }
    var flower: String {
        switch self {
        case .animals: return "sunflower"
        case .colors: return "tulip"
        case .numbers: return "daisy"
        case .letters: return "orchid"
        case .shapes: return "hibiscus"
        case .talk: return "hyacinth"
        case .spanish: return "rose"
        case .french: return "lavender"
        case .german: return "cornflower"
        case .japanese: return "cherry blossom"
        }
    }
}

struct Answer: Identifiable, Equatable, Codable {
    let title: String
    let symbol: String
    let aliases: [String]
    let reply: String
    var id: String { title }

    init(_ title: String, _ symbol: String, aliases: [String] = [], reply: String = "") {
        self.title = title
        self.symbol = symbol
        self.aliases = aliases
        self.reply = reply
    }
}

struct Card: Codable, Equatable, Identifiable {
    let id: String
    let prompt: String
    let hint: String
    let artwork: String
    let count: Int
    let choices: [Answer]
    // A conversation has several valid replies. The other games each have one.
    let goal: String?
    let fact: String
}

struct Round: Equatable, Codable {
    let cards: [Card]
    var step = 0
    var chosen: [Answer] = []
    var missed: Set<String> = []
    var isSolved: Bool { chosen.count > step }
    var isLast: Bool { step + 1 == cards.count }
    // Alternate translation and dictation, keeping the mode stable when a saved round resumes.
    var isListeningChallenge: Bool { step % 2 == 1 }
    var advancedPrompt: String {
        if isSolved { return feedback }
        if !missed.isEmpty { return "Not quite. Try the whole phrase again." }
        return isListeningChallenge ? "Listen carefully, then type what you hear." : question
    }
    var current: Card { cards[step] }
    var question: String {
        var text = current.prompt
        for (index, answer) in chosen.enumerated() {
            text = text.replacingOccurrences(of: "{\(index)}", with: answer.title.lowercased())
        }
        return text
    }
    var feedback: String {
        guard isSolved else {
            if missed.count > 1, let answer = current.goal {
                return "Let’s find \(answer) together."
            }
            return missed.isEmpty ? question : current.hint
        }
        let answer = chosen[step]
        return answer.reply.isEmpty ? current.fact : answer.reply
    }
    var valid: Bool {
        (1...5).contains(cards.count) && cards.indices.contains(step) &&
        (chosen.count == step || chosen.count == step + 1) &&
        cards.allSatisfy { item in
            item.choices.count == 3 && Set(item.choices.map(\.id)).count == 3 &&
            (item.goal == nil || item.choices.contains { $0.title == item.goal })
        }
    }
}

struct Record: Codable, Equatable {
    var completed = 0
    var answers = 0
    var withHelp = 0
}

// A small Bayesian mastery model adapts locally from independent and helped answers.
struct MasteryEvidence: Codable, Equatable {
    var independent = 0
    var assisted = 0
    var estimate: Double { (Double(independent) + 1) / (Double(independent + assisted) + 2) }
}

enum DragonCostume: String, Codable, CaseIterable, Identifiable {
    case classic, flower, explorer, royal
    var id: String { rawValue }
    var title: String {
        switch self {
        case .classic: "Classic"
        case .flower: "Flower crown"
        case .explorer: "Explorer hat"
        case .royal: "Royal crown"
        }
    }
    var artwork: String? {
        switch self {
        case .classic: nil
        case .flower: "Costume-Flower"
        case .explorer: "Costume-Explorer"
        case .royal: "Costume-Royal"
        }
    }
    var cost: Int {
        switch self {
        case .classic, .flower: 0
        case .explorer: 30
        case .royal: 50
        }
    }
}

enum GardenDecoration: String, Codable, CaseIterable, Identifiable {
    case star, lantern
    var id: String { rawValue }
    var title: String { self == .star ? "Garden star" : "Glow lantern" }
    var artwork: String { self == .star ? "RewardStar" : "Decoration-Lantern" }
    var cost: Int { self == .star ? 20 : 40 }
}

struct GardenProfile: Codable, Equatable {
    var username = "Friend"
    var dragonName = "Bloom"

    static func name(_ value: String, fallback: String) -> String {
        let safe = value.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
        let trimmed = String(String.UnicodeScalarView(safe)).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : String(trimmed.prefix(24))
    }
}

struct GardenGame: Equatable, Codable {
    private var selectedCostume: DragonCostume?
    private var purchasedCostumes: Set<DragonCostume>?
    private var purchasedDecorations: Set<GardenDecoration>?
    var decorations: [GardenDecoration] { GardenDecoration.allCases.filter { purchasedDecorations?.contains($0) == true } }
    var coins: Int {
        let earned = max(0, min(totalFlowers, Int.max / 10)) * 10
        let spent = (purchasedCostumes ?? []).reduce(0) { $0 + $1.cost }
            + decorations.reduce(0) { $0 + $1.cost }
        return max(0, earned - spent)
    }
    func owns(_ costume: DragonCostume) -> Bool {
        costume.cost == 0 || purchasedCostumes?.contains(costume) == true
    }
    var costume: DragonCostume {
        guard let selectedCostume, owns(selectedCostume) else { return .classic }
        return selectedCostume
    }
    @discardableResult
    mutating func equip(_ costume: DragonCostume) -> Bool {
        guard owns(costume) else { return false }
        selectedCostume = costume
        return true
    }
    @discardableResult
    mutating func purchase(_ costume: DragonCostume) -> Bool {
        guard !owns(costume), costume.cost > 0, coins >= costume.cost else { return false }
        var items = purchasedCostumes ?? []
        items.insert(costume)
        purchasedCostumes = items
        return true
    }

    @discardableResult
    mutating func purchase(_ decoration: GardenDecoration) -> Bool {
        guard !decorations.contains(decoration), coins >= decoration.cost else { return false }
        var purchased = purchasedDecorations ?? []
        purchased.insert(decoration)
        purchasedDecorations = purchased
        return true
    }

    private var localProfile: GardenProfile?
    var profile: GardenProfile { localProfile ?? GardenProfile() }
    mutating func setProfile(username: String, dragonName: String) {
        localProfile = GardenProfile(username: GardenProfile.name(username, fallback: "Friend"),
                                     dragonName: GardenProfile.name(dragonName, fallback: "Bloom"))
    }
    func dragonSpeech(_ text: String) -> String {
        text.replacingOccurrences(of: "Bloom", with: profile.dragonName)
    }

    private(set) var records = [String: Record]()
    private(set) var active = [String: Round]()
    private(set) var seen = [String: Int]()
    private(set) var practice = Set<String>()
    private(set) var mastery: [String: MasteryEvidence]?
    private var preferredLevel: LearningLevel?
    private var goalDay: Date?
    private var goalFlowers: Int?
    var flowersToday: Int {
        guard let date = goalDay, Calendar.current.isDateInToday(date) else { return 0 }
        return goalFlowers ?? 0
    }
    var languageLevel: LearningLevel { preferredLevel ?? .beginner }
    mutating func setLanguageLevel(_ level: LearningLevel) { preferredLevel = level }
    private var topicSelections: [String: Int]?
    private var completedTopics: Set<String>?
    private func baseKey(_ trail: Trail) -> String {
        guard trail.language != nil, languageLevel != .beginner else { return trail.rawValue }
        return trail.rawValue + "-" + languageLevel.rawValue
    }
    func selectedTopic(_ trail: Trail) -> Int? { topicSelections?[baseKey(trail)] }
    private func key(_ trail: Trail, topic: Int?) -> String {
        let base = baseKey(trail)
        return topic.map { base + "-lesson-" + String($0) } ?? base
    }
    private func activeKey(_ trail: Trail) -> String { key(trail, topic: selectedTopic(trail)) }
    func topicRound(_ trail: Trail, topic: Int?) -> Round? { active[key(trail, topic: topic)] }
    func topicFinished(_ trail: Trail, topic: Int) -> Bool { completedTopics?.contains(key(trail, topic: topic)) == true }
    private(set) var garden = [Trail]()
    var totalFlowers: Int { records.values.reduce(0) { $0 + $1.completed } }
    func report(_ trail: Trail) -> Record { records[trail.rawValue] ?? Record() }
    func round(_ trail: Trail) -> Round? { active[activeKey(trail)] }
    func estimatedMastery(_ cardID: String) -> Double { mastery?[cardID]?.estimate ?? 0.5 }

    mutating func begin(_ trail: Trail, topic: Int? = nil) {
        if let topic {
            var selections = topicSelections ?? [:]
            selections[baseKey(trail)] = topic
            topicSelections = selections
        } else {
            let previousKey = baseKey(trail)
            topicSelections?.removeValue(forKey: previousKey)
        }
        if let saved = round(trail), saved.valid { return }
        let cards: [Card]
        if let topic, let plan = Lessons.topics(trail, level: languageLevel).first(where: { $0.id == topic }) {
            // Dialogue stories must retain turn order so prior answers still make sense.
            let fresh = trail == .talk ? plan.cards : plan.cards.shuffled()
            cards = fresh.map { card in
                Card(id: card.id, prompt: card.prompt, hint: card.hint, artwork: card.artwork,
                     count: card.count, choices: card.choices.shuffled(), goal: card.goal, fact: card.fact)
            }
        } else if trail == .talk {
            cards = Lessons.stories[report(trail).completed % Lessons.stories.count]
        } else {
            let pool = Lessons.deck(trail, level: languageLevel).shuffled()
            let reviews = Array(pool.filter { practice.contains($0.id) }.sorted {
                estimatedMastery($0.id) < estimatedMastery($1.id)
            }.prefix(2))
            let reviewKeys = Set(reviews.map(\.id))
            let fresh = pool.filter { !reviewKeys.contains($0.id) }.sorted {
                let first = seen[$0.id] ?? 0
                let second = seen[$1.id] ?? 0
                if first != second { return first < second }
                return estimatedMastery($0.id) < estimatedMastery($1.id)
            }
            cards = (reviews + Array(fresh.prefix(5 - reviews.count))).shuffled()
        }
        active[activeKey(trail)] = Round(cards: cards)
    }

    enum Verdict: Equatable { case ignored, tryAgain, correct, earnedFlower }

    @discardableResult
    mutating func choose(_ title: String, in trail: Trail) -> Verdict {
        guard var round = round(trail), !round.isSolved,
              let pick = round.current.choices.first(where: { $0.title == title }),
              !round.missed.contains(title) else { return .ignored }
        let card = round.current
        if let expected = card.goal, pick.title != expected {
            round.missed.insert(pick.title)
            active[activeKey(trail)] = round
            return .tryAgain
        }
        var summary = report(trail)
        summary.answers += 1
        seen[card.id, default: 0] += 1
        if trail != .talk {
            var evidence = mastery ?? [:]
            if round.missed.isEmpty { evidence[card.id, default: MasteryEvidence()].independent += 1 }
            else { evidence[card.id, default: MasteryEvidence()].assisted += 1 }
            mastery = evidence
        }
        if !round.missed.isEmpty {
            practice.insert(card.id)
            summary.withHelp += 1
        } else {
            practice.remove(card.id)
        }
        round.chosen.append(pick)
        if round.isLast {
            summary.completed += 1
            if selectedTopic(trail) != nil {
                var finished = completedTopics ?? []
                finished.insert(activeKey(trail))
                completedTopics = finished
            }
            goalFlowers = flowersToday + 1
            goalDay = Date()
            garden = Array((garden + [trail]).suffix(24))
        }
        records[trail.rawValue] = summary
        active[activeKey(trail)] = round
        return round.isLast ? .earnedFlower : .correct
    }

    // Typed challenges require the complete answer; never store a learner's raw text.
    @discardableResult
    mutating func chooseTyped(_ input: String, in trail: Trail) -> Verdict {
        guard trail.language != nil, languageLevel == .advanced,
              var round = round(trail), !round.isSolved,
              let goal = round.current.goal,
              let answer = round.current.choices.first(where: { $0.title == goal }) else { return .ignored }
        let normalized = AnswerMatcher.typedForm(input)
        guard !normalized.isEmpty else { return .ignored }
        if ([answer.title] + answer.aliases).map(AnswerMatcher.typedForm).contains(normalized) {
            return choose(goal, in: trail)
        }
        round.missed.insert("typed-challenge-retry")
        active[activeKey(trail)] = round
        return .tryAgain
    }

    // Only a solved card can advance. A reward is granted once, even after relaunch.
    @discardableResult
    mutating func advance(_ trail: Trail) -> Bool {
        guard var round = round(trail), round.isSolved else { return false }
        if round.isLast {
            active.removeValue(forKey: activeKey(trail))
            return true
        }
        round.missed.removeAll()
        round.step += 1
        active[activeKey(trail)] = round
        return false
    }

    static func restore(_ bytes: Data?) -> GardenGame {
        guard let bytes, var book = try? JSONDecoder().decode(GardenGame.self, from: bytes) else {
            return GardenGame()
        }
        book.active = book.active.filter { $0.value.valid }
        return book
    }
}

// A single local SwiftData record preserves the complete, resumable garden.
@Model
final class GardenProgress {
    var snapshot: Data

    init(snapshot: Data) {
        self.snapshot = snapshot
    }
}

@MainActor
final class GardenProgressStore {
    let container: ModelContainer
    private let record: GardenProgress
    private let key: SymmetricKey
    private(set) var game: GardenGame

    init(configuration: ModelConfiguration = ModelConfiguration("BloomGardenProgress", cloudKitDatabase: .none),
         defaults: UserDefaults = .standard) throws {
        container = try ModelContainer(for: GardenProgress.self, configurations: configuration)
        let context = container.mainContext
        let existing = try context.fetch(FetchDescriptor<GardenProgress>()).first
        let existingKey = try GardenSaveKey.load()
        if let existing, let existingKey {
            // Reject modified or unsigned data once a signing key exists.
            record = existing
            key = existingKey
            game = try GardenSaveSeal.open(existing.snapshot, key: existingKey)
        } else {
            let initial: GardenGame
            if let existing {
                initial = try GardenSaveSeal.checkedLegacy(existing.snapshot)
            } else if existingKey == nil, let old = defaults.data(forKey: "garden.progress.v1") {
                initial = try GardenSaveSeal.checkedLegacy(old)
            } else {
                initial = GardenGame()
            }
            let signingKey = try existingKey ?? GardenSaveKey.create()
            do {
                let sealed = try GardenSaveSeal.seal(initial, key: signingKey)
                if let existing {
                    record = existing
                    record.snapshot = sealed
                } else {
                    record = GardenProgress(snapshot: sealed)
                    context.insert(record)
                }
                try context.save()
            } catch {
                context.rollback()
                if existingKey == nil { GardenSaveKey.removeNewKey() }
                throw error
            }
            key = signingKey
            game = initial
        }
        defaults.removeObject(forKey: "garden.progress.v1")
    }

    func save(_ proposed: GardenGame) throws {
        guard proposed != game else { return }
        record.snapshot = try GardenSaveSeal.seal(proposed, key: key)
        do {
            try container.mainContext.save()
            game = proposed
        } catch {
            container.mainContext.rollback()
            throw error
        }
    }
}

// Apple's on-device acoustic/language model transcribes the voice. This second, strictly
// limited stage accepts only a clear label in the current three choices. Never store speech.
enum AnswerMatcher {
    // Ignore punctuation, case and differences in whitespace, but keep accent marks.
    static func typedForm(_ text: String) -> String {
        text.precomposedStringWithCanonicalMapping
            .folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: " ")
    }

    private static func clean(_ text: String) -> String {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }

    static func match(_ raw: String, in choices: [Answer]) -> String? {
        let words = clean(raw)
        guard !words.isEmpty else { return nil }
        let padded = " " + words + " "
        let direct = choices.filter { option in
            ([option.title] + option.aliases).map(clean).contains(words)
        }
        if direct.count == 1 { return direct[0].title }
        if [" not ", " never ", " don t ", " no ", " isn t "].contains(where: { padded.contains($0) }) {
            return nil
        }
        let found = choices.filter { option in
            ([option.title] + option.aliases).map(clean).contains { word in
                if word.count == 1 && word.first?.isLetter == true {
                    return words == "letter \(word)" || words == "the letter \(word)"
                }
                if ["to", "for", "won", "too", "eye", "you", "are", "why", "see", "be"].contains(word) {
                    return false
                }
                return padded.contains(" " + word + " ")
            }
        }
        return found.count == 1 ? found[0].title : nil
    }
}
