import SwiftUI

struct SoundButton: View {
    @EnvironmentObject private var voice: BloomVoice
    var body: some View {
        RoundButton(icon: voice.narration ? "speaker.wave.2.fill" : "speaker.slash.fill",
                    label: voice.narration ? "Turn voice off" : "Turn voice on") {
            voice.narration.toggle()
            if voice.narration { voice.say("Hello, friend!") }
        }
    }
}
