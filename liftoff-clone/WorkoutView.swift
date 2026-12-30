import SwiftUI

struct WorkoutView: View {
    @Bindable var store: LiftoffStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("liftoff.rest") private var rest = 90
    @State private var libraryPresented = false
    @State private var summary: Workout?
    @State private var confirmingDiscard = false
    @State private var confirmingFinish = false

    var body: some View {
        NavigationStack {
            Group {
                if let summary {
                    ScrollView {
                        VStack(spacing: 20) {
                            RankEmblem(xp: store.xp).frame(width: 154, height: 124)
                            Text("+\(summary.xp) XP").font(.largeTitle.bold()).foregroundStyle(Lift.gold)
                            Button("Done") { dismiss() }.buttonStyle(LiftButton())
                            WorkoutSummaryView(workout: summary)
                        }.padding(18)
                    }
                } else if let current = store.active {
                    // The outgoing logger can still read its bindings while SwiftUI presents the summary.
                    logger(Binding(get: { store.active ?? current }, set: { value in
                        if store.active?.id == current.id { store.active = value }
                    }))
                }
            }
            .background(Lift.ground)
            .navigationTitle(summary == nil ? "Training" : "Workout complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if summary == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Minimize") { if store.save() { dismiss() } }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Finish") { confirmingFinish = true }
                            .disabled(store.active?.completedSets == 0)
                            .confirmationDialog("Save completed sets?", isPresented: $confirmingFinish, titleVisibility: .visible) {
                                Button("Finish workout") { summary = store.finish() }
                            } message: { Text("Only checked sets will be saved.") }
                    }
                }
            }
            .sheet(isPresented: $libraryPresented) {
                ExerciseLibraryView { exercise in
                    let entry = store.entry(for: exercise)
                    store.active?.exercises.append(entry)
                }
            }
            .alert("Storage issue", isPresented: Binding(get: { store.storageError != nil },
                                                       set: { if !$0 { store.storageError = nil } })) {
                Button("Retry") { store.storageError = nil; store.save() }
                Button("OK", role: .cancel) { store.storageError = nil }
            } message: { Text(store.storageError ?? "") }
        }
        .tint(Lift.accent)
        .onChange(of: store.active) { _, workout in
            if workout != nil { store.save() }
        }
        .interactiveDismissDisabled(store.storageError != nil)
    }

    private func logger(_ workout: Binding<Workout>) -> some View {
        VStack(spacing: 0) {
            HStack {
                Label { Text(workout.wrappedValue.started, style: .timer) } icon: { Image(systemName: "timer") }
                Spacer()
                Text("\(workout.wrappedValue.setCount)  ·  \(workout.wrappedValue.volume.formatted()) kg")
            }.monospacedDigit().font(.subheadline.bold()).foregroundStyle(Lift.accent).padding()
            ScrollView {
                VStack(spacing: 16) {
                    TextField("Workout name", text: workout.name).font(.title.bold()).accessibilityLabel("Workout name")
                    if workout.wrappedValue.exercises.isEmpty {
                        ContentUnavailableView("Choose your first lift", systemImage: "dumbbell",
                                               description: Text("Add exercises to build your workout."))
                    } else {
                        Text("Enter the load in kg, or 0 for bodyweight. Check each set when you finish it.")
                            .foregroundStyle(Lift.muted).font(.footnote)
                    }
                    ForEach(workout.exercises) { exercise in
                        let id = exercise.wrappedValue.id
                        ExerciseLoggingCard(entry: exercise) { done in
                            workout.wrappedValue.restEnd = done && rest > 0 ? Date().addingTimeInterval(Double(rest)) : nil
                        } remove: {
                            workout.wrappedValue.exercises.removeAll { $0.id == id }
                        }
                    }
                    Button { libraryPresented = true } label: {
                        Label("Add exercise", systemImage: "plus").frame(maxWidth: .infinity)
                    }.buttonStyle(LiftButton())
                    Button("Discard workout", role: .destructive) { confirmingDiscard = true }
                        .frame(minHeight: 44)
                        .confirmationDialog("Discard this session and all its sets?", isPresented: $confirmingDiscard,
                                            titleVisibility: .visible) {
                            Button("Discard", role: .destructive) { if store.discard() { dismiss() } }
                        }
                }.padding(.horizontal, 16).padding(.bottom, 16)
            }.scrollDismissesKeyboard(.interactively)
            if let end = workout.wrappedValue.restEnd {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    if end > context.date {
                        HStack {
                            Label { Text(end, style: .timer).monospacedDigit() } icon: { Image(systemName: "timer") }
                            Spacer()
                            Button("−15s") { workout.wrappedValue.restEnd = end.addingTimeInterval(-15) }
                            Button("+15s") { workout.wrappedValue.restEnd = end.addingTimeInterval(15) }
                            Button("Skip") { workout.wrappedValue.restEnd = nil }
                        }.buttonStyle(.bordered).padding(12).background(Lift.surface)
                    }
                }
            }
        }
    }
}

private struct ExerciseLoggingCard: View {
    @Binding var entry: WorkoutExercise
    let completed: (Bool) -> Void
    let remove: () -> Void
    @State private var confirmingRemoval = false

