import SwiftUI
import StoreKit
import Charts

@MainActor @Observable
final class ProStore {
    static let productID = "liftoff.pro.monthly"
    private(set) var unlocked = false

    func refresh() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID, transaction.revocationDate == nil {
                unlocked = true
                return
            }
        }
        unlocked = false
    }

    func observePurchases() async {
        await refresh()
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result, transaction.productID == Self.productID else { continue }
            await refresh()
            await transaction.finish()
        }
    }
}

struct ProView: View {
    let pro: ProStore
    let history: [Workout]
    @Environment(\.dismiss) private var dismiss
    @State private var privacy = false
    @State private var managing = false

    var body: some View {
        NavigationStack {
            Group {
                if pro.unlocked {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            StrengthInsights(history: history)
                            Button("Manage subscription") { managing = true }
                        }.padding(20)
                    }.manageSubscriptionsSheet(isPresented: $managing)
                } else {
                    SubscriptionStoreView(productIDs: [ProStore.productID]) {
                        VStack(alignment: .leading, spacing: 18) {
                            Label("LIFTOFF PRO", systemImage: "crown.fill").foregroundStyle(Lift.gold).font(.headline)
                            Text("See where you’re getting stronger.").font(.largeTitle.bold())
                            Label("Estimated one-rep max history", systemImage: "chart.line.uptrend.xyaxis")
                            Label("Set counts by muscle group", systemImage: "figure.strengthtraining.traditional")
                            Text("Use your logged sets to spot changes over time. Tracking workouts and earning XP stay free.")
                                .font(.subheadline).foregroundStyle(Lift.muted)
                            Button("How your data is used") { privacy = true }.font(.footnote)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding()
                    }
                    .storeButton(.visible, for: .restorePurchases)
                    .storeButton(.hidden, for: .cancellation)
                    .onInAppPurchaseCompletion { _, result in
                        if case .success(.success(.verified(let transaction))) = result {
                            await pro.refresh()
                            await transaction.finish()
                        }
                    }
                }
            }
            .background(Lift.ground).navigationTitle(pro.unlocked ? "Strength insights" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .alert("Privacy", isPresented: $privacy) {
                Button("OK") {}
            } message: {
                Text("Your workout history and profile are stored on this device. Apple processes purchases. Sharing sends only the text you choose to share to your selected destination.")
            }
        }.task { await pro.refresh() }
    }
}

struct StrengthInsights: View {
    let history: [Workout]
    @State private var selected: String?
    private var entries: [WorkoutExercise] { history.flatMap(\.exercises).filter { !$0.logged.isEmpty } }
    private var names: [String] { Set(entries.map(\.exercise.name)).sorted() }
    private var counts: [String: Int] {
        entries.reduce(into: [:]) { $0[$1.exercise.muscle, default: 0] += $1.logged.count }
    }

    var body: some View {
        if let first = names.first {
            let exercise = selected ?? first
            let points = history.reversed().compactMap { workout -> Estimate? in
                let best = workout.exercises.filter { $0.exercise.name == exercise }
                    .flatMap(\.logged).compactMap(\.estimatedMax).max()
                return best.map { Estimate(id: workout.id, date: workout.date, weight: $0) }
            }
            LiftCard {
                Text("Estimated one-rep max").font(.headline)
                Picker("Exercise", selection: Binding(get: { exercise }, set: { selected = $0 })) {
                    ForEach(names, id: \.self) { Text($0) }
                }
                if let best = points.map(\.weight).max() {
                    Text("Best estimate  ·  \(best.formatted(.number.precision(.fractionLength(0...1)))) kg").bold()
                    Chart(points) { point in
                        LineMark(x: .value("Date", point.date), y: .value("kg", point.weight))
                            .symbol(.circle).foregroundStyle(Lift.accent)
                    }.frame(height: 170)
                }
                Text("Uses the best Epley estimate per session for weighted sets of 1–10 reps. A single rep uses its actual load.")
                    .font(.caption).foregroundStyle(Lift.muted)
            }
            LiftCard {
                Text("Sets by muscle group").font(.headline)
                let totals = counts
                ForEach(totals.keys.sorted(), id: \.self) { muscle in
                    HStack { Text(muscle); Spacer(); Text("\(totals[muscle] ?? 0) sets") }
                    ProgressView(value: Double(totals[muscle] ?? 0), total: Double(totals.values.reduce(0, +)))
                }
            }
        } else {
            ContentUnavailableView("Log your first workout", systemImage: "chart.bar",
                                   description: Text("Your strength and muscle breakdown will appear here."))
        }
    }

    private struct Estimate: Identifiable {
        let id: UUID
        let date: Date
        let weight: Double
    }
}
