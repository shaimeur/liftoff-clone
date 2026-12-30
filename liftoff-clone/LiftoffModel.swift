import Foundation
import Observation

struct Exercise: Identifiable, Codable, Equatable {
    var id: String { name }
    let name: String
    let muscle: String

    static let bench = Exercise(name: "Barbell Bench Press", muscle: "Chest")
    static let overhead = Exercise(name: "Overhead Press", muscle: "Shoulders")
    static let pushdown = Exercise(name: "Triceps Pushdown", muscle: "Arms")
    static let row = Exercise(name: "Dumbbell Row", muscle: "Back")
    static let pulldown = Exercise(name: "Lat Pulldown", muscle: "Back")
    static let curl = Exercise(name: "Dumbbell Curl", muscle: "Arms")
    static let squat = Exercise(name: "Barbell Back Squat", muscle: "Legs")
    static let hinge = Exercise(name: "Romanian Deadlift", muscle: "Legs")
    static let calves = Exercise(name: "Calf Raise", muscle: "Legs")

    static let library = [
        bench, overhead, pushdown, row, pulldown, curl, squat, hinge, calves,
        Exercise(name: "Incline Dumbbell Press", muscle: "Chest"),
        Exercise(name: "Chest Fly", muscle: "Chest"),
        Exercise(name: "Push-Up", muscle: "Chest"),
        Exercise(name: "Conventional Deadlift", muscle: "Back"),
        Exercise(name: "Weighted Pull-Up", muscle: "Back"),
        Exercise(name: "Seated Cable Row", muscle: "Back"),
        Exercise(name: "Lateral Raise", muscle: "Shoulders"),
        Exercise(name: "Face Pull", muscle: "Shoulders"),
        Exercise(name: "Hammer Curl", muscle: "Arms"),
        Exercise(name: "Triceps Extension", muscle: "Arms"),
        Exercise(name: "Leg Press", muscle: "Legs"),
        Exercise(name: "Leg Curl", muscle: "Legs"),
        Exercise(name: "Hip Thrust", muscle: "Legs"),
        Exercise(name: "Hanging Knee Raise", muscle: "Core"),
        Exercise(name: "Cable Crunch", muscle: "Core")
    ].sorted { $0.name < $1.name }
}

enum Routine: String, CaseIterable, Identifiable {
    case push = "Push Day", pull = "Pull Day", legs = "Leg Day", full = "Full Body", custom = "Custom Workout"
    var id: String { rawValue }
    var exercises: [Exercise] {
        switch self {
        case .push: [.bench, .overhead, .pushdown]
        case .pull: [.pulldown, .row, .curl]
        case .legs: [.squat, .hinge, .calves]
        case .full: [.squat, .bench, .row, .hinge]
        case .custom: []
        }
    }
}

struct WorkoutSet: Identifiable, Codable, Equatable {
    var id = UUID()
    var weight = 0.0
    var reps = 8
    var completed = false
    var valid: Bool { (0...9999).contains(weight) && (1...999).contains(reps) }
    var logged: Bool { completed && valid }
    var fresh: Self { WorkoutSet(weight: weight, reps: reps) }

    // Epley estimate for low-rep sets with an external load.
    var estimatedMax: Double? {
        guard logged, reps <= 10, weight > 0 else { return nil }
        return reps == 1 ? weight : weight * (1 + Double(reps) / 30)
    }
}

struct WorkoutExercise: Identifiable, Codable, Equatable {
    var id = UUID()
    let exercise: Exercise
    var sets: [WorkoutSet]
    var logged: [WorkoutSet] { sets.filter(\.logged) }
    var volume: Double { logged.reduce(0) { $0 + $1.weight * Double($1.reps) } }
}

struct Workout: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var started = Date()
    var ended: Date?
    var exercises: [WorkoutExercise] = []
    var restEnd: Date?
    var completedSets: Int { exercises.reduce(0) { $0 + $1.logged.count } }
    var volume: Double { exercises.reduce(0) { $0 + $1.volume } }
    var setCount: String { completedSets == 1 ? "1 set" : "\(completedSets) sets" }
    var xp: Int { completedSets * 20 }
    var date: Date { ended ?? started }
    var duration: String {
        let seconds = max(0, Int(date.timeIntervalSince(started)))
        return seconds < 60 ? "\(seconds) sec" : "\(seconds / 60) min"
    }

    func repeated() -> Workout {
        Workout(name: name, exercises: exercises.compactMap { entry in
            guard !entry.logged.isEmpty else { return nil }
            return WorkoutExercise(exercise: entry.exercise, sets: entry.logged.map(\.fresh))
        })
    }
}

