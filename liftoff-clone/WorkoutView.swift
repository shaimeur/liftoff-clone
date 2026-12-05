import SwiftUI

struct WorkoutView: View {
    @Bindable var store: LiftoffStore
    @Environment(\.dismiss) private var dismiss
    @State private var libraryPresented = false
    @State private var summary: Workout?
    @State private var restEnd: Date?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let summary {
                        WorkoutSummaryView(workout: summary)
                        Button("Back to Dashboard") { dismiss() }.buttonStyle(LiftButton())
                    } else if let active = store.active {
                        HStack {
                            Label { Text(active.started, style: .timer).monospacedDigit() } icon: { Image(systemName: "timer") }
                            Spacer()
                            Text("\(active.volume.formatted()) kg").monospacedDigit()
                        }.foregroundStyle(LiftoffTheme.cyan)
                        if let restEnd {
                            TimelineView(.periodic(from: .now, by: 1)) { context in
                                if restEnd > context.date {
                                    LiftCard {
                                        HStack {
                                            Label("Rest", systemImage: "timer")
                                            Spacer()
                                            Text(restEnd, style: .timer).font(.title.bold()).monospacedDigit()
                                        }
                                        HStack {
                                            Button("−15s") { self.restEnd = restEnd.addingTimeInterval(-15) }
                                            Spacer()
                                            Button("+15s") { self.restEnd = restEnd.addingTimeInterval(15) }
                                            Spacer()
                                            Button("Skip") { self.restEnd = nil }
                                        }.frame(minHeight: 48)
                                    }
                                }
                            }
                        }
                        if let exercises = Binding($store.active)?.exercises {
                            ForEach(exercises) { exercise in
                                ExerciseLoggingCard(workoutExercise: exercise) {
                                    restEnd = Date().addingTimeInterval(90)
                                    store.save()
                                }
                            }
                        }
                        Button { libraryPresented = true } label: {
                            Label("Add Exercise", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, minHeight: 52)
                        }
                        Button("Finish Workout") { summary = store.finish() }
                            .buttonStyle(LiftButton())
                            .disabled(active.completedSets == 0)
                        if active.completedSets == 0 {
                            Text("Complete at least one set to finish.").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }.padding(16)
            }
            .background(LiftoffTheme.ground)
            .navigationTitle(summary == nil ? "Push Day" : "Workout complete")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(summary == nil ? "Minimize" : "Done") { store.save(); dismiss() }
                }
            }
            .sheet(isPresented: $libraryPresented) {
                ExerciseLibraryView { exercise in
                    store.active?.exercises.append(WorkoutExercise(exercise: exercise))
                    store.save()
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(LiftoffTheme.cyan)
        .onChange(of: store.active) { _, _ in store.save() }
    }
}

struct ExerciseLoggingCard: View {
    @Binding var workoutExercise: WorkoutExercise
    let completed: () -> Void

    var body: some View {
        LiftCard {
            Text(workoutExercise.exercise.name).font(.headline)
            Text(workoutExercise.exercise.muscle).font(.caption).foregroundStyle(.secondary)
            ForEach($workoutExercise.sets) { $set in
                HStack(spacing: 12) {
                    VStack(alignment: .leading) {
                        Text("KG").font(.caption2).foregroundStyle(.secondary)
                        TextField("Weight", value: $set.weight, format: .number)
                            #if os(iOS)
                            .keyboardType(.decimalPad)
                            #endif
                            .accessibilityLabel("Weight in kilograms")
                    }
                    VStack(alignment: .leading) {
                        Text("REPS").font(.caption2).foregroundStyle(.secondary)
                        TextField("Reps", value: $set.reps, format: .number)
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .accessibilityLabel("Repetitions")
                    }
                    Button {
                        set.completed.toggle()
                        if set.completed { completed() }
                    } label: {
                        Image(systemName: set.completed ? "checkmark.circle.fill" : "circle")
                            .font(.title).foregroundStyle(set.completed ? .green : .gray)
                            .frame(width: 48, height: 48)
                    }
                    .disabled(set.weight < 0 || !set.weight.isFinite || set.reps <= 0)
                    .accessibilityLabel(set.completed ? "Mark set incomplete" : "Complete set")
                }
                .padding(8)
                .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
            }
            Button { workoutExercise.sets.append(WorkoutSet()) } label: {
                Label("Add Set", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 48)
            }
        }
    }
}

struct ExerciseLibraryView: View {
    let add: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var muscle = "All"
    @State private var results = Exercise.library
    private let muscles = ["All", "Chest", "Back", "Legs", "Shoulders"]

    var body: some View {
        NavigationStack {
            List {
                Picker("Muscle group", selection: $muscle) {
                    ForEach(muscles, id: \.self) { Text($0) }
                }
                ForEach(results) { exercise in
                    Button {
                        add(exercise)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(exercise.name).foregroundStyle(.primary)
                                Text(exercise.muscle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                        }.frame(minHeight: 48)
                    }
                }
                if results.isEmpty { Text("No exercises match your search.").foregroundStyle(.secondary) }
            }
            .searchable(text: $search, prompt: "Find an exercise")
            .navigationTitle("Exercise Library")
            .toolbar { Button("Done") { dismiss() } }
            .onChange(of: search) { _, _ in filter() }
            .onChange(of: muscle) { _, _ in filter() }
        }
    }

    private func filter() {
        results = Exercise.library.filter {
            (muscle == "All" || $0.muscle == muscle) &&
            (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search))
        }
    }
}

struct WorkoutSummaryView: View {
    let workout: Workout
    var body: some View {
        Image(systemName: "checkmark.seal.fill").font(.system(size: 80)).foregroundStyle(LiftoffTheme.gradient).padding(.top, 24)
        Text("Push Day crushed.").font(.largeTitle.bold())
        Text("+\(workout.xp) XP EARNED").font(.title2.bold()).foregroundStyle(LiftoffTheme.cyan)
        LiftCard {
            Metric(title: "Volume", value: "\(workout.volume.formatted()) kg")
            Metric(title: "Completed sets", value: "\(workout.completedSets)")
            Metric(title: "Duration", value: "\(Int((workout.ended ?? workout.started).timeIntervalSince(workout.started) / 60)) min")
        }
        ShareLink(item: "Workout complete on Liftoff! \(workout.completedSets) sets, \(workout.volume.formatted()) kg lifted, +\(workout.xp) XP.") {
            Label("Share Workout", systemImage: "square.and.arrow.up").frame(minHeight: 48)
        }
    }
}
