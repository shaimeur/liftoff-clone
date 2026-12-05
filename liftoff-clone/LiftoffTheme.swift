import SwiftUI

enum LiftoffTheme {
    static let ground = Color(red: 0.043, green: 0.051, blue: 0.071)
    static let surface = Color(red: 0.082, green: 0.098, blue: 0.133)
    static let violet = Color(red: 0.486, green: 0.361, blue: 1)
    static let cyan = Color(red: 0.133, green: 0.827, blue: 0.933)
    static let elevated = Color(red: 0.114, green: 0.133, blue: 0.188)
    static let muted = Color(red: 0.580, green: 0.604, blue: 0.690)
    static let outline = Color(red: 0.165, green: 0.192, blue: 0.259)
    static let gold = Color(red: 0.984, green: 0.749, blue: 0.141)
    static let success = Color(red: 0.204, green: 0.827, blue: 0.600)
    static let danger = Color(red: 0.973, green: 0.443, blue: 0.443)
    static let gradient = LinearGradient(colors: [violet, cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct LiftCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 16) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(LiftoffTheme.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(LiftoffTheme.outline))
    }
}

struct LiftButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(LiftoffTheme.gradient, in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(.white)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct RankCard: View {
    let xp: Int
    var body: some View {
        LiftCard {
            HStack(spacing: 20) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 54))
                    .foregroundStyle(LiftoffTheme.gradient)
                    .shadow(color: LiftoffTheme.violet.opacity(0.4), radius: 16)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("YOUR LIFTING JOURNEY").font(.caption).foregroundStyle(.secondary)
                    Text(xp < 1200 ? "Gold III" : "Gold II").font(.title.bold())
                    Text("Local rank · \(xp) XP").font(.subheadline).foregroundStyle(LiftoffTheme.cyan)
                }
            }
            ProgressView(value: Double(min(xp, xp < 1200 ? 1200 : 3000)), total: xp < 1200 ? 1200 : 3000)
                .tint(LiftoffTheme.cyan)
            Text(xp < 1200 ? "\\(1200 - xp) XP to Gold II" : (xp < 3000 ? "\\(3000 - xp) XP to the next milestone" : "Milestone reached"))
                .font(.caption.bold()).foregroundStyle(LiftoffTheme.cyan)
            Text("Every completed set moves you forward.").font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct Metric: View {
    let title: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold()).monospacedDigit()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
