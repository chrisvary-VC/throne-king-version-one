import SwiftUI

enum TKColor {
    static let deepBlue = Color(red: 0.02, green: 0.20, blue: 0.57)
    static let royalBlue = Color(red: 0.07, green: 0.38, blue: 0.79)
    static let navy = Color(red: 0.04, green: 0.06, blue: 0.23)
    static let gold = Color(red: 0.84, green: 0.65, blue: 0.18)
    static let paleGold = Color(red: 1.00, green: 0.89, blue: 0.54)
    static let warmWhite = Color(red: 0.97, green: 0.97, blue: 0.95)
    static let success = Color(red: 0.27, green: 0.75, blue: 0.54)
    static let warning = Color(red: 1.00, green: 0.72, blue: 0.30)

    static let royalGradient = LinearGradient(
        colors: [deepBlue, Color(red: 0.08, green: 0.08, blue: 0.44)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let goldGradient = LinearGradient(
        colors: [gold, paleGold, Color(red: 0.65, green: 0.42, blue: 0.05)],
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
                    .stroke(.white.opacity(0.24), lineWidth: 1)
            }
            .shadow(color: TKColor.navy.opacity(0.24), radius: 8, y: 4)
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
            .background(.white.opacity(0.97), in: RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .stroke(TKColor.royalBlue.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: TKColor.navy.opacity(0.10), radius: 16, y: 7)
    }
}

extension View {
    func royalScreen() -> some View {
        self
            .fontDesign(.rounded)
            .foregroundStyle(TKColor.navy)
            .background(TKColor.warmWhite.ignoresSafeArea())
    }
}
