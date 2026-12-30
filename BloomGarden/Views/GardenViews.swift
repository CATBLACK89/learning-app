import SwiftUI
import LocalAuthentication

private extension Trail {
    // Each collectible is a transparent PNG in the asset catalog.
    var flowerImage: String {
        switch self {
        case .animals: return "Flower-Sunflower"
        case .colors: return "Flower-Tulip"
        case .numbers: return "Flower-Daisy"
        case .letters: return "Flower-Orchid"
        case .shapes: return "Flower-Hibiscus"
        case .talk: return "Flower-Hyacinth"
        case .spanish: return "Flower-Rose"
        case .french: return "Flower-Lavender"
        case .german: return "Flower-Cornflower"
        case .japanese: return "Flower-CherryBlossom"
        }
    }
}

struct FlowerReward: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    @Environment(\.accessibilityReduceMotion) private var lessMotion
    let trail: Trail
    let starCount: Int
    @State private var bloomed = false

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width*0.61,geo.size.height*0.33,330)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    Text("You grew a flower!")
                        .font(.system(size: min(42,geo.size.width*0.088),weight:.black,design:.rounded))
                        .multilineTextAlignment(.center)
                    ZStack(alignment: .bottomTrailing) {
                        BloomPortrait(size: size,cheering: true)
                        Image(trail.flowerImage).resizable().scaledToFit()
                            .frame(width: size*0.36, height: size*0.36)
                            .accessibilityLabel(trail.flower)
                            .padding(6).background(.white,in: Circle())
                            .shadow(color: .fern.opacity(0.16),radius: 5,y: 4)
                            .scaleEffect(bloomed || lessMotion ? 1 : 0.15,anchor:.bottom)
                    }
                    HStack(spacing: 10) {
                        ForEach(0..<starCount,id:\.self) { n in
                            Image("RewardStar").resizable().scaledToFit().frame(width: 40, height: 40)
                                .offset(y: abs(CGFloat(n) - CGFloat(starCount - 1) / 2) * 5)
                        }
                    }
                    .padding(.bottom, 8)
                    .accessibilityElement(children:.ignore)
                    .accessibilityLabel("\(starCount) \(starCount == 1 ? "star" : "stars")")
                    Text("A new \(trail.flower) for your garden.")
                        .font(.system(.title3,design:.rounded,weight:.bold)).multilineTextAlignment(.center)
                    ActionButton(text:"My garden",icon:"leaf.fill",action:store.garden)
                        .disabled(voice.reading)
                    HStack(spacing: 12) {
                        ActionButton(text:"Again",icon:"arrow.clockwise",color:.deepBlue) { store.start(trail, topic: store.book.selectedTopic(trail)) }
                        ActionButton(text:"Home",icon:"house.fill",color:.deepBlue,action:store.home)
                    }
                    .disabled(voice.reading)
                }
                .frame(maxWidth: 510,minHeight: max(220,geo.size.height-54))
                .padding(23).frame(maxWidth:.infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onAppear {
            if lessMotion { bloomed = true }
            else { withAnimation(.spring(response:0.5,dampingFraction:0.55).delay(0.15)) { bloomed = true } }
        }
    }
}

struct FlowerGarden: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    @State private var selected: Int?
    @Environment(\.accessibilityReduceMotion) private var lessMotion

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > 610
            let flowers = store.book.garden
            VStack(spacing: 12) {
                HStack {
                    RoundButton(icon: "house.fill", label:"Home",action:store.home)
                        .disabled(voice.reading)
                    Spacer()
                    Text("My garden")
                        .font(.system(size: wide ? 38 : 28,weight:.black,design:.rounded))
                    Spacer()
                    SoundButton()
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        HStack {
                            BloomPortrait(size: min(geo.size.width*0.34,190))
                            VStack(spacing: 6) {
                                Text("\(store.book.totalFlowers)")
                                    .font(.system(size: 41,weight:.black,design:.rounded))
                                Text(store.book.totalFlowers == 1 ? "flower grown" : "flowers grown")
                                    .font(.headline.bold())
                                Text(flowers.isEmpty ? "Play a game to grow one!" : "Tap a flower to hear its name.")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .multilineTextAlignment(.center).fixedSize(horizontal: false,vertical:true)
                        }
                        .padding(14).frame(maxWidth:.infinity)
                        .bubble()
                        if !store.book.decorations.isEmpty {
                            HStack(spacing: 16) {
                                ForEach(store.book.decorations) { decoration in
                                    VStack {
                                        Image(decoration.artwork).resizable().scaledToFit().frame(width: 58, height: 58)
                                        Text(decoration.title).font(.caption.bold())
                                    }
                                }
                            }.padding(12).bubble(corner: 18)
                        }
                        LazyVGrid(columns:Array(repeating: GridItem(.flexible(),spacing: 8),count:wide ? 6:4),spacing:14) {
                            ForEach(0..<max(12,flowers.count),id:\.self) { n in
                                if n < flowers.count {
                                    let flower = flowers[n]
                                    Button {
                                        selected = n
                                        voice.say("A \(flower.flower) from \(flower.title)!",force:true)
                                    } label: {
                                        Image(flower.flowerImage).resizable().scaledToFit()
                                            .frame(width: wide ? 76 : min(62,geo.size.width/6),
                                                   height: wide ? 76 : min(62,geo.size.width/6))
                                            .frame(maxWidth:.infinity,minHeight:wide ? 92 : 72)
                                            .bubble(selected == n ? .honey : flower.paper,rim:flower.rim,corner:19)
                                            .scaleEffect(selected == n && !lessMotion ? 1.06 : 1)
                                    }
                                    .buttonStyle(PressDown())
                                    .disabled(voice.reading)
                                    .accessibilityLabel("\(flower.flower) from \(flower.title)")
                                } else {
                                    Image(systemName:"leaf.fill")
                                        .font(.system(size:26))
                                        .foregroundStyle(Color.fern.opacity(0.46))
                                        .frame(maxWidth:.infinity,minHeight:wide ? 92 : 72)
                                        .background(.white.opacity(0.32),in:RoundedRectangle(cornerRadius:19))
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .padding(.horizontal,4)
                        if let selected, flowers.indices.contains(selected) {
                            Text(flowers[selected].flower.capitalized)
                                .font(.title2.bold()).padding(.horizontal,17).padding(.vertical,7)
                                .background(Color.cream,in:Capsule())
                        }
                        if store.book.totalFlowers > 24 {
                            Text("Your 24 newest flowers").font(.subheadline.bold())
                        }
                        ActionButton(text:"Grow a flower",icon:"play.fill",action:store.home)
                            .disabled(voice.reading)
                            .frame(maxWidth: 360)
                    }.padding(.vertical, 12).padding(.horizontal, 3)
                }.scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: 770).padding(16).frame(maxWidth:.infinity)
        }
        .animation(lessMotion ? nil : .spring(response:0.25,dampingFraction:0.6),value:selected)
    }
}

