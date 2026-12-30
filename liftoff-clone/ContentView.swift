import SwiftUI

enum AppTab: String {
    case home = "Home", ranks = "Ranks", squad = "Squad", profile = "Profile"
}

private enum Sheet: String, Identifiable {
    case settings, pro, workout, picker
    var id: String { rawValue }
}

struct ContentView: View {
    @State private var store: LiftoffStore = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            return LiftoffStore(file: URL.temporaryDirectory.appending(path: UUID().uuidString), defaults: UserDefaults(suiteName: "liftoff.tests")!)
        }
        #endif
        return LiftoffStore()
    }()
    @State private var pro = ProStore()
    @State private var tab = AppTab.home
    @State private var sheet: Sheet?
    @State private var detail: Workout?
    @Environment(\.scenePhase) private var phase
    @State private var today = Date()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    switch tab {
                    case .home:
                        HStack {
                            Brand()
                            Spacer()
                            Button { sheet = .pro } label: {
                                Label("PRO", systemImage: "crown.fill")
                                    .font(.caption.bold()).foregroundStyle(Lift.gold)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(Lift.gold.opacity(0.10), in: Capsule())
                                    .overlay(Capsule().strokeBorder(Lift.gold.opacity(0.3)))
                            }.frame(minHeight: 44).accessibilityLabel("Liftoff Pro")
                        }
                        Button { tab = .ranks } label: { RankCard(xp: store.xp) }.buttonStyle(.plain)
                        WeekView(week: week) { sheet = .settings }
                        if let active = store.active {
                            Button { sheet = .workout } label: {
                                Label("Resume \(active.name)", systemImage: "play.fill")
                            }.buttonStyle(LiftButton())
                        } else {
                            RoutinesView(start: start)
                        }
                        HistoryView(history: store.history) { detail = $0 }
                    case .ranks:
                        RanksView(xp: store.xp)
                    case .squad:
                        SquadView(week: week, latest: store.history.first)
                    case .profile:
                        ProfileView(store: store, edit: { sheet = .settings }, insights: { sheet = .pro })
                        HistoryView(history: store.history) { detail = $0 }
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 22)
                .frame(maxWidth: 640).frame(maxWidth: .infinity)
            }.id(tab)
            HStack {
                tabButton(.home, icon: "house")
                tabButton(.ranks, icon: "trophy")
                Button { sheet = store.active == nil ? .picker : .workout } label: {
                    Image(systemName: store.active == nil ? "plus" : "play.fill")
                        .font(.system(size: 23, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 54, height: 54).background(Lift.gradient, in: Circle())
                        .shadow(color: Lift.violet.opacity(0.35), radius: 12, y: 3)
                }.accessibilityLabel(store.active == nil ? "Start workout" : "Resume workout")
                tabButton(.squad, icon: "person.2")
                tabButton(.profile, icon: "person")
            }
            .padding(.horizontal, 9).padding(.top, 9).padding(.bottom, 4)
            .background(Color(hex: 0x14131B)).overlay(alignment: .top) { Divider() }
        }
        .background(Lift.ground)
        .tint(Lift.accent)
        .preferredColorScheme(.dark)
        .sheet(item: $sheet) { item in
            switch item {
            case .settings: TrainingSettings()
            case .pro: ProView(pro: pro, history: store.history)
            case .workout: WorkoutView(store: store)
            case .picker:
                ScrollView { RoutinesView(inPicker: true, start: start).padding(22).padding(.top, 12) }
                    .background(Lift.ground).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
            }
        }
        .sheet(item: $detail) { workout in
            WorkoutDetail(workout: workout, canRepeat: store.active == nil) {
                detail = nil
                store.start(.custom, repeatWorkout: workout)
                if store.active != nil { sheet = .workout }
            } delete: {
                detail = nil
                store.delete(workout)
            }
        }
        .alert("Storage issue", isPresented: Binding(get: { store.storageError != nil && sheet == nil },
                                                    set: { if !$0 { store.storageError = nil } })) {
            Button("OK") { store.storageError = nil }
        } message: { Text(store.storageError ?? "") }
        .task { await pro.observePurchases() }
        .onChange(of: phase) { _, newPhase in
            if newPhase == .active {
                today = .now
                Task { await pro.refresh() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = .now }
    }

    private var week: TrainingWeek { TrainingWeek(history: store.history, today: today) }

    private func start(_ routine: Routine) {
        store.start(routine)
        sheet = store.active == nil ? nil : .workout
    }

    private func tabButton(_ destination: AppTab, icon: String) -> some View {
        Button { tab = destination } label: {
            VStack(spacing: 5) {
                Image(systemName: icon + (tab == destination ? ".fill" : "")).font(.title3)
                Text(destination.rawValue).font(.caption2.weight(.semibold))
            }.frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle()).foregroundStyle(tab == destination ? Lift.accent : Lift.muted)
        }.accessibilityAddTraits(tab == destination ? .isSelected : [])
    }
}

