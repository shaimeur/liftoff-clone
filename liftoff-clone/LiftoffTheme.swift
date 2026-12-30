import SwiftUI

extension Color {
    nonisolated init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

enum Lift {
    static let ground = Color(hex: 0x0B0A10)
    static let surface = Color(hex: 0x191821)
    static let elevated = Color(hex: 0x272532)
    static let accent = Color(hex: 0xB09AFF)
    static let violet = Color(hex: 0x8255FF)
    static let muted = Color(hex: 0xA7A4B7)
    static let outline = Color.white.opacity(0.08)
    static let gold = Color(hex: 0xFFD472)
    static let mint = Color(hex: 0x62E5BF)
    static let gradient = LinearGradient(colors: [Color(hex: 0x936AFF), Color(hex: 0x6B42EF)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct LiftCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Lift.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Lift.outline))
    }
}

struct LiftButton: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Lift.gradient, in: RoundedRectangle(cornerRadius: 16))
            .foregroundStyle(.white)
            .opacity(enabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
    }
}

struct Metric: View {
    let title: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption).foregroundStyle(Lift.muted)
            Text(value).font(.title3.bold()).monospacedDigit().minimumScaleFactor(0.7)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Brand: View {
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "bolt.fill").font(.system(size: 26, weight: .black))
                .foregroundStyle(Lift.accent).accessibilityHidden(true)
            Text("LIFTOFF").font(.system(size: 24, weight: .black).italic()).tracking(-0.7)
        }.foregroundStyle(.white)
    }
}

struct RankCard: View {
    let xp: Int
    var next: Rank? { Rank.next(xp) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("CURRENT RANK").font(.caption2.bold()).tracking(1.7).foregroundStyle(Color(hex: 0xCFBDFF))
                Text(Rank.current(xp).name).font(.system(.largeTitle, weight: .heavy))
                    .minimumScaleFactor(0.65).lineLimit(1)
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill").font(.caption)
                    Text("\(xp.formatted()) XP").font(.subheadline.bold())
                }.foregroundStyle(Lift.gold)
            }
            .padding(.trailing, 130)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .trailing) {
                RankEmblem(xp: xp).frame(width: 130, height: 104).offset(x: 4)
            }
            VStack(spacing: 10) {
                GeometryReader { proxy in
                    Capsule().fill(.white.opacity(0.15))
                        .overlay(alignment: .leading) {
                            Capsule().fill(LinearGradient(colors: [Lift.violet, Color(hex: 0xD2B6FF)],
                                                         startPoint: .leading, endPoint: .trailing))
                                .frame(width: proxy.size.width * CGFloat(xp) / CGFloat(next?.xp ?? xp))
                        }
                }.frame(height: 7)
                HStack {
                    if let next {
                        Text("\((next.xp - xp).formatted()) XP to \(next.name)")
                        Spacer()
                        Text("\(xp.formatted()) / \(next.xp.formatted())").foregroundStyle(Color(hex: 0xC8BDE7))
                    } else { Text("Highest rank reached") }
                }.font(.caption.weight(.semibold))
            }
        }
        .padding(20)
        .background {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x201A38), Color(hex: 0x382364), Color(hex: 0x261949)],
                               startPoint: .leading, endPoint: .trailing)
                Canvas { ctx, size in
                    for i in 0..<8 {
                        let x = size.width - CGFloat(i * 24)
                        let rect = CGRect(x: x - 50, y: -30, width: 13, height: size.height + 60)
                        let shear = CGAffineTransform(a: 1, b: 0, c: -0.5, d: 1, tx: 95, ty: 0)
                        ctx.fill(Path(rect).applying(shear), with: .color(.white.opacity(0.025)))
                    }
                }
                RadialGradient(colors: [Lift.violet.opacity(0.55), .clear],
                               center: UnitPoint(x: 0.76, y: 0.35), startRadius: 0, endRadius: 126)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Lift.accent.opacity(0.28)))
        .accessibilityElement(children: .combine)
    }
}