struct GrownUps: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var unlocked = false
    @State private var authentication: LAContext?
    @State private var authenticationMessage = ""
    @State private var showReset = false

    var body: some View {
        NavigationStack {
            Group {
                if unlocked { settings } else { gate }
            }
            .navigationTitle("Grown-ups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.disabled(voice.requesting || authentication != nil)
                }
            }
        }
        .interactiveDismissDisabled(voice.requesting || authentication != nil)
        .onDisappear { cancelAuthentication() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                unlocked = false
                showReset = false
                cancelAuthentication()
            }
        }
        .tint(.lagoon)
    }

    private var gate: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "lock.shield.fill").font(.system(size: 48))
                    .foregroundStyle(Color.lagoon)
                Text("Ask a grown-up").font(.title.bold())
                Text("Use Touch ID, Face ID, or the device passcode to open the voice controls and learning progress.")
                    .multilineTextAlignment(.center)
                if !authenticationMessage.isEmpty {
                    Text(authenticationMessage).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                if authentication != nil { ProgressView("Checking…") }
                ActionButton(text:"Unlock",icon:"lock.open.fill",action:authenticate)
                    .disabled(authentication != nil)
            }.padding(26).frame(maxWidth:480).frame(maxWidth:.infinity)
        }
    }

    private func authenticate() {
        guard authentication == nil else { return }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            authenticationMessage = "Device authentication isn’t available. Check that a device passcode is set and try again."
            return
        }
        authenticationMessage = ""
        authentication = context
        Task { @MainActor in
            defer {
                if authentication === context { authentication = nil }
            }
            do {
                let verified = try await context.evaluatePolicy(
                    .deviceOwnerAuthentication,
                    localizedReason: "Open the grown-ups area of Bloom’s Garden."
                )
                guard authentication === context else { return }
                if verified { unlocked = true }
                else { authenticationMessage = "Couldn’t verify. Please try again." }
            } catch {
                guard authentication === context else { return }
                authenticationMessage = "Couldn’t verify. Please try again."
            }
        }
    }

    private func cancelAuthentication() {
        authentication?.invalidate()
        authentication = nil
    }

    private var settings: some View {
        Form {
            Section {
                Toggle("Read questions aloud", isOn: $voice.narration)
                Toggle("Spoken answers", isOn: Binding(get:{ voice.enabled },set:{ voice.setSpeech($0) }))
                    .disabled(voice.requesting)
                if voice.requesting { ProgressView("Checking permissions…") }
                if !voice.setupMessage.isEmpty {
                    Text(voice.setupMessage).font(.subheadline)
                }
            } header: {
                Text("Bloom’s voice")
            } footer: {
                Text("Spoken answers use on-device recognition in the lesson language when supported. Bloom listens only after a tap, for up to seven seconds. Audio and transcripts aren’t saved by the game. Children can tap answers in most activities and type answers in advanced language lessons. Speech recognition may miss a child’s words and doesn’t assess pronunciation.")
            }
            Section {
                ForEach(Trail.allCases) { trail in
                    let report = store.book.report(trail)
                    HStack {
                        Image(trail.icon).resizable().scaledToFit().frame(width: 30, height: 30).accessibilityHidden(true)
                        VStack(alignment:.leading,spacing:3) {
                            Text(trail.title).bold()
                            if trail == .talk {
                                Text("\(report.answers) conversation turns")
                                    .font(.caption).foregroundStyle(.secondary)
                            } else {
                                Text("\(report.answers) solved · \(report.withHelp) with help")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text("\(report.completed)")
                            Image(trail.flowerImage).resizable().scaledToFit()
                                .frame(width: 26, height: 26)
                                .accessibilityHidden(true)
                        }
                        .accessibilityLabel("\(report.completed) flowers")
                    }
                }
            } header: {
                Text("Learning progress")
            } footer: {
                Text("Each flower represents a completed lesson or practice round. Some rounds have fewer than five questions. Questions that needed hints can return in a later round. Conversation choices are all valid. Progress is saved locally on this device.")
            }
            Section {
                Button("Erase learning progress",role: .destructive) { showReset = true }
            }
        }
        .alert("Erase all flowers and progress?",isPresented:$showReset) {
            Button("Cancel",role:.cancel) {}
            Button("Erase",role:.destructive) {
                store.reset()
                dismiss()
            }
        } message: {
            Text("This erases every saved round on this device and can’t be undone.")
        }
    }
}
