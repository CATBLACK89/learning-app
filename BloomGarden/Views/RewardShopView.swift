import SwiftUI

struct RewardShopView: View {
    @EnvironmentObject private var store: PlayStore
    @State private var confirmation: ShopChoice?
    @State private var notice = ""

    private enum ShopChoice: Identifiable {
        case costume(DragonCostume), decoration(GardenDecoration)
        var id: String { title }
        var title: String {
            switch self {
            case .costume(let item): item.title
            case .decoration(let item): item.title
            }
        }
        var cost: Int {
            switch self {
            case .costume(let item): item.cost
            case .decoration(let item): item.cost
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    RoundButton(icon: "house.fill", label: "Home", action: store.home)
                    Spacer()
                    SoundButton()
                }
                Text("Reward shop").font(.largeTitle.bold())
                Label("\(store.book.coins) coins", systemImage: "star.circle.fill")
                    .font(.title.bold()).foregroundStyle(Color.fern)
                    .padding(15).bubble(Color.honey, corner: 22)
                Text("Earn 10 coins for every completed lesson. No real money needed.")
                    .font(.subheadline.bold()).multilineTextAlignment(.center)
                Text("Dragon costumes").font(.title2.bold())
                ForEach(DragonCostume.allCases) { item in
                    rewardRow(item.title, artwork: item.artwork ?? "Bloom", price: item.cost,
                              owned: store.book.owns(item), action: {
                        if store.book.owns(item) {
                            store.equipCostume(item)
                            notice = "Your dragon is wearing \(item.title.lowercased())!"
                        } else {
                            confirmation = .costume(item)
                        }
                    }, ownedLabel: store.book.costume == item ? "Wearing" : "Wear")
                }
                Text("Garden decorations").font(.title2.bold())
                ForEach(GardenDecoration.allCases) { item in
                    rewardRow(item.title, artwork: item.artwork, price: item.cost,
                              owned: store.book.decorations.contains(item), action: {
                        confirmation = .decoration(item)
                    }, ownedLabel: "In garden", decoration: true)
                }
                if !notice.isEmpty { Text(notice).font(.headline).foregroundStyle(Color.fern) }
                if !store.canPurchase { Text("Save protection is unavailable. Purchases are disabled.").foregroundStyle(.red) }
            }
            .padding(20).frame(maxWidth: 650).frame(maxWidth: .infinity)
        }
        .alert(item: $confirmation) { item in
            Alert(title: Text("Unlock \(item.title)?"), message: Text("Use \(item.cost) earned coins."),
                  primaryButton: .default(Text("Unlock")) {
                      let success: Bool
                      switch item {
                      case .costume(let costume): success = store.buy(costume)
                      case .decoration(let decoration): success = store.buy(decoration)
                      }
                      notice = success ? "Reward unlocked!" : "Could not unlock this reward."
                  }, secondaryButton: .cancel())
        }
    }

    private func rewardRow(_ title: String, artwork: String, price: Int, owned: Bool,
                           action: @escaping () -> Void, ownedLabel: String, decoration: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(artwork).resizable().scaledToFit().frame(width: 64, height: 64)
            Text(title).font(.headline)
            Spacer()
            Button(owned ? ownedLabel : "\(price) coins", action: action)
                .font(.subheadline.bold()).padding(10)
                .background(Color(garden: 0xDDF4D6), in: Capsule())
                .disabled(owned ? decoration || ownedLabel == "Wearing" : !store.canPurchase || store.book.coins < price)
        }
        .padding(14).bubble(corner: 18)
    }
}
