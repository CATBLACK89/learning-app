import Foundation

typealias VocabularyRow = (String, String, String, String, String, String, String)

enum Lessons {
    private struct Item {
        let answer: Answer
        let question: String
        let hint: String
        let art: String
        let fact: String
        let count: Int
        init(_ answer: Answer, _ question: String, _ hint: String, _ fact: String,
             art: String = "", count: Int = 0) {
            self.answer = answer
            self.question = question
            self.hint = hint
            self.art = art
            self.fact = fact
            self.count = count
        }
    }

    static func deck(_ trail: Trail, level: LearningLevel = .beginner) -> [Card] {
        guard trail != .talk else { return stories.flatMap { $0 } }
        let items = entries(trail, level: level)
        return items.map { item in
            let others = items.map(\.answer).filter { $0.id != item.answer.id }.shuffled()
            let options = ([item.answer] + Array(others.prefix(2))).shuffled()
            let prefix = trail.language != nil && level != .beginner ? "\(trail.rawValue)-\(level.rawValue)" : trail.rawValue
            return Card(id: "\(prefix)-\(item.answer.title)", prompt: item.question,
                        hint: item.hint, artwork: item.art, count: item.count, choices: options,
                        goal: item.answer.title, fact: item.fact)
        }
    }

    struct Topic: Identifiable {
        let id: Int
        let name: String
        let cards: [Card]
        var summary: String { cards.compactMap(\.goal).joined(separator: " · ") }
    }

    // Keep each topic distinct; shuffle the questions and choices when starting a round.
    static func topics(_ trail: Trail, level: LearningLevel) -> [Topic] {
        if trail == .talk {
            let titles = ["A garden picnic", "Meet a baby dragon", "A little adventure"]
            return stories.enumerated().map { Topic(id: $0.offset, name: titles[$0.offset], cards: $0.element) }
        }
        let pool = deck(trail, level: level)
        if trail == .animals {
            let groups: [(String, [String])] = [
                ("Pets and farm", ["Cat", "Dog", "Cow", "Pig", "Horse"]),
                ("Wildlife", ["Lion", "Wolf", "Monkey", "Owl"]),
                ("Pond and garden", ["Duck", "Frog", "Bee"])
            ]
            return groups.enumerated().map { index, group in
                Topic(id: index, name: group.0, cards: pool.filter { group.1.contains($0.goal ?? "") })
            }
        }
        let names: [String]
        switch trail {
        case .colors: names = ["Bright colors", "Everyday colors", "Soft colors", "Golden glow"]
        case .numbers: names = ["Count to five", "Count to ten"]
        case .letters: names = ["A–E", "F–J", "K–O", "P–T", "U–Y", "Z"]
        case .shapes: names = ["Everyday shapes", "More shapes"]
        default: names = []
        }
        return stride(from: 0, to: pool.count, by: 5).enumerated().map { index, offset in
            let cards = Array(pool[offset..<min(pool.count, offset + 5)])
            return Topic(id: index, name: names.indices.contains(index) ? names[index] : "Lesson \(index + 1)", cards: cards)
        }
    }

