import SwiftUI

extension Color {
    init(garden hex: Int) {
        self.init(.sRGB, red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255, opacity: 1)
    }
    static let ink = Color(garden: 0x193958)
    static let fern = Color(garden: 0x116147)
    static let lagoon = Color(garden: 0x007861)
    static let deepBlue = Color(garden: 0x165CA2)
    static let honey = Color(garden: 0xFFCD45)
    static let cream = Color(garden: 0xFFFEF7)


}

extension Trail {
    var paper: Color {
        switch self {
        case .animals: return Color(garden: 0xFFF1D8)
        case .colors: return Color(garden: 0xFFE5ED)
        case .numbers: return Color(garden: 0xE1F2FF)
        case .letters: return Color(garden: 0xEDE4FF)
        case .shapes: return Color(garden: 0xD4F6F1)
        case .talk: return Color(garden: 0xFFF7C8)
        case .spanish: return Color(garden: 0xFFEBCE)
        case .french: return Color(garden: 0xE5E6FF)
        case .german: return Color(garden: 0xE4F7DA)
        case .japanese: return Color(garden: 0xFFE5ED)
        }
    }
    var rim: Color {
        switch self {
        case .animals: return Color(garden: 0xE2964D)
        case .colors: return Color(garden: 0xDA7496)
        case .numbers: return Color(garden: 0x65ACE0)
        case .letters: return Color(garden: 0xAC87D8)
        case .shapes: return Color(garden: 0x54B498)
        case .talk: return Color(garden: 0xD9AA35)
        case .spanish: return Color(garden: 0xD9924D)
        case .french: return Color(garden: 0x8887CC)
        case .german: return Color(garden: 0x63A96D)
        case .japanese: return Color(garden: 0xD87BA1)
        }
    }
}

