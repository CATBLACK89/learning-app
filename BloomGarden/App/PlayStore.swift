import SwiftUI
import SwiftData
import AVFoundation
import Combine

enum Page: Equatable {
    case home, lessons(Trail), game(Trail), reward(Trail, Int), garden, profile, shop
}

@MainActor
final class PlayStore: ObservableObject {
    private let progress: GardenProgressStore?
    var modelContainer: ModelContainer? { progress?.container }
    @Published private(set) var page: Page = .home
    @Published var showAdult = false
    @Published var saveError = false
    @Published private(set) var book: GardenGame {
        didSet {
            do {
                try progress?.save(book)
                if progress == nil { saveError = true }
            } catch {
                saveError = true
            }
        }
    }
    let voice = BloomVoice()

    init() {
        do {
            let storage = try GardenProgressStore()
            progress = storage
            book = storage.game
        } catch {
            progress = nil
            book = GardenGame.restore(UserDefaults.standard.data(forKey: "garden.progress.v1"))
            saveError = true
        }
    }
    func setLanguageLevel(_ level: LearningLevel) {
        guard !voice.reading else { return }
        book.setLanguageLevel(level)
    }
    func openLessons(_ trail: Trail) {
        guard !voice.reading else { return }
        voice.stop()
        page = .lessons(trail)
    }
    func start(_ trail: Trail, topic: Int? = nil) {
        guard !voice.reading else { return }
        book.begin(trail, topic: topic)
        page = .game(trail)
        if let round = book.round(trail) { voice.say(book.dragonSpeech(lessonPrompt(round, trail: trail))) }
    }
    func choose(_ word: String, _ trail: Trail, cardID: String) {
        guard !voice.reading, page == .game(trail), book.round(trail)?.current.id == cardID, !showAdult else { return }
        let result = book.choose(word, in: trail)
        guard let round = book.round(trail) else { return }
        if let language = trail.language, let target = round.current.goal, result != .ignored {
            // Model the target word in its own language, even after a wrong answer.
            voice.say(target, language: language)
        } else if result == .ignored {
            voice.say(book.dragonSpeech(round.feedback))
        } else if result == .earnedFlower {
            voice.say(round.feedback + " Your flower is ready!")
        } else {
            voice.say(book.dragonSpeech(round.feedback))
        }
    }
    private func lessonPrompt(_ round: Round, trail: Trail) -> String {
        trail.language != nil && book.languageLevel == .advanced ? round.advancedPrompt : round.feedback
    }

    func chooseTyped(_ input: String, _ trail: Trail, cardID: String) {
        guard !voice.reading, !voice.micActive, page == .game(trail),
              book.round(trail)?.current.id == cardID, !showAdult else { return }
        let result = book.chooseTyped(input, in: trail)
        guard result != .ignored, let round = book.round(trail) else { return }
        if round.isSolved, let language = trail.language, let goal = round.current.goal {
            voice.say(goal, language: language)
        } else {
            voice.say(round.advancedPrompt)
        }
    }

    func next(_ trail: Trail) {
        guard !voice.reading, page == .game(trail), let round = book.round(trail) else { return }
        if book.advance(trail) {
            page = .reward(trail, round.cards.count)
            voice.say("Look! You grew a \(trail.flower) for our garden!")
        } else if let round = book.round(trail) {
            voice.say(book.dragonSpeech(lessonPrompt(round, trail: trail)))
        }
    }
    func openProfile() {
        guard !voice.reading else { return }
        voice.stop()
        page = .profile
    }

    func saveProfile(username: String, dragonName: String) {
        book.setProfile(username: username, dragonName: dragonName)
    }

    func equipCostume(_ costume: DragonCostume) {
        book.equip(costume)
    }

    func openShop() {
        guard !voice.reading else { return }
        voice.stop()
        page = .shop
    }
    var canPurchase: Bool { progress != nil }
    func buy(_ costume: DragonCostume) -> Bool {
        var proposed = book
        guard proposed.purchase(costume) else { return false }
        return commitPurchase(proposed)
    }
    func buy(_ decoration: GardenDecoration) -> Bool {
        var proposed = book
        guard proposed.purchase(decoration) else { return false }
        return commitPurchase(proposed)
    }
    private func commitPurchase(_ proposed: GardenGame) -> Bool {
        guard let progress else { return false }
        do {
            try progress.save(proposed)
            book = proposed
            return true
        } catch {
            saveError = true
            return false
        }
    }

    func home() {
        voice.stop()
        page = .home
    }
    func garden() {
        guard !voice.reading else { return }
        page = .garden
        voice.say(book.totalFlowers == 0 ? "Finish a game to grow your first flower." : "Tap a flower to hear its name!")
    }
    func adult() {
        voice.stop()
        showAdult = true
    }
    func reset() {
        home()
        book = GardenGame()
    }
}

extension Page {
    var viewID: String {
        switch self {
        case .home: return "home"
        case .garden: return "garden"
        case .profile: return "profile"
        case .shop: return "shop"
        case .lessons(let trail): return "lessons-" + trail.rawValue
        case .game(let trail): return trail.rawValue
        case .reward(let trail, _): return "reward-" + trail.rawValue
        }
    }
}
