import SwiftUI
import Charts

struct RanksView: View {
    let xp: Int
    var body: some View {
        Text("Ranks").font(.largeTitle.bold())
        RankCard(xp: xp)
        Text("Rank ladder").font(.title2.bold())
        LiftCard {
            ForEach(Rank.ladder) { rank in
                let current = rank == Rank.current(xp)
                HStack(spacing: 12) {
                    RankEmblem(xp: rank.xp).frame(width: 48, height: 40).opacity(rank.xp <= xp ? 1 : 0.5)
                    Text(rank.name).font(.headline)
                    Spacer()
                    if current { Text("You").foregroundStyle(Lift.accent).bold() }
                    else if rank.xp < xp { Image(systemName: "checkmark.circle.fill").foregroundStyle(Lift.mint) }
                    else { Text("\(rank.xp.formatted()) XP").font(.subheadline).foregroundStyle(Lift.muted) }
                }
            }
        }
        Text("Start with 500 XP and earn 20 XP per completed set. Your rank reflects workouts saved on this device.")
            .font(.footnote).foregroundStyle(Lift.muted)
    }
}

struct SquadView: View {
    let week: TrainingWeek
    let latest: Workout?
    @AppStorage("liftoff.challenge") private var target = 30
    var body: some View {
        Text("Squad").font(.largeTitle.bold())
        LiftCard {
            Label("WEEKLY CHALLENGE", systemImage: "flag.checkered").font(.caption.bold()).foregroundStyle(Lift.accent)
            Text("\(week.sets) of \(target) sets").font(.largeTitle.bold())
            ProgressView(value: Double(min(target, week.sets)), total: Double(target))
            if week.sets >= target { Label("Goal reached", systemImage: "checkmark.seal.fill").foregroundStyle(Lift.mint) }
            Stepper("Weekly target  ·  \(target)", value: $target, in: 5...150, step: 5)
            Text("Your completed sets count automatically. Share the same goal with friends and compare totals in your group chat.")
                .font(.subheadline).foregroundStyle(Lift.muted)
            ShareLink(item: "Let’s each log \(target) sets this week! I’m at \(week.sets) sets on Liftoff. How many have you done?") {
                Label("Share challenge", systemImage: "square.and.arrow.up")
            }.buttonStyle(LiftButton())
        }
        if let latest {
            Text("Latest workout").font(.title2.bold())
            WorkoutSummaryView(workout: latest)
        }
    }
}

struct ProfileView: View {
    let store: LiftoffStore
    let edit: () -> Void
    let insights: () -> Void
    @AppStorage("liftoff.name") private var name = ""
    @AppStorage("liftoff.goal") private var goal = "Build Muscle"
    @AppStorage("liftoff.experience") private var experience = "Rookie"
    var body: some View {
        HStack {
            Text(name.isEmpty ? "Profile" : name).font(.largeTitle.bold())
            Spacer()
            Button(action: edit) { Image(systemName: "gearshape").font(.title2).frame(width: 44, height: 44) }
                .accessibilityLabel("Training setup")
        }
        LiftCard {
            Button(action: edit) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Training setup").font(.headline)
                        Text("\(goal) · \(experience)").font(.subheadline).foregroundStyle(Lift.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
            }
            Divider()
            HStack {
                Metric(title: "Workouts", value: "\(store.history.count)")
                Metric(title: "Total volume", value: "\(store.totalVolume.formatted()) kg")
            }
        }
        LiftCard {
            Text("Volume by day").font(.headline)
            if store.history.isEmpty {
                Text("Log your first workout to see your lifting volume.").foregroundStyle(Lift.muted)
            } else {
                Chart(store.history) { workout in
                    BarMark(x: .value("Day", workout.date, unit: .day), y: .value("Volume (kg)", workout.volume))
                        .foregroundStyle(Lift.gradient)
                }.frame(height: 170)
                Text("Total weight lifted in kg").font(.caption).foregroundStyle(Lift.muted)
            }
        }
        Button(action: insights) {
            LiftCard {
                HStack {
                    Label("Liftoff Pro", systemImage: "crown.fill").font(.title3.bold()).foregroundStyle(Lift.gold)
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                Text("Explore strength trends and muscle breakdowns.").font(.subheadline).foregroundStyle(Lift.muted)
            }
        }
    }
}
