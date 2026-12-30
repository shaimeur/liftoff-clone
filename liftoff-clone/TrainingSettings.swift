import SwiftUI

struct TrainingSettings: View {
    @AppStorage("liftoff.name") private var name = ""
    @AppStorage("liftoff.goal") private var goal = "Build Muscle"
    @AppStorage("liftoff.experience") private var experience = "Rookie"
    @AppStorage("liftoff.weeklyGoal") private var days = 3
    @AppStorage("liftoff.rest") private var rest = 90
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Your profile") {
                    TextField("Your name", text: $name).textContentType(.givenName)
                    Picker("Goal", selection: $goal) {
                        Text("Build Muscle").tag("Build Muscle")
                        Text("Max Strength").tag("Max Strength")
                    }
                    Picker("Experience", selection: $experience) {
                        ForEach(["Rookie", "Intermediate", "Advanced"], id: \.self) { Text($0) }
                    }
                }
                Section {
                    Stepper("\(days) training \(days == 1 ? "day" : "days") a week", value: $days, in: 1...7)
                    Picker("Rest timer", selection: $rest) {
                        Text("Off").tag(0)
                        ForEach([30, 60, 90, 120, 180], id: \.self) { Text("\($0) seconds").tag($0) }
                    }
                } footer: {
                    Text("New exercises start with \(experience == "Advanced" ? 4 : 3) sets of \(goal == "Max Strength" ? 5 : 8) reps. Returning exercises use your last logged weight and reps. Adjust each set to fit your training.")
                }
                Section {
                    Text("Your profile and workouts stay on this device. You choose what to share using the iOS share sheet.")
                }
            }.navigationTitle("Training setup")
                .toolbar { Button("Done") { dismiss() } }
        }
    }
}