// Faceted metal, wings and an enamel center, drawn in a 160 × 128 coordinate space.
struct RankEmblem: View {
    let xp: Int
    private var metal: [Color] {
        let colors: [Int]
        switch xp {
        case 20000...: colors = [0xFFF8CB, 0xFFCE52, 0xFC552B, 0x8F193C]
        case 12000...: colors = [0xFFF6FC, 0xFDA5FF, 0xAA49EF, 0x41147B]
        case 8000...: colors = [0xF5FEFF, 0x72EDFF, 0x3381F8, 0x193084]
        case 5000...: colors = [0xFFFFFF, 0xC3E1EA, 0x6B9AC5, 0x384C80]
        default: colors = [0xFFF8C3, 0xFFD451, 0xFA9216, 0x9F4307]
        }
        return colors.map(Color.init(hex:))
    }

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 160, y: size.height / 128)
            let m = metal
            func facet(_ coords: [CGFloat], _ colors: [Color], diagonal: Bool = false) {
                var path = Path()
                path.move(to: CGPoint(x: coords[0], y: coords[1]))
                for i in stride(from: 2, to: coords.count, by: 2) {
                    path.addLine(to: CGPoint(x: coords[i], y: coords[i+1]))
                }
                path.closeSubpath()
                let box = path.boundingRect
                ctx.fill(path, with: .linearGradient(Gradient(colors: colors), startPoint: box.origin,
                          endPoint: CGPoint(x: diagonal ? box.maxX : box.minX, y: box.maxY)))
            }
            for side in 0...1 {
                ctx.drawLayer { layer in
                    if side == 1 { layer.translateBy(x: 160, y: 0); layer.scaleBy(x: -1, y: 1) }
                    for i in 0..<3 {
                        let x = CGFloat(1 + i * 10), y = CGFloat(25 + i * 20)
                        var wing = Path()
                        wing.move(to: CGPoint(x: x, y: y))
                        wing.addLine(to: CGPoint(x: 54, y: y + 15))
                        wing.addLine(to: CGPoint(x: 54, y: y + 35))
                        wing.addLine(to: CGPoint(x: x + 11, y: y + 16))
                        wing.closeSubpath()
                        layer.fill(wing, with: .linearGradient(Gradient(colors: [m[0], m[1], m[2], m[3]]),
                                   startPoint: CGPoint(x: x, y: y), endPoint: CGPoint(x: x, y: y + 22)))
                        layer.stroke(wing, with: .color(m[0].opacity(0.55)), lineWidth: 0.7)
                    }
                }
            }
            facet([80,5,126,29,122,84,80,121,38,84,34,29], [m[1],m[3]])
            facet([80,3,127,28,118,36,80,17,42,36,33,28], [m[0],m[1],m[2],m[0]], diagonal: true)
            facet([33,28,43,35,48,78,80,102,80,116,38,82], [m[0],m[1],m[2],m[1]], diagonal: true)
            facet([127,28,117,35,112,78,80,102,80,116,122,82], [m[2],m[1],m[0],m[2]])
            facet([80,15,118,35,113,78,80,105,47,78,42,35], [m[3],m[1],m[3]])
            facet([80,19,114,37,110,76,80,100,50,76,46,37], [Color(hex: 0x492A50), Color(hex: 0x160F28)])
            facet([80,19,114,37,110,76,80,100], [.white.opacity(0.16), .clear])
            facet([78,33,98,33,84,54,99,54,68,90,75,64,61,64], [m[3],m[3]])
            facet([78,30,98,30,84,51,99,51,68,87,75,61,61,61], [m[0],m[1],m[2]], diagonal: true)
            for (x,y,s) in [(25,14,4),(137,76,5),(29,91,3),(124,11,3),(64,16,5),(102,96,4)] {
                let x = CGFloat(x), y = CGFloat(y), s = CGFloat(s)
                facet([x,y-s*1.5,x+s/3,y-s/3,x+s,y,x+s/3,y+s/3,x,y+s*1.5,x-s/3,y+s/3,x-s,y,x-s/3,y-s/3], [.white,m[0]])
            }
        }.shadow(color: .black.opacity(0.35), radius: 5, y: 5).accessibilityHidden(true)
    }
}
