import SwiftUI

enum TKColor {
    // Official character palette: polished gold, warm espresso, ruby jewels and cream.
    static let deepBlue = Color(red: 0.20, green: 0.055, blue: 0.018)
    static let royalBlue = Color(red: 0.48, green: 0.13, blue: 0.035)
    static let navy = Color(red: 0.075, green: 0.025, blue: 0.012)
    static let gold = Color(red: 0.93, green: 0.56, blue: 0.035)
    static let paleGold = Color(red: 1.00, green: 0.84, blue: 0.36)
    static let ruby = Color(red: 0.56, green: 0.035, blue: 0.13)
    static let warmWhite = Color(red: 1.00, green: 0.965, blue: 0.90)
    static let success = Color(red: 0.22, green: 0.52, blue: 0.25)
    static let warning = Color(red: 0.70, green: 0.10, blue: 0.08)

    static let royalGradient = LinearGradient(
        colors: [navy, deepBlue, Color(red: 0.48, green: 0.16, blue: 0.025)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let goldGradient = LinearGradient(
        colors: [Color(red: 0.63, green: 0.28, blue: 0.01), gold, paleGold, Color(red: 0.54, green: 0.19, blue: 0.01)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct OfficialBrandMark: View {
    var size: CGFloat = 46

    var body: some View {
        Image("ThroneKingOfficialLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .stroke(TKColor.gold.opacity(0.72), lineWidth: max(1, size * 0.018))
            }
            .shadow(color: TKColor.gold.opacity(0.28), radius: 12, y: 5)
            .accessibilityHidden(true)
    }
}

struct CrownMark: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            Circle()
                .fill(TKColor.goldGradient)
            Image(systemName: "crown.fill")
                .font(.system(size: size * 0.45, weight: .black))
                .foregroundStyle(TKColor.navy)
        }
        .frame(width: size, height: size)
        .shadow(color: TKColor.gold.opacity(0.35), radius: 8, y: 4)
    }
}

struct RoyalButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: compact ? 14 : 17, weight: .bold, design: .rounded))
            .foregroundStyle(TKColor.navy)
            .padding(.horizontal, compact ? 14 : 20)
            .frame(height: compact ? 40 : 54)
            .background(TKColor.goldGradient, in: RoundedRectangle(cornerRadius: compact ? 14 : 18))
            .shadow(color: TKColor.gold.opacity(0.28), radius: configuration.isPressed ? 3 : 9, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct CrownRating: View {
    let score: Double
    var compact = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "crown.fill")
                .foregroundStyle(TKColor.gold)
            Text(score.formatted(.number.precision(.fractionLength(1))))
                .font(.system(size: compact ? 14 : 17, weight: .heavy, design: .rounded))
        }
    }
}

struct RoyalCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .stroke(
                        LinearGradient(
                            colors: [TKColor.gold.opacity(0.52), TKColor.ruby.opacity(0.18), TKColor.deepBlue.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: TKColor.deepBlue.opacity(0.14), radius: 16, y: 7)
    }
}

extension View {
    func royalScreen() -> some View {
        self
            .fontDesign(.rounded)
            .foregroundStyle(TKColor.navy)
            .background(
                LinearGradient(
                    colors: [TKColor.warmWhite, Color.white, TKColor.paleGold.opacity(0.20)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
    }
}