struct PressDown: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .offset(y: configuration.isPressed ? 3 : 0)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension View {
    func bubble(_ face: Color = .cream, rim: Color = Color.ink.opacity(0.15),
                corner: CGFloat = 25, depth: CGFloat = 5) -> some View {
        background {
            let box = RoundedRectangle(cornerRadius: corner, style: .continuous)
            box.fill(rim).offset(y: depth)
            box.fill(face)
            box.strokeBorder(Color.white.opacity(0.82), lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }
}

struct GardenSky: View {
    var evening = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breeze = false
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let r = min(w,h)
            ZStack {
                LinearGradient(colors: [Color(garden: evening ? 0xC5BDFF : 0x8ADBFF),
                                        Color(garden: 0xE6FBFF), Color(garden: 0xFFF8C7)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(Color(garden: 0xFFE586))
                    .frame(width: r * 0.20, height: r * 0.20)
                    .overlay(Circle().stroke(.white.opacity(0.20), lineWidth: r * 0.04))
                    .position(x: w * 0.88, y: h * 0.19)
                ForEach(0..<5, id: \.self) { n in
                    Image(systemName: "cloud.fill")
                        .font(.system(size: r * (n == 0 ? 0.19 : 0.12)))
                        .foregroundStyle(.white.opacity(n % 2 == 0 ? 0.65 : 0.82))
                        .offset(x: breeze && !reduceMotion ? 12 : -7)
                        .position(x: w * [0.1,0.27,0.91,0.66,0.08][n],
                                  y: h * [0.23,0.42,0.4,0.1,0.57][n])
                }
                Ellipse().fill(Color(garden: 0xA7DDA7))
                    .frame(width: w*1.8, height: h*0.88).position(x: w*0.90, y: h*0.94)
                Ellipse().fill(Color(garden: 0x8FCE87))
                    .frame(width: w*1.7, height: h*0.75).position(x: w*0.05, y: h*0.94)
                Ellipse().fill(LinearGradient(colors: [Color(garden: 0xD4F18F),Color(garden: 0x86CE72)],
                                               startPoint: .top, endPoint: .bottom))
                    .frame(width: w*2.2, height: h*0.81).position(x: w*0.62, y: h*1.075)
                ForEach(0..<18, id: \.self) { n in
                    Image(systemName: n % 3 == 0 ? "leaf.fill" : "camera.macro")
                        .font(.system(size: CGFloat(12+(n*7)%16),weight:.heavy))
                        .foregroundStyle(n % 3 == 0 ? Color.fern.opacity(0.19) : Color.white.opacity(0.55))
                        .rotationEffect(.degrees(Double((n*23)%52)-26))
                        .position(x: w*CGFloat((n*41+2)%101)/100, y: h*(0.73+CGFloat((n*17)%28)/100))
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) { breeze = true }
            }
        }
    }
}

struct BloomPortrait: View {
    var size: CGFloat
    var cheering = false
    var costumeOverride: DragonCostume?
    @EnvironmentObject private var store: PlayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lit = false
    var body: some View {
        ZStack {
            Ellipse().fill(Color.fern.opacity(0.17))
                .frame(width: size * 0.6, height: size * 0.09)
                .offset(y: size * 0.43)
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                let cycle = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4)
                let wave = !reduceMotion && cycle < 1.5 ? sin(cycle * .pi * 4) * sin(cycle * .pi / 1.5) * 10 : 0
                // Separate the raised paw at the wrist; use the original pixels for both layers.
                let paw = Path { path in
                    path.move(to: CGPoint(x: size * 0.735, y: size * 0.382))
                    path.addLine(to: CGPoint(x: size * 0.765, y: size * 0.345))
                    path.addLine(to: CGPoint(x: size, y: size * 0.30))
                    path.addLine(to: CGPoint(x: size, y: size * 0.51))
                    path.addLine(to: CGPoint(x: size * 0.81, y: size * 0.515))
                    path.addLine(to: CGPoint(x: size * 0.735, y: size * 0.467))
                    path.closeSubpath()
                }
                let body = Path { path in
                    path.addRect(CGRect(x: 0, y: 0, width: size, height: size))
                    path.addPath(paw)
                }
                ZStack {
                    Image("Bloom").resizable().scaledToFit()
                        .frame(width: size, height: size)
                        .mask(body.fill(style: FillStyle(eoFill: true)))
                    Image("Bloom").resizable().scaledToFit()
                        .frame(width: size, height: size)
                        .mask(paw.fill())
                        .rotationEffect(.degrees(wave), anchor: UnitPoint(x: 0.78, y: 0.50))
                    if let asset = (costumeOverride ?? store.book.costume).artwork {
                        Image(asset).resizable().scaledToFit()
                            .frame(width: size * 0.41, height: size * 0.23)
                            .rotationEffect(.degrees(-6))
                            .offset(x: size * 0.015, y: -size * 0.36)
                    }
                }
                .offset(y: reduceMotion ? 0 : sin(cycle * .pi / 2) * size * 0.012)
                .shadow(color: Color.fern.opacity(0.12), radius: 5, y: 5)
            }
            ForEach(0..<4, id: \.self) { k in
                Image(systemName: k == 1 ? "sparkles" : "sparkle")
                    .font(.system(size: size * (cheering ? 0.14 : 0.095), weight: .bold))
                    .foregroundStyle(k % 2 == 1 ? Color.white : .honey)
                    .shadow(color: Color.orange.opacity(0.25), radius: 2, y: 2)
                    .opacity(lit || reduceMotion || cheering ? 1.0 : 0.45)
                    .offset(x: size * [-0.40,0.39,-0.34,0.42][k], y: size * [-0.22,-0.29,0.15,0.15][k])
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .onAppear {
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { lit = true }
            }
        }
    }
}

struct RoundButton: View {
    let icon: String
    let label: String
    var tint: Color = .ink
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 20, weight: .bold))
                .foregroundStyle(tint).frame(width: 46, height: 46)
                .bubble(corner: 24, depth: 3)
        }
        .buttonStyle(PressDown())
        .accessibilityLabel(Text(label))
    }
}

struct ActionButton: View {
    let text: String
    let icon: String
    var color: Color = .lagoon
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(text, systemImage: icon)
                .font(.system(.headline,design:.rounded,weight:.bold))
                .lineLimit(1).minimumScaleFactor(0.65)
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10).frame(maxWidth: .infinity,minHeight: 54)
                .bubble(color, rim: .ink.opacity(0.5), corner: 22, depth: 4)
        }
        .buttonStyle(PressDown())
    }
}

struct AnswerArt: View {
    let answer: Answer
    let size: CGFloat
    var body: some View {
        Group {
            switch answer.symbol {
            case "paint":
                VStack(spacing: 2) {
                    Image("Color-" + answer.title).resizable().scaledToFit()
                        .frame(height: size * 0.42)
                    Image("Balloon-" + answer.title).resizable().scaledToFit()
                        .frame(height: size * 0.88)
                }
            case "digit", "letter":
                Text(answer.title).font(.system(size: size * 0.91, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.deepBlue)
                    .lineLimit(1).minimumScaleFactor(0.7)
            case "shape":
                Image("Shape-" + answer.title).resizable().scaledToFit()
            default:
                Text(answer.symbol).font(.system(size: size * 0.85))
            }
        }
        .frame(width: size, height: answer.symbol == "paint" ? size * 1.4 : size)
        .accessibilityHidden(true)
    }
}