    private static func entries(_ trail: Trail, level: LearningLevel) -> [Item] {
        switch trail {
        case .animals:
            return [
                Item(Answer("Cat", "🐱", aliases: ["kitty", "kitten", "cats"]), "Who says meow?", "Find the little pet with whiskers.", "A cat says meow!"),
                Item(Answer("Dog", "🐶", aliases: ["puppy", "doggy", "doggie", "dogs"]), "Who says woof?", "It barks and wags its tail.", "Woof! You found the dog."),
                Item(Answer("Cow", "🐮", aliases: ["cows"]), "Who says moo?", "Look for the big pink nose and little horns.", "A cow says moo!"),
                Item(Answer("Duck", "🦆", aliases: ["ducks", "duckling"]), "Who says quack?", "This bird paddles on the pond.", "Quack, quack! A duck!"),
                Item(Answer("Owl", "🦉", aliases: ["owls"]), "Who says hoo, hoo?", "This bird has big round eyes.", "An owl hoots!"),
                Item(Answer("Frog", "🐸", aliases: ["frogs", "froggy"]), "Who says ribbit?", "Look for a green friend that hops.", "The frog says ribbit!"),
                Item(Answer("Bee", "🐝", aliases: ["bumblebee", "bees", "be"]), "Who buzzes near flowers?", "Find the tiny striped insect.", "Buzz! A bee visits flowers."),
                Item(Answer("Lion", "🦁", aliases: ["lions"]), "Who roars and has a mane?", "Look for a big cat with fluffy hair.", "Roar! You found the lion."),
                Item(Answer("Pig", "🐷", aliases: ["piggy", "piglet", "pigs"]), "Who says oink?", "Find the pink animal with a round snout.", "Oink! That is a pig."),
                Item(Answer("Wolf", "🐺", aliases: ["wolves"]), "Who howls with the pack?", "Find the gray face with pointed ears.", "A wolf howls with its pack!"),
                Item(Answer("Horse", "🐴", aliases: ["pony", "horses"]), "Who says neigh?", "It has a long face and runs on hooves.", "Neigh! That is a horse."),
                Item(Answer("Monkey", "🐵", aliases: ["monkeys"]), "Who swings from tree to tree?", "Look for a funny face with round ears.", "A monkey can swing from branches!")
            ]
        case .colors:
            let colors: [(String, String, [String])] = [
                ("Red", "a ripe strawberry", ["read"]), ("Orange", "a carrot", []),
                ("Yellow", "a lemon", []), ("Green", "fresh grass", []),
                ("Blue", "a clear sky", ["blew"]), ("Purple", "a bunch of purple grapes", ["violet"]),
                ("Pink", "a flamingo", []), ("Brown", "chocolate", []),
                ("Black", "the night sky", []), ("White", "fresh snow", []),
                ("Teal", "a tropical sea", []), ("Mint", "a pale green leaf", []),
                ("Lavender", "a lavender flower", []), ("Peach", "a ripe peach", []),
                ("Gray", "a raincloud", ["grey"]), ("Gold", "a sunny golden coin", ["golden"])
            ]
            return colors.map { name, clue, alternatives in
                Item(Answer(name, "paint", aliases: alternatives), "What color is this balloon?",
                     "It looks like \(clue).", "Yes! \(name), like \(clue).", art: "balloon")
            }
        case .numbers:
            let numerals = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
            let extra = [["won"], ["to", "too"], [], ["for"], [], [], [], ["ate"], [], []]
            return numerals.enumerated().map { offset, name in
                let quantity = offset + 1
                let picture = ["🍓", "🍎", "🌟", "🐞", "🫐", "🍊"][offset % 6]
                let answer = Answer(String(quantity), "digit", aliases: [name] + extra[offset])
                return Item(answer, "How many can you see?", "Count each picture once, from left to right.",
                            "That’s right! I count \(name).", art: picture, count: quantity)
            }
        case .letters:
            let alphabet: [(String, String, String, String)] = [
                ("A","apple","🍎","ay"),("B","ball","⚽️","bee"),("C","cake","🍰","see"),
                ("D","dog","🐶","dee"),("E","elephant","🐘","ee"),("F","fish","🐟","eff"),
                ("G","goat","🐐","gee"),("H","house","🏠","aitch"),("I","ice cream","🍦","eye"),
                ("J","jellyfish","🪼","jay"),("K","kite","🪁","kay"),("L","lemon","🍋","ell"),
                ("M","moon","🌙","em"),("N","nest","🪺","en"),("O","orange","🍊","oh"),
                ("P","panda","🐼","pea"),("Q","queen","👸","cue"),("R","rainbow","🌈","are"),
                ("S","sun","☀️","ess"),("T","turtle","🐢","tea"),("U","umbrella","☂️","you"),
                ("V","violin","🎻","vee"),("W","watermelon","🍉","double you"),("X","X-ray","🩻","ex"),
                ("Y","yo-yo","🪀","why"),("Z","zebra","🦓","zee")
            ]
            return alphabet.map { letter, word, picture, sound in
                Item(Answer(letter, "letter", aliases: [sound, word, "letter \(letter)", "the letter \(letter)", "\(letter) for \(word)"]),
                     "What letter starts the word \(word)?", "Look at the first letter of \(word.uppercased()).",
                     "\(letter) is for \(word)!", art: picture)
            }
        case .shapes:
            let shapes: [(String, String, String)] = [
                ("Circle","Find the circle.","It is round like a wheel."),
                ("Square","Find the square.","It has four equal sides and four square corners."),
                ("Triangle","Which shape has three sides?","Count the three corners."),
                ("Heart","Find the heart.","It has two bumps and a point at the bottom."),
                ("Star","Find the star.","Look for five pointy tips."),
                ("Oval","Find the oval.","It looks like a stretched circle."),
                ("Hexagon","Which shape has six sides?","Look for six corners, like a honeycomb cell."),
                ("Crescent","Find the crescent.","It looks like a curved moon.")
            ]
            return shapes.map { name, question, hint in
                Item(Answer(name, "shape", aliases: name == "Crescent" ? ["moon", "crescent moon"] : []),
                     question, hint, "You found the \(name.lowercased())!")
            }
        case .talk: return []
        case .spanish, .french, .german, .japanese: return languageEntries(trail, level: level)
        }
    }

