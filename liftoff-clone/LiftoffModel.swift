import Foundation
import Observation

struct Exercise: Identifiable, Codable, Equatable {
    var id: String { name }
    let name: String
    let muscle: String

    static let library = [
        Exercise(name: "Barbell Bench Press", muscle: "Chest"),
        Exercise(name: "Barbell Back Squat", muscle: "Legs"),
        Exercise(name: "Conventional Deadlift", muscle: "Back"),
        Exercise(name: "Weighted Pull-Up", muscle: "Back"),
        Exercise(name: "Overhead Press", muscle: "Shoulders"),
        Exercise(name: "Incline Dumbbell Press", muscle: "Chest")
    ]
}

struct WorkoutSet: Identifiable, Codable, Equatable {
    var id = UUID()
    var weight = 20.0
    var reps = 8
    var completed = false
}

struct WorkoutExercise: Identifiable, Codable, Equatable {
    var id = UUID()
    let exercise: Exercise
    var sets = [WorkoutSet(), WorkoutSet(), WorkoutSet()]
}

struct Workout: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = "Push Day"
    var started = Date()
    var ended: Date?
    var exercises: [WorkoutExercise] = []
    var completedSets: Int { exercises.flatMap(\.sets).filter(\.completed).count }
    var volume: Double {
        exercises.flatMap(\.sets).filter(\.completed).reduce(0) { $0 + $1.weight * Double($1.reps) }
    }
    // Local prototype scoring; competitive scoring will be server-authoritative.
    var xp: Int { completedSets * 20 }
}

@MainActor @Observable
final class LiftoffStore {
    var history: [Workout] = []
    var active: Workout?
    var storageError: String?
    private let key = "liftoff.workouts.v1"

    init() {
        guard let data = UserDefaults.standard.data(forKey: key) else { return }
        do {
            let saved = try JSONDecoder().decode(SavedWorkouts.self, from: data)
            history = saved.history
            active = saved.active
        } catch {
            storageError = "Saved workouts could not be read. Existing data has not been overwritten."
        }
    }

    var xp: Int { 500 + history.reduce(0) { $0 + $1.xp } }
    var totalVolume: Double { history.reduce(0) { $0 + $1.volume } }

    func start() {
        guard active == nil else { return }
        active = Workout(exercises: [WorkoutExercise(exercise: Exercise.library[0])])
        save()
    }

    func save() {
        do {
            let data = try JSONEncoder().encode(SavedWorkouts(history: history, active: active))
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            storageError = "Your workout could not be saved. Please try again."
        }
    }

    func finish() -> Workout? {
        guard var workout = active, workout.completedSets > 0 else { return nil }
        workout.ended = Date()
        history.insert(workout, at: 0)
        active = nil
        save()
        return workout
    }

    private struct SavedWorkouts: Codable {
        let history: [Workout]
        let active: Workout?
    }
}
