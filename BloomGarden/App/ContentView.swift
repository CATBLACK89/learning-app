import SwiftUI
import AVFoundation

struct ContentView: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var quietMotion
    @State private var greeted = false

    var body: some View {
        ZStack {
            GardenSky(evening: store.page == .garden)
            Group {
                switch store.page {
                case .home: WelcomeView()
                case .profile: ProfileView()
                case .shop: RewardShopView()
                case .lessons(let trail): TopicMenu(trail: trail)
                case .game(let trail):
                    if let round = store.book.round(trail) {
                        LessonView(trail: trail, round: round)
                    } else {
                        WelcomeView()
                    }
                case .reward(let trail, let starCount): FlowerReward(trail: trail, starCount: starCount)
                case .garden: FlowerGarden()
                }
            }
            .transition(.opacity)
            .id(store.page.viewID)
        }
        .animation(quietMotion ? nil : .easeOut(duration: 0.19), value: store.page)
        .fontDesign(.rounded)
        .foregroundStyle(Color.ink)
        .sheet(isPresented: $store.showAdult) {
            GrownUps().environmentObject(store).environmentObject(voice)
        }
        .alert("Progress could not be saved", isPresented: $store.saveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.canPurchase ? "Your current game is available, but progress may not save after closing the app." : "The local save could not be opened or verified. Your existing saved data has been preserved. Purchases are unavailable.")
        }
        .onAppear {
            if !greeted && store.page == .home {
                greeted = true
                voice.say("Hi, \(store.book.profile.username)! I’m \(store.book.profile.dragonName). Pick a game and we’ll grow a flower together.")
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { voice.stop() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: DispatchQueue.main)) { _ in
            if voice.micActive || voice.reading { voice.stop() }
        }
    }
}