    // Shared picture vocabulary; Japanese also includes a reading guide in romaji.
    private static func languageEntries(_ trail: Trail, level: LearningLevel) -> [Item] {
        let rows: [VocabularyRow]
        switch level {
        case .beginner: rows = BeginnerWords.rows
        case .medium: rows = MediumWords.rows
        case .advanced: rows = AdvancedWords.rows
        }
        return rows.map { english, picture, spanish, french, german, japanese, reading in
            let word: String
            switch trail {
            case .spanish: word = spanish
            case .french: word = french
            case .german: word = german
            default: word = japanese
            }
            let aliases = trail == .japanese ? [reading] + (JapaneseWriting.alternatives[japanese] ?? []) : []
            return Item(Answer(word, picture, aliases: aliases),
                        "How do you say ‘\(english)’ in \(trail.title)?",
                        "Try again! Listen to the word and repeat it.",
                        "Wonderful! \(word) means \(english).", art: picture)
        }
    }

    private static func scene(_ id: String, _ line: String, _ art: String, _ options: [Answer]) -> Card {
        Card(id: "talk-" + id, prompt: line, hint: sentenceExample(for: "talk-" + id), artwork: art, count: 0,
             choices: options, goal: nil, fact: "")
    }

    static func sentenceExample(for id: String) -> String {
        switch id {
        case "talk-hello": return "I feel happy."
        case "talk-pal": return "Let's invite the bunny."
        case "talk-food": return "I would like some apples."
        case "talk-place": return "Let's go to the beach."
        case "talk-game": return "I want to dance."
        case "talk-pet": return "Let's call our dragon Sunny."
        case "talk-wish": return "Our dragon can learn to fly."
        case "talk-encourage": return "You can do it!"
        case "talk-award": return "Let's give a crown."
        case "talk-thanks": return "See you later!"
        case "talk-journey": return "Let's take the boat."
        case "talk-color": return "Our ride is purple."
        case "talk-look": return "I can see a bird."
        case "talk-weather": return "It is raining."
        case "talk-home": return "I want to paint a picture."
        default: return "I think..."
        }
    }

