import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var store: PlayStore
    @EnvironmentObject private var voice: BloomVoice

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height * 1.12
            let roomy = geo.size.width >= 640 && geo.size.height >= 635
            let short = geo.size.height < 670
            let margin: CGFloat = roomy ? 32 : 16
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    SoundButton()
                    Spacer(minLength: 0)
                    Button(action: store.garden) {
                        HStack(spacing: 7) {
                            Image("GardenIcon").resizable().scaledToFit().frame(width: 25, height: 25).accessibilityHidden(true)
                            Text("My garden").fontWeight(.bold).minimumScaleFactor(0.7)
                            Text("\(store.book.totalFlowers)").bold()
                                .foregroundStyle(Color.fern)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Color.green.opacity(0.14), in: Capsule())
                        }
                        .font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1)
                        .padding(.horizontal, 11).frame(height: 46).bubble(corner: 24, depth: 3)
                    }
                    .buttonStyle(PressDown())
                    .disabled(voice.reading)
                    Spacer(minLength: 0)
                    RoundButton(icon: "lock.fill", label: "Grown-ups", action: store.adult)
                        .disabled(voice.reading)
                }
                .frame(maxWidth: 1020)
                HStack(spacing: 8) {
                    Button(action: store.openProfile) {
                        Label(store.book.profile.username, systemImage: "person.crop.circle")
                            .font(.subheadline.bold()).lineLimit(1)
                            .padding(.horizontal, 14).padding(.vertical, 9).bubble(corner: 18, depth: 2)
                    }.accessibilityLabel("My profile")
                    Button(action: store.openShop) {
                        Label("Shop · \(store.book.coins)", systemImage: "gift.fill")
                            .font(.subheadline.bold()).lineLimit(1)
                            .padding(.horizontal, 14).padding(.vertical, 9).bubble(corner: 18, depth: 2)
                    }.accessibilityLabel("Reward shop, \(store.book.coins) coins")
                }.buttonStyle(PressDown()).disabled(voice.reading)
                ScrollView(showsIndicators: false) {
                    if wide {
                        HStack(spacing: roomy ? 36 : 12) {
                            hero(size: min(geo.size.height * 0.55, geo.size.width * 0.30, 385),
                                 titleSize: roomy ? 45 : 28)
                                .frame(width: geo.size.width * 0.37)
                            menus(columns: 2, height: roomy ? 127 : max(60, min(94,(geo.size.height - 124)/3)), tall: false)
                        }
                        .frame(maxWidth: 1050, minHeight: max(200,geo.size.height - 94))
                    } else {
                        VStack(spacing: short ? 12 : 20) {
                            hero(size: min(geo.size.height * (short ? 0.245 : 0.315), geo.size.width * 0.63, 365),
                                 titleSize: roomy ? 56 : (short ? 34 : 42))
                            menus(columns: roomy ? 3 : 2, height: roomy ? min(160,geo.size.height * 0.151) : (short ? 74 : 94), tall: roomy)
                        }
                        .frame(maxWidth: 820, minHeight: max(200,geo.size.height - 94))
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .padding(.horizontal, margin).padding(.top, 8).padding(.bottom, 4)
            .frame(maxWidth: .infinity)
        }
    }

    private func hero(size: CGFloat, titleSize: CGFloat) -> some View {
        VStack(spacing: 5) {
            Text("\(store.book.profile.dragonName)’s Garden")
                .font(.system(size: titleSize, weight: .black, design: .rounded))
                .foregroundStyle(Color.ink)
                .shadow(color: Color.white.opacity(0.95), radius: 0, y: 3)
                .lineLimit(1).minimumScaleFactor(0.65)
                .accessibilityAddTraits(.isHeader)
            Button {
                voice.say("Hi! I’m \(store.book.profile.dragonName). Pick a game and help me grow a flower!", force: true)
            } label: {
                BloomPortrait(size: size)
            }
            .buttonStyle(PressDown()).accessibilityLabel("Meet \(store.book.profile.dragonName) the dragon")
            .disabled(voice.reading)
            HStack(spacing: 6) {
                ForEach(0..<3) { index in
                    Image(systemName: index < store.book.flowersToday ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(Color.fern)
                }
                Text("Today: \(min(3, store.book.flowersToday))/3 flowers")
                    .font(.caption.bold())
            }
            .accessibilityElement(children: .combine)
            Text(voice.reading ? "Listen to \(store.book.profile.dragonName)…" : "Pick a game!").font(.system(size: titleSize * 0.48, weight:.heavy, design:.rounded))
                .foregroundStyle(Color.fern)
        }
    }

    private func menus(columns: Int, height: CGFloat, tall: Bool) -> some View {
        VStack(spacing: 14) {
            levelPicker
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(),spacing: 13), count: columns), spacing: 15) {
            ForEach(Trail.allCases) { trail in
                Button { store.openLessons(trail) } label: {
                    Group {
                        if tall {
                            VStack(spacing: 5) {
                                Image(trail.icon).resizable().scaledToFit().frame(width: height * 0.45, height: height * 0.45).accessibilityHidden(true)
                                caption(trail,size: 24)
                            }
                        } else {
                            HStack(spacing: 6) {
                                Image(trail.icon).resizable().scaledToFit().frame(width: min(48, height * 0.48), height: min(48, height * 0.48)).accessibilityHidden(true)
                                caption(trail,size: min(22,height * 0.215))
                            }
                            .padding(.horizontal, 7)
                        }
                    }
                    .frame(maxWidth: .infinity).frame(height: height)
                    .bubble(trail.paper, rim: trail.rim, corner: min(27,height * 0.3))
                }
                .buttonStyle(PressDown())
                .accessibilityLabel(trail.title)
                .disabled(voice.reading)
                .accessibilityHint(store.book.round(trail) == nil ? "Start a game" : "Keep playing")
            }
        }
            .padding(.bottom, 10).padding(.horizontal, 2)
        }
    }

    private var levelPicker: some View {
        VStack(spacing: 5) {
            Text("Language practice").font(.headline.weight(.heavy))
            Picker("Vocabulary level", selection: Binding(get: { store.book.languageLevel }, set: store.setLanguageLevel)) {
                ForEach(LearningLevel.allCases) { level in Text(level.title).tag(level) }
            }
            .pickerStyle(.segmented)
            .disabled(voice.reading)
            Text(store.book.languageLevel.recommendation)
                .font(.caption.bold()).foregroundStyle(Color.fern)
        }
        .padding(10).bubble(corner: 16, depth: 2)
    }

    private func caption(_ trail: Trail, size: CGFloat) -> some View {
        VStack(spacing: 4) {
            Text(trail.title).font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.68)
            HStack(spacing: 4) {
                ForEach(0..<5,id:\.self) { i in
                    Circle().fill(i < (store.book.round(trail)?.chosen.count ?? 0) ? Color.lagoon : trail.paper)
                        .overlay(Circle().strokeBorder(Color.ink.opacity(0.8), lineWidth: 1.25))
                        .frame(width: 10,height: 10)
                }
            }
        }
    }
}
