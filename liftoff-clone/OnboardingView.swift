import SwiftUI

struct OnboardingView: View {
    @AppStorage("liftoff.name") private var name = ""
    @AppStorage("liftoff.goal") private var goal = "Build Muscle"
    @AppStorage("liftoff.experience") private var experience = "Rookie"
    let complete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    Label("LIFTOFF", systemImage: "bolt.fill")
                        .font(.headline).tracking(3)
                        .foregroundStyle(LiftoffTheme.cyan)
                    Spacer()
                    Button("Skip", action: complete)
                        .foregroundStyle(LiftoffTheme.muted)
                        .frame(minWidth: 48, minHeight: 48)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("YOUR FIRST STEP").font(.caption.bold()).tracking(2)
                        .foregroundStyle(LiftoffTheme.cyan)
                    Text("Dial in your\nstarting rank")
                        .font(.largeTitle.weight(.heavy))
                    Text("Pick your focus. Find your rhythm. Make every rep count.")
                        .foregroundStyle(LiftoffTheme.muted)
                }
                TextField("What should we call you?", text: $name)
                    .textContentType(.givenName)
                    .padding(16)
                    .background(LiftoffTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Your name")
                GoalSelectionView(selection: $goal)
                ExperienceSelectionView(selection: $experience)
                StartingRankView()
                Button(action: complete) {
                    Label("Claim Gold III & Enter Gym", systemImage: "bolt.fill")
                }.buttonStyle(LiftButton())
            }
            .padding(20)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

private struct GoalSelectionView: View {
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PRIMARY GOAL").font(.caption.bold()).foregroundStyle(LiftoffTheme.muted)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145))], spacing: 12) {
                GoalOption(title: "Build Muscle", subtitle: "Hypertrophy & volume",
                           icon: "dumbbell.fill", selection: $selection)
                GoalOption(title: "Max Strength", subtitle: "Big 3 PR chasing",
                           icon: "bolt.fill", selection: $selection)
            }
        }
    }
}

private struct GoalOption: View {
    let title: String
    let subtitle: String
    let icon: String
    @Binding var selection: String

    var body: some View {
        Button { selection = title } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon).foregroundStyle(LiftoffTheme.cyan)
                    Spacer()
                    Image(systemName: selection == title ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selection == title ? LiftoffTheme.violet : LiftoffTheme.muted)
                }.font(.title2)
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(LiftoffTheme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(selection == title ? LiftoffTheme.elevated : LiftoffTheme.surface,
                        in: RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(selection == title ? LiftoffTheme.violet : LiftoffTheme.outline,
                            lineWidth: selection == title ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == title ? .isSelected : [])
    }
}

private struct ExperienceSelectionView: View {
    @Binding var selection: String
    private let levels = ["Rookie", "Intermediate", "Advanced"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("EXPERIENCE LEVEL").font(.caption.bold()).foregroundStyle(LiftoffTheme.muted)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                ForEach(levels, id: \.self) { level in
                    Button { selection = level } label: {
                        Text(level).font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .padding(.horizontal, 4)
                            .background(selection == level ? LiftoffTheme.violet.opacity(0.25) : LiftoffTheme.surface,
                                        in: RoundedRectangle(cornerRadius: 12))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(selection == level ? LiftoffTheme.violet : LiftoffTheme.outline)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == level ? .isSelected : [])
                }
            }
        }
    }
}

private struct StartingRankView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("YOUR STARTING RANK").font(.caption.bold()).tracking(2)
                .foregroundStyle(LiftoffTheme.gold)
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 52))
                .foregroundStyle(LiftoffTheme.gold)
                .frame(width: 100, height: 100)
                .background(LiftoffTheme.gold.opacity(0.12), in: Circle())
                .overlay(Circle().stroke(LiftoffTheme.gold.opacity(0.6), lineWidth: 2))
                .shadow(color: LiftoffTheme.gold.opacity(0.2), radius: 20)
                .accessibilityHidden(true)
            Text("Gold III Division").font(.title2.bold())
            Text("+500 XP welcome bonus unlocked")
                .font(.subheadline).foregroundStyle(LiftoffTheme.muted)
            HStack {
                Text("Next promotion").foregroundStyle(LiftoffTheme.muted)
                Spacer()
                Text("500 / 1,200 XP").bold().monospacedDigit().foregroundStyle(LiftoffTheme.cyan)
            }
            .font(.caption)
            .padding(14)
            .background(LiftoffTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
            Text("Your local journey starts here. Online competitive placement is coming soon.")
                .font(.caption).foregroundStyle(LiftoffTheme.muted)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(LiftoffTheme.surface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(LiftoffTheme.gold.opacity(0.35)))
    }
}

#Preview {
    OnboardingView {}
        .background(LiftoffTheme.ground)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
}
