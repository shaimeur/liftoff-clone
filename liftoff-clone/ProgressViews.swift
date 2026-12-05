import SwiftUI
import Charts

struct RanksView: View {
    let xp: Int
    private let tiers = ["Bronze", "Silver", "Gold", "Platinum", "Diamond", "Master", "Champion"]
    var body: some View {
        Text("Ranks & Leaderboards").font(.largeTitle.bold())
        RankCard(xp: xp)
        Text("The climb").font(.title2.bold())
        LiftCard {
            ForEach(tiers, id: \.self) { tier in
                HStack {
                    Image(systemName: "shield.fill").foregroundStyle(tier == "Gold" ? .yellow : LiftoffTheme.violet)
                    Text(tier).font(.headline)
                    Spacer()
                    if tier == "Gold" { Text("Starting tier").font(.caption).foregroundStyle(.secondary) }
                }.frame(minHeight: 44)
            }
        }
        LiftCard {
            Label("Leaderboards coming soon", systemImage: "person.3.fill").font(.headline)
            Text("Friends, gym, and global rankings need an online account and verified scoring. Your local workouts are ready to track now.")
                .foregroundStyle(.secondary)
        }
    }
}

struct SocialView: View {
    var body: some View {
        Text("Squad Feed").font(.caption.bold()).foregroundStyle(LiftoffTheme.cyan)
        Text("Stronger together.").font(.largeTitle.bold())
        LiftCard {
            Label("SOCIAL PREVIEW", systemImage: "sparkles").font(.caption).foregroundStyle(LiftoffTheme.cyan)
            Text("Weekend 30k\nVolume Duel").font(.title.bold())
            Text("Challenge your squad to lift 30,000 kg over a weekend.").foregroundStyle(.secondary)
            ProgressView(value: 0.83).tint(LiftoffTheme.violet)
            Text("Example challenge · 24,800 / 30,000 kg").font(.caption).foregroundStyle(.secondary)
        }
        LiftCard {
            Label("Your squad is up next", systemImage: "person.2.circle.fill").font(.headline)
            Text("Invites, shared PRs, reactions, and private challenges will be available once the social service is connected.")
                .foregroundStyle(.secondary)
        }
    }
}

struct ProfileView: View {
    let store: LiftoffStore
    @AppStorage("liftoff.name") private var name = ""
    @AppStorage("liftoff.goal") private var goal = "Build Muscle"
    @State private var proPresented = false

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "person.crop.circle.fill").font(.system(size: 64)).foregroundStyle(LiftoffTheme.gradient)
            VStack(alignment: .leading, spacing: 8) {
                Text(name.isEmpty ? "Your profile" : name).font(.title.bold())
                Text(goal).foregroundStyle(LiftoffTheme.cyan)
            }
        }
        LiftCard {
            TextField("Your name", text: $name).textContentType(.givenName).frame(minHeight: 48)
            HStack {
                Metric(title: "Workouts", value: "\(store.history.count)")
                Metric(title: "Lifted", value: "\(store.totalVolume.formatted()) kg")
            }
        }
        Text("Volume progression").font(.title2.bold())
        LiftCard {
            if store.history.isEmpty {
                Text("Your progress starts with your first workout.").foregroundStyle(.secondary)
            } else {
                Chart(store.history) { workout in
                    BarMark(x: .value("Date", workout.started), y: .value("Volume (kg)", workout.volume))
                        .foregroundStyle(LiftoffTheme.gradient)
                }.frame(height: 180)
                .accessibilityLabel("Workout volume in kilograms over time")
            }
        }
        LiftCard {
            Label("Liftoff Pro", systemImage: "crown.fill").font(.title2.bold())
            Text("More insight. More ways to climb.").foregroundStyle(.secondary)
            Button("Explore Pro") { proPresented = true }.buttonStyle(LiftButton())
        }
        Text("Workouts are saved on this device. Cloud sync is not connected.")
            .font(.footnote).foregroundStyle(.secondary)
            .sheet(isPresented: $proPresented) { ProView() }
    }
}

struct ProView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Image(systemName: "crown.fill").font(.system(size: 70)).foregroundStyle(LiftoffTheme.gradient)
                    Text("Climb faster\nwith Liftoff Pro").font(.largeTitle.bold())
                    Text("Planned Pro features").foregroundStyle(LiftoffTheme.cyan)
                    LiftCard {
                        Label("Per-muscle rank breakdown", systemImage: "checkmark.circle.fill")
                        Label("Full strength and 1RM history", systemImage: "checkmark.circle.fill")
                        Label("Custom squad challenges", systemImage: "checkmark.circle.fill")
                    }
                    Text("Subscriptions are not available in this build. Pricing and a free trial will appear here after StoreKit products are configured.")
                        .foregroundStyle(.secondary)
                }.padding(24)
            }
            .background(LiftoffTheme.ground)
            .toolbar { Button("Done") { dismiss() } }
        }.preferredColorScheme(.dark)
    }
}
