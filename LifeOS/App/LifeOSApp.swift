import SwiftUI
import SwiftData

@main
struct LifeOSApp: App {
    @State private var authService = AuthenticationService()
    @State private var healthKitService = HealthKitService()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            SleepSession.self,
            DreamEntry.self,
            ThemeTag.self,
            WakeState.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            Group {
                if authService.isAuthenticated {
                    ContentView()
                        .task { await initializeHealthKit() }
                } else {
                    lockScreen
                }
            }
            .preferredColorScheme(.dark)
        }
        .modelContainer(sharedModelContainer)
    }

    private var lockScreen: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            VStack(spacing: LifeOS.Spacing.xl) {
                Spacer()

                Text("LifeOS")
                    .font(LifeOS.Typography.largeTitle)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                    .tracking(2)

                Spacer()

                Button {
                    Task { await authService.authenticate() }
                } label: {
                    Image(systemName: "faceid")
                        .font(.system(size: 32, weight: .ultraLight))
                        .foregroundStyle(LifeOS.Colors.accent)
                        .frame(width: 64, height: 64)
                }

                if let error = authService.authenticationError {
                    Text(error)
                        .font(LifeOS.Typography.micro)
                        .foregroundStyle(LifeOS.Colors.moodLow)
                        .multilineTextAlignment(.center)
                }

                Spacer()
                    .frame(height: LifeOS.Spacing.section)
            }
        }
        .task {
            await authService.authenticate()
        }
    }

    private func initializeHealthKit() async {
        guard healthKitService.isAvailable else { return }
        do {
            try await healthKitService.requestAuthorization()
            await importLatestSleep()
        } catch {}
    }

    @MainActor
    private func importLatestSleep() async {
        let context = sharedModelContainer.mainContext
        let calendar = Calendar.current
        let now = Date.now
        let twoWeeksAgo = calendar.date(byAdding: .day, value: -14, to: now)!

        do {
            let samples = try await healthKitService.fetchSleepSamples(from: twoWeeksAgo, to: now)
            let consolidated = healthKitService.consolidateSleepSessions(from: samples)

            let existingDescriptor = FetchDescriptor<SleepSession>(
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            )
            let existing = try context.fetch(existingDescriptor)

            let engine = SleepIntelligenceEngine()

            for night in consolidated {
                let alreadyExists = existing.contains { session in
                    abs(session.start.timeIntervalSince(night.start)) < 3600
                }
                guard !alreadyExists else { continue }

                let session = engine.createSession(
                    start: night.start,
                    end: night.end,
                    asleepDuration: night.asleepDuration,
                    awakenings: night.awakenings,
                    existingSessions: existing
                )
                context.insert(session)
            }

            try context.save()
        } catch {}
    }
}