    static let stories: [[Card]] = [
        [
            scene("hello", "Hi, I’m Bloom! How do you feel?", "👋", [
                Answer("Happy","😊",aliases:["glad", "excited", "great", "good"],reply:"I’m happy to see you!"), Answer("Sleepy","😴",aliases:["tired", "need a nap"],reply:"We can take it slowly."),
                Answer("Sad","😢",aliases:["upset", "unhappy", "feeling down"],reply:"It’s okay to feel sad. I’m here with you.")]),
            scene("pal", "Let’s have a picnic! Who should come?", "🧺", [
                Answer("Bunny","🐰",aliases:["rabbit"],reply:"Hop over here, bunny!"), Answer("Fox","🦊",reply:"Come on, little fox!"),
                Answer("Panda","🐼",reply:"Welcome, panda!")]),
            scene("food", "What snack should we share with our {1}?", "🧺", [
                Answer("Apples","🍎",aliases:["apple"],reply:"Crunchy apples, yum!"), Answer("Berries","🍓",aliases:["strawberries","berry"],reply:"Let’s wash our berries."),
                Answer("Bread","🍞",reply:"Let’s share a slice of bread.")]),
            scene("place", "Where should we eat our {2}?", "🗺️", [
                Answer("Beach","🏖️",reply:"I can hear the waves!"), Answer("Park","🛝",reply:"Let’s sit by the swings."),
                Answer("Forest","🌳",aliases:["woods"],reply:"It’s cool under the trees.")]),
            scene("game", "We’re at the {3}! What should we do?", "🌤️", [
                Answer("Dance","💃",aliases:["dancing"],reply:"Wiggle those dragon toes!"), Answer("Read","📚",aliases:["reading", "story", "book"],reply:"I love a cozy story."),
                Answer("Play ball","⚽️",aliases:["ball","soccer"],reply:"Catch! What a wonderful picnic.")])
        ],
        [
            scene("pet", "A baby dragon just hatched! Name our friend.", "🐣", [
                Answer("Sunny","☀️",reply:"Hello, Sunny!"), Answer("Pebble","🪨",reply:"Hi there, Pebble!"),
                Answer("Clover","🍀",reply:"Welcome, Clover!")]),
            scene("wish", "What could {0} learn to do?", "🐲", [
                Answer("Fly","🪽",aliases:["flying"],reply:"Spread those wings!"), Answer("Swim","🏊",aliases:["swimming"],reply:"Splash, splash!"),
                Answer("Jump","🦘",aliases:["jumping", "hop"],reply:"Boing! A big jump!")]),
            scene("encourage", "Our friend wants to {1}. What could we say?", "🐲", [
                Answer("Try it","👍",aliases:["give it a try", "keep trying"],reply:"One little try at a time."), Answer("I can help","🤝",aliases:["help", "let me help"],reply:"Let’s practice together."),
                Answer("You can","💪",aliases:["you can do it", "believe in you"],reply:"You can do it, little one!")]),
            scene("award", "{0} did it! Pick a present.", "🎁", [
                Answer("Crown","👑",reply:"A shiny crown!"), Answer("Flower","🌼",reply:"A flower from our garden!"),
                Answer("Teddy","🧸",aliases:["bear","teddy bear"],reply:"A soft and cuddly teddy!")]),
            scene("thanks", "{0} loves the {3}. Say goodbye!", "👋", [
                Answer("Bye","👋",aliases:["goodbye","bye bye"],reply:"Bye for now!"), Answer("See you","😊",reply:"See you very soon!"),
                Answer("Big hug","🤗",aliases:["hug"],reply:"A warm dragon hug!")])
        ],
        [
            scene("journey","Ready for a trip? Pick a ride.", "🧳", [
                Answer("Boat","⛵️",reply:"The wind fills our sails."), Answer("Train","🚂",reply:"Choo choo! All aboard!"),
                Answer("Bus","🚌",reply:"Beep beep! Let’s go!")]),
            scene("color","What color is our {0}?", "🎨", [
                Answer("Purple","🟣",reply:"A lovely purple!"), Answer("Blue","🔵",aliases:["blew"],reply:"Blue like the sky!"),
                Answer("Red","🔴",aliases:["read"],reply:"Bright red!")]),
            scene("look","Look out of our {1} {0}. What do you see?", "👀", [
                Answer("Bird","🐦",reply:"It has tiny wings!"), Answer("Cloud","☁️",reply:"It’s so fluffy!"),
                Answer("Rainbow","🌈",reply:"So many colors!")]),
            scene("weather","We saw a {2}! How is the weather now?", "🌍", [
                Answer("Rainy","🌧️",aliases:["rain", "raining"],reply:"Pitter patter!"), Answer("Sunny","☀️",aliases:["sun"],reply:"The sun feels warm."),
                Answer("Snowy","❄️",aliases:["snow", "snowing"],reply:"Look at those snowflakes!")]),
            scene("home","It’s {3} and we’re home! What’s next?", "🏡", [
                Answer("Paint","🎨",aliases:["painting", "draw", "drawing"],reply:"Paint a picture of our trip!"), Answer("Snack","🥪",aliases:["eat", "hungry"],reply:"Time for a tasty snack!"),
                Answer("Rest","🛏️",aliases:["sleep", "nap", "tired"],reply:"Let’s get cozy after our adventure.")])
        ]
    ]
}