struct Rank: Identifiable, Equatable {
    let name: String
    let xp: Int
    var id: Int { xp }
    static let ladder = [
        Rank(name: "Gold III", xp: 500), Rank(name: "Gold II", xp: 1200),
        Rank(name: "Gold I", xp: 3000), Rank(name: "Platinum", xp: 5000),
        Rank(name: "Diamond", xp: 8000), Rank(name: "Master", xp: 12000),
        Rank(name: "Champion", xp: 20000)
    ]
    static func current(_ xp: Int) -> Rank { ladder.last { $0.xp <= xp } ?? ladder[0] }
    static func next(_ xp: Int) -> Rank? { ladder.first { $0.xp > xp } }
}

struct TrainingWeek {
    let dates: [Date]
    let workouts: [Workout]
    let trainingDays: Set<Date>
    var sets: Int { workouts.reduce(0) { $0 + $1.completedSets } }
    var volume: Double { workouts.reduce(0) { $0 + $1.volume } }

    init(history: [Workout], today: Date = .now, calendar: Calendar = .current) {
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? calendar.startOfDay(for: today)
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        dates = days
        workouts = history.filter { days.contains(calendar.startOfDay(for: $0.date)) }
        trainingDays = Set(workouts.map { calendar.startOfDay(for: $0.date) })
    }
}

@MainActor @Observable
final class LiftoffStore {
    private(set) var history: [Workout] = []
    var active: Workout?
    var storageError: String?
    private let file: URL
    private let legacyKey = "liftoff.workouts.v1"
    private let defaults: UserDefaults
    private var unreadable = false

    init(file: URL = URL.applicationSupportDirectory.appending(path: "workouts.json"),
         defaults: UserDefaults = .standard) {
        self.file = file
        self.defaults = defaults
        do {
            let data: Data
            if FileManager.default.fileExists(atPath: file.path) {
                data = try Data(contentsOf: file)
            } else if let legacy = defaults.data(forKey: legacyKey) {
                data = legacy
            } else { return }
            let saved = try JSONDecoder().decode(SavedWorkouts.self, from: data)
            history = saved.history
            active = saved.active
        } catch {
            unreadable = true
            storageError = "Saved workouts could not be read. Logging is paused to protect your data."
        }
    }

    var xp: Int { 500 + history.reduce(0) { $0 + $1.xp } }
    var totalVolume: Double { history.reduce(0) { $0 + $1.volume } }

    func entry(for exercise: Exercise) -> WorkoutExercise {
        let reps = defaults.string(forKey: "liftoff.goal") == "Max Strength" ? 5 : 8
        let count = defaults.string(forKey: "liftoff.experience") == "Advanced" ? 4 : 3
        let previous = history.lazy.flatMap(\.exercises).first { $0.exercise == exercise && !$0.logged.isEmpty }
        let sets = (0..<count).map { index in
            previous?.logged.dropFirst(index).first?.fresh ?? previous?.logged.last?.fresh ?? WorkoutSet(reps: reps)
        }
        return WorkoutExercise(exercise: exercise, sets: sets)
    }

    func start(_ routine: Routine, repeatWorkout: Workout? = nil) {
        guard active == nil else { return }
        active = repeatWorkout?.repeated() ?? Workout(name: routine.rawValue, exercises: routine.exercises.map(entry))
        if !save() { active = nil }
    }

    @discardableResult
    func save() -> Bool {
        guard !unreadable else {
            storageError = "Your workout file is unreadable. Logging is paused to protect your data."
            return false
        }
        do {
            let data = try JSONEncoder().encode(SavedWorkouts(history: history, active: active))
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
            defaults.removeObject(forKey: legacyKey)
            return true
        } catch {
            storageError = "Couldn’t save workouts. Check available storage and try again."
            return false
        }
    }

    func discard() -> Bool {
        let previous = active
        active = nil
        if save() { return true }
        active = previous
        return false
    }

    func finish() -> Workout? {
        guard var workout = active, workout.completedSets > 0 else { return nil }
        workout.ended = Date()
        workout.restEnd = nil
        workout.exercises = workout.exercises.compactMap { entry in
            var result = entry
            result.sets = entry.logged
            return result.sets.isEmpty ? nil : result
        }
        if workout.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            workout.name = Routine.custom.rawValue
        }
        history.insert(workout, at: 0)
        let previous = active
        active = nil
        guard save() else {
            history.removeFirst()
            active = previous
            return nil
        }
        return workout
    }

    func delete(_ workout: Workout) {
        guard let index = history.firstIndex(where: { $0.id == workout.id }) else { return }
        let removed = history.remove(at: index)
        if !save() { history.insert(removed, at: index) }
    }

    private struct SavedWorkouts: Codable {
        let history: [Workout]
        let active: Workout?
    }
}
