import XCTest
@testable import liftoff_clone

@MainActor
final class LiftoffTests: XCTestCase {
    private let defaults = UserDefaults(suiteName: "liftoff.tests.\(UUID().uuidString)")!
    private var file: URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }

    func testSessionLifecycle() throws {
        let location = file
        defer { try? FileManager.default.removeItem(at: location) }
        let store = LiftoffStore(file: location, defaults: defaults)
        store.start(.pull)
        store.start(.push)
        XCTAssertEqual(store.active?.name, "Pull Day")
        XCTAssertNil(store.finish())
        store.active?.exercises[0].sets[0] = WorkoutSet(weight: 25.5, reps: 6, completed: true)
        store.active?.exercises[0].sets[1] = WorkoutSet(weight: -1, reps: 10, completed: true)
        store.active?.restEnd = Date().addingTimeInterval(90)
        XCTAssertTrue(store.save())
        let reopened = LiftoffStore(file: location, defaults: defaults)
        XCTAssertEqual(reopened.active, store.active)
        let workout = try XCTUnwrap(reopened.finish())
        XCTAssertEqual(workout.volume, 153)
        XCTAssertEqual(workout.completedSets, 1)
        XCTAssertEqual(workout.exercises.count, 1)
        XCTAssertNil(workout.restEnd)
        XCTAssertNil(reopened.finish())
        let saved = LiftoffStore(file: location, defaults: defaults)
        XCTAssertEqual(saved.xp, 520)
        XCTAssertEqual(saved.entry(for: .pulldown).sets.first?.weight, 25.5)
        saved.start(.custom, repeatWorkout: workout)
        XCTAssertEqual(saved.active?.completedSets, 0)
        XCTAssertNotEqual(saved.active?.id, workout.id)
        XCTAssertTrue(saved.discard())
        saved.delete(workout)
        XCTAssertEqual(LiftoffStore(file: location, defaults: defaults).xp, 500)
    }

    func testInvalidDataCannotBeOverwritten() throws {
        let location = file
        defer { try? FileManager.default.removeItem(at: location) }
        let data = Data("broken".utf8)
        try data.write(to: location)
        let store = LiftoffStore(file: location, defaults: defaults)
        store.start(.legs)
        XCTAssertNil(store.active)
        XCTAssertNotNil(store.storageError)
        XCTAssertEqual(try Data(contentsOf: location), data)
    }

    func testWeekCountsTrainingDaysAndExcludesPriorWeek() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 30)))
        let history = [0, 0, -2, -3].map { Workout(name: "Leg Day", started: today.addingTimeInterval(Double($0) * 86400)) }
        let week = TrainingWeek(history: history, today: today, calendar: calendar)
        XCTAssertEqual(week.trainingDays.count, 2)
        XCTAssertEqual(week.workouts.count, 3)
    }

    func testMigratesOriginalWorkoutAfterSuccessfulWrite() throws {
        let location = file
        defer { try? FileManager.default.removeItem(at: location) }
        let original = """
        {"history":[],"active":{"id":"336097E0-064C-48E0-B590-89229F0D8449",
        "started":800000000,"name":"Push Day","exercises":[]}}
        """
        let key = "liftoff.workouts.v1"
        defaults.set(Data(original.utf8), forKey: key)
        let store = LiftoffStore(file: location, defaults: defaults)
        XCTAssertEqual(store.active?.name, "Push Day")
        XCTAssertNotNil(defaults.data(forKey: key))
        XCTAssertTrue(store.save())
        XCTAssertNil(defaults.data(forKey: key))
        XCTAssertEqual(LiftoffStore(file: location, defaults: defaults).active, store.active)
    }

    func testRanksAndEstimates() {
        XCTAssertEqual(Rank.current(1199).name, "Gold III")
        XCTAssertEqual(Rank.current(1200).name, "Gold II")
        XCTAssertNil(Rank.next(20000))
        XCTAssertNil(WorkoutSet(weight: .infinity, reps: 1, completed: true).estimatedMax)
        XCTAssertNil(WorkoutSet(weight: 20, reps: 12, completed: true).estimatedMax)
        XCTAssertEqual(WorkoutSet(weight: 60, reps: 5, completed: true).estimatedMax, 70)
    }
}
