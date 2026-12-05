import SwiftUI

struct ContentView: View {
    @AppStorage("liftoff.onboarded") private var onboarded = false
    @State private var store = LiftoffStore()
    @State private var tab = AppTab.home
    @State private var workoutPresented = false

    var body: some View {
        Group {
            if onboarded {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            switch tab {
                            case .home: DashboardView(store: store, start: startWorkout)
                            case .ranks: RanksView(xp: store.xp)
                            case .social: SocialView()
                            case .profile: ProfileView(store: store)
                            }
                        }.padding(16)
                    }
                    HStack {
                        tabButton(.home, icon: "house.fill")
                        tabButton(.ranks, icon: "medal.fill")
                        Button(action: startWorkout) {
                            Image(systemName: "dumbbell.fill")
                                .font(.title2).frame(width: 60, height: 56)
                                .background(LiftoffTheme.gradient, in: RoundedRectangle(cornerRadius: 18))
                        }.accessibilityLabel("Start or resume workout")
                        tabButton(.social, icon: "person.2.fill")
                        tabButton(.profile, icon: "person.crop.circle")
                    }.padding(.horizontal, 8).padding(.vertical, 10).background(LiftoffTheme.surface)
                }
            } else {
                OnboardingView { onboarded = true }
            }
        }
        .background(LiftoffTheme.ground)
        .foregroundStyle(.white)
        .tint(LiftoffTheme.cyan)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $workoutPresented) { WorkoutView(store: store) }
        .alert("Storage issue", isPresented: Binding(get: { store.storageError != nil }, set: { if !$0 { store.storageError = nil } })) {
            Button("OK") { store.storageError = nil }
        } message: { Text(store.storageError ?? "") }
    }

    private func startWorkout() {
        store.start()
        workoutPresented = true
    }

    private func tabButton(_ destination: AppTab, icon: String) -> some View {
        Button { tab = destination } label: {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.title3)
                Text(destination.rawValue).font(.caption2)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(tab == destination ? LiftoffTheme.cyan : .gray)
        }
        .accessibilityAddTraits(tab == destination ? .isSelected : [])
    }
}

enum AppTab: String {
    case home = "Home", ranks = "Ranks", social = "Social", profile = "Profile"
}

struct DashboardView: View {
    let store: LiftoffStore
    let start: () -> Void
    @AppStorage("liftoff.name") private var name = ""

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("READY TO LIFT").font(.caption.weight(.semibold)).foregroundStyle(LiftoffTheme.cyan)
                Text(name.isEmpty ? "Welcome, lifter" : name).font(.largeTitle.bold())
            }
            Spacer()
            Image(systemName: "bolt.circle.fill").font(.largeTitle).foregroundStyle(LiftoffTheme.violet)
        }
        RankCard(xp: store.xp)
        Button(action: start) {
            Label(store.active == nil ? "Start Push Day Workout" : "Resume Workout", systemImage: "play.fill")
        }.buttonStyle(LiftButton())
        LiftCard {
            HStack {
                Metric(title: "Workouts", value: "\(store.history.count)")
                Metric(title: "Total volume", value: "\(store.totalVolume.formatted()) kg")
            }
        }
        Text("Recent workouts").font(.title2.bold())
        if store.history.isEmpty {
            LiftCard {
                Image(systemName: "dumbbell").font(.largeTitle).foregroundStyle(LiftoffTheme.cyan)
                Text("Your first rep starts the story.").font(.headline)
                Text("Finish a workout to see your history and earned XP here.").foregroundStyle(.secondary)
            }
        }
        ForEach(store.history) { workout in
            LiftCard {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(workout.name).font(.headline)
                        Text(workout.started, style: .date).font(.caption).foregroundStyle(.secondary)
                        Text("\(workout.completedSets) sets · \(workout.volume.formatted()) kg").font(.subheadline)
                    }
                    Spacer()
                    Text("+\(workout.xp) XP").font(.headline).foregroundStyle(LiftoffTheme.cyan)
                }
            }
        }
    }
}

#Preview { ContentView() }