struct WeekView: View {
    let week: TrainingWeek
    let edit: () -> Void
    @AppStorage("liftoff.weeklyGoal") private var goal = 3

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("This week").font(.title3.bold())
                Spacer()
                Button(action: edit) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill").foregroundStyle(Color(hex: 0xFFA85B))
                        Text("\(week.trainingDays.count)/\(goal) days")
                        Image(systemName: "chevron.right").font(.caption2)
                    }.font(.subheadline.weight(.semibold)).foregroundStyle(Lift.muted)
                }.accessibilityLabel("Weekly goal, \(week.trainingDays.count) of \(goal) days. Edit training setup")
            }
            HStack(spacing: 2) {
                ForEach(week.dates, id: \.self) { date in
                    let today = Calendar.current.isDateInToday(date)
                    let trained = week.trainingDays.contains(date)
                    VStack(spacing: 8) {
                        Text(date, format: .dateTime.weekday(.abbreviated))
                            .font(.caption2.weight(.medium)).foregroundStyle(today ? Lift.accent : Lift.muted)
                        Group {
                            if trained { Image(systemName: "checkmark") }
                            else { Text(date, format: .dateTime.day()) }
                        }.font(.subheadline.bold())
                            .frame(width: 36, height: 36)
                            .background(trained ? Lift.mint : today ? Lift.violet : Lift.elevated, in: Circle())
                            .foregroundStyle(trained ? Lift.ground : .white)
                    }.frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(date.formatted(date: .abbreviated, time: .omitted)), \(trained ? "trained" : "no workout")")
                }
            }
        }
        .padding(16)
        .background(Lift.surface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Lift.outline))
    }
}

extension Routine {
    var tint: Color {
        switch self {
        case .push: Lift.accent
        case .pull: Lift.mint
        case .legs: Color(hex: 0xFFAB73)
        case .full: Color(hex: 0x7EC8FF)
        case .custom: Lift.muted
        }
    }
    var icon: String {
        switch self {
        case .push: "dumbbell.fill"
        case .pull: "figure.strengthtraining.traditional"
        case .legs: "figure.strengthtraining.functional"
        case .full: "figure.cross.training"
        case .custom: "plus"
        }
    }
    var focus: String {
        switch self {
        case .push: "Chest, shoulders & triceps"
        case .pull: "Back & biceps"
        case .legs: "Quads, glutes & calves"
        case .full: "Upper & lower body"
        case .custom: "Pick your own exercises"
        }
    }
}

struct RoutinesView: View {
    var inPicker = false
    let start: (Routine) -> Void
    var body: some View {
        VStack(spacing: 11) {
            HStack {
                Text("Start a workout").font(.title2.bold())
                Spacer()
                Button { start(.custom) } label: {
                    Label("Custom", systemImage: "plus").font(.subheadline.bold())
                        .frame(minHeight: 40)
                }.accessibilityIdentifier(inPicker ? "picker.custom" : "home.custom")
            }.padding(.bottom, 3)
            ForEach(Routine.allCases.filter { $0 != .custom }) { routine in
                Button { start(routine) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: routine.icon).font(.system(size: 24, weight: .semibold))
                            .frame(width: 48, height: 48).foregroundStyle(routine.tint)
                            .background(routine.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 5) {
                            Text(routine.rawValue).font(.headline)
                            Text(routine.focus).font(.caption).foregroundStyle(Lift.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "play.fill").font(.caption.bold())
                            .frame(width: 34, height: 34).background(Lift.elevated, in: Circle())
                    }.padding(14)
                    .background(Lift.surface, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Lift.outline))
                }.buttonStyle(.plain).accessibilityLabel("Start \(routine.rawValue)")
            }
        }
    }
}

struct HistoryView: View {
    let history: [Workout]
    let select: (Workout) -> Void
    var body: some View {
        Text("Workout history").font(.title2.bold())
        if history.isEmpty {
            Text("Finish a workout to see your sets and repeat the session here.")
                .font(.subheadline).foregroundStyle(Lift.muted)
        }
        ForEach(history) { workout in
            Button { select(workout) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(workout.name).font(.headline)
                        Text("\(workout.date.formatted(date: .abbreviated, time: .omitted)) · \(workout.setCount) · \(workout.volume.formatted()) kg")
                            .font(.caption).foregroundStyle(Lift.muted)
                    }
                    Spacer()
                    Text("+\(workout.xp) XP").font(.subheadline.bold()).foregroundStyle(Lift.accent)
                    Image(systemName: "chevron.right").font(.caption2).foregroundStyle(Lift.muted)
                }.padding(.vertical, 4).contentShape(Rectangle())
            }.buttonStyle(.plain)
        }
    }
}

#Preview { ContentView() }
