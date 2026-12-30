import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: PlayStore
    @State private var username = ""
    @State private var dragonName = ""
    @State private var costume = DragonCostume.classic

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    RoundButton(icon: "house.fill", label: "Home", action: store.home)
                    Spacer()
                    SoundButton()
                }
                Text("My profile").font(.largeTitle.bold())
                BloomPortrait(size: 180, costumeOverride: costume)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Your username").font(.headline)
                    nameField("Friend", text: $username, label: "Username")
                    Text("Your dragon’s name").font(.headline)
                    nameField("Bloom", text: $dragonName, label: "Dragon name")
                    Text("Choose a nickname, not your real name. Saved locally on this device. No account needed.")
                        .font(.footnote).foregroundStyle(Color.fern)
                    Text("Dragon wardrobe").font(.headline)
                    ForEach(DragonCostume.allCases) { item in
                        Button {
                            costume = item
                        } label: {
                            HStack {
                                if let artwork = item.artwork {
                                    Image(artwork).resizable().scaledToFit().frame(width: 44, height: 28)
                                }
                                Text(item.title)
                                Spacer()
                                if !store.book.owns(item) {
                                    Label("\(item.cost) coins", systemImage: "lock.fill")
                                        .font(.caption.bold())
                                } else if costume == item {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.fern)
                                }
                            }.padding(8)
                        }.buttonStyle(.plain)
                    }
                    Button("Visit reward shop", action: store.openShop).font(.headline).foregroundStyle(Color.fern)
                    if !store.book.owns(costume) {
                        Text("Preview only. Unlock this outfit in the reward shop.")
                            .font(.caption).foregroundStyle(Color.fern)
                    }
                    ActionButton(text: "Save profile", icon: "checkmark") {
                        store.saveProfile(username: username, dragonName: dragonName)
                        if store.book.owns(costume) { store.equipCostume(costume) }
                        store.home()
                    }
                }
                .padding(20).bubble(corner: 25)
            }
            .padding(20).frame(maxWidth: 620).frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            username = store.book.profile.username
            dragonName = store.book.profile.dragonName
            costume = store.book.costume
        }
    }
    private func nameField(_ placeholder: String, text: Binding<String>, label: String) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain)
            .font(.title3.weight(.semibold)).foregroundStyle(Color.ink).tint(Color.deepBlue)
            .padding(12).frame(minHeight: 48)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink.opacity(0.65), lineWidth: 1.5))
            .accessibilityLabel(label)
            .environment(\.colorScheme, .light)
    }
}