    var body: some View {
        LiftCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.exercise.name).font(.headline)
                    Text(entry.exercise.muscle).font(.caption).foregroundStyle(Lift.muted)
                }
                Spacer()
                Button { confirmingRemoval = true } label: {
                    Image(systemName: "trash").frame(width: 40, height: 40)
                }.accessibilityLabel("Remove exercise")
                    .confirmationDialog("Remove \(entry.exercise.name) and its sets?", isPresented: $confirmingRemoval,
                                        titleVisibility: .visible) {
                        Button("Remove", role: .destructive, action: remove)
                    }
            }
            HStack {
                Text("SET").frame(width: 32)
                Text("KG").frame(maxWidth: .infinity)
                Text("REPS").frame(maxWidth: .infinity)
                Text("DONE").frame(width: 44)
            }.font(.caption2.bold()).foregroundStyle(Lift.muted)
            ForEach($entry.sets) { $set in
                let number = (entry.sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1
                SetRow(set: $set, number: number, completed: completed)
            }
            HStack {
                Button {
                    let previous = entry.sets.last(where: \.valid)
                    entry.sets.append(previous?.fresh ?? WorkoutSet())
                } label: { Label("Add set", systemImage: "plus") }
                Spacer()
                if entry.sets.count > 1 && entry.sets.last?.logged == false {
                    Button("Remove last") { entry.sets.removeLast() }.foregroundStyle(Lift.muted)
                }
            }.font(.subheadline.bold()).frame(minHeight: 36)
        }
    }
}

private struct SetRow: View {
    @Binding var set: WorkoutSet
    let number: Int
    let completed: (Bool) -> Void
    @State private var weight: String?
    @State private var reps: String?

    var body: some View {
        VStack {
            HStack {
                Text("\(number)").frame(width: 32).foregroundStyle(Lift.muted)
                TextField("kg", text: Binding(get: {
                    weight ?? (set.weight >= 0 ? set.weight.formatted(.number.grouping(.never)) : "")
                }, set: { text in
                    weight = text
                    let value = Double(text.replacingOccurrences(of: ",", with: ".")) ?? -1
                    set.weight = (0...9999).contains(value) ? value : -1
                })).keyboardType(.decimalPad).accessibilityLabel("Weight in kilograms")
                    .disabled(set.logged).frame(maxWidth: .infinity, minHeight: 44)
                    .background(Lift.elevated, in: RoundedRectangle(cornerRadius: 10))
                TextField("reps", text: Binding(get: {
                    reps ?? (set.reps > 0 ? String(set.reps) : "")
                }, set: { text in
                    reps = text
                    set.reps = Int(text) ?? 0
                })).keyboardType(.numberPad).accessibilityLabel("Repetitions")
                    .disabled(set.logged).frame(maxWidth: .infinity, minHeight: 44)
                    .background(Lift.elevated, in: RoundedRectangle(cornerRadius: 10))
                Button {
                    set.completed = !set.logged
                    completed(set.logged)
                } label: {
                    Image(systemName: set.logged ? "checkmark.circle.fill" : "circle")
                        .font(.title).foregroundStyle(set.logged ? Lift.mint : Lift.muted)
                        .frame(width: 44, height: 44)
                }.disabled(!set.valid).accessibilityLabel(set.logged ? "Undo set" : "Complete set")
            }.multilineTextAlignment(.center).monospacedDigit()
            if !set.valid {
                Text("Use 0–9,999 kg and 1–999 reps.").font(.caption).foregroundStyle(Lift.gold)
            }
        }
    }
}

private struct ExerciseLibraryView: View {
    let add: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var muscle = "All"
    private var results: [Exercise] {
        Exercise.library.filter {
            (muscle == "All" || $0.muscle == muscle) &&
            (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Muscle group", selection: $muscle) {
                    ForEach(["All"] + Set(Exercise.library.map(\.muscle)).sorted(), id: \.self) { Text($0) }
                }
                ForEach(results) { exercise in
                    Button {
                        add(exercise)
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(exercise.name).foregroundStyle(.white)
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
            .navigationTitle("Exercises")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct WorkoutDetail: View {
    let workout: Workout
    let canRepeat: Bool
    let repeatWorkout: () -> Void
    let delete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    WorkoutSummaryView(workout: workout)
                    if canRepeat { Button("Repeat workout", action: repeatWorkout).buttonStyle(LiftButton()) }
                    Button("Delete workout", role: .destructive) { confirmingDelete = true }
                        .confirmationDialog("Delete this workout and its \(workout.xp) XP?", isPresented: $confirmingDelete,
                                            titleVisibility: .visible) {
                            Button("Delete workout", role: .destructive, action: delete)
                        }
                }.padding(18)
            }.background(Lift.ground).navigationTitle("Session details")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { dismiss() } }
        }
    }
}

struct WorkoutSummaryView: View {
    let workout: Workout
    var body: some View {
        LiftCard {
            Text(workout.name).font(.title2.bold())
            Text(workout.date, style: .date).foregroundStyle(Lift.muted)
            HStack {
                Metric(title: "Volume", value: "\(workout.volume.formatted()) kg")
                Metric(title: "Sets", value: "\(workout.completedSets)")
                Metric(title: "Duration", value: workout.duration)
            }
        }
        ShareLink(item: workout.shareText) {
            Label("Share workout", systemImage: "square.and.arrow.up")
        }
        ForEach(workout.exercises.filter { !$0.logged.isEmpty }) { exercise in
            LiftCard {
                Text(exercise.exercise.name).font(.headline)
                ForEach(exercise.logged) { set in
                    Text("\(set.weight.formatted()) kg × \(set.reps) reps").foregroundStyle(Lift.muted)
                }
            }
        }
    }
}

extension Workout {
    var shareText: String {
        "\(name) on Liftoff · \(setCount) · \(volume.formatted()) kg lifted · +\(xp) XP"
    }
}
