import SwiftUI
import SwiftData

@main
struct LifeInWeeksApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: UserProfile.self, LifeStage.self, Category.self, WeekRecord.self, CategoryRating.self,
                configurations: ModelConfiguration(cloudKitDatabase: .automatic)
            )
        } catch {
            fatalError("ModelContainer init failed: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(modelContainer: modelContainer)
        }
        .modelContainer(modelContainer)
    }
}

struct RootView: View {
    let modelContainer: ModelContainer
    @State private var isOnboardingComplete = UserDefaults.standard.bool(forKey: UserDefaultsKey.onboardingCompleted)
    @State private var onboardingStep: OnboardingStep = .splash
    @State private var onboardingBirthDate: Date = Date()

    private var repository: RepositoryProtocol {
        SwiftDataRepository(modelContext: modelContainer.mainContext)
    }

    var body: some View {
        if isOnboardingComplete {
            MainTabView(repository: repository)
        } else {
            onboardingFlow
        }
    }

    @ViewBuilder
    private var onboardingFlow: some View {
        switch onboardingStep {
        case .splash:
            SplashView {
                withAnimation(.easeInOut(duration: 0.4)) { onboardingStep = .birthDate }
            }
        case .birthDate:
            BirthDateInputView(repository: repository) { birthDate in
                onboardingBirthDate = birthDate
                withAnimation(.easeInOut(duration: 0.4)) { onboardingStep = .gridGeneration }
            }
        case .gridGeneration:
            GridGenerationView(birthDate: onboardingBirthDate) {
                withAnimation(.easeInOut(duration: 0.4)) {
                    onboardingStep = FeatureFlags.wallpaperGuideEnabled ? .wallpaperGuide : .categorySetup
                }
            }
        case .categorySetup:
            CategorySetupView(
                repository: repository,
                onComplete: { completeOnboarding() },
                onSkip: { completeOnboarding() }
            )
        case .wallpaperGuide:
            WallpaperGuideView(
                onComplete: { withAnimation { onboardingStep = .categorySetup } },
                onSkip: { withAnimation { onboardingStep = .categorySetup } }
            )
        }
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: UserDefaultsKey.onboardingCompleted)
        withAnimation { isOnboardingComplete = true }
    }
}

enum OnboardingStep {
    case splash, birthDate, gridGeneration, categorySetup, wallpaperGuide
}

struct MainTabView: View {
    let repository: RepositoryProtocol
    @State private var selectedWeekForRecord: Int = 0
    @State private var currentWeekIndex: Int = 0
    @State private var selectedTab: Int = 0
    @State private var isRecordSheetPresented = false
    @State private var gridRefreshTrigger: Int = 0     // full reload + reset selection to today
    @State private var gridRecordRefresh: Int = 0      // reload data only, keep selection

    var body: some View {
        TabView(selection: $selectedTab) {
            GridView(
                repository: repository,
                refreshTrigger: gridRefreshTrigger,
                recordRefreshTrigger: gridRecordRefresh,
                onWeekSelected: { selectedWeekForRecord = $0 },
                onCurrentWeekLoaded: { currentWeekIndex = $0 }
            )
                .tabItem { Label("人生カレンダー", systemImage: "circle.grid.3x3.fill") }
                .tag(0)
            Color.clear
                .tabItem { Label("記録", systemImage: "pencil.circle.fill") }
                .tag(1)
            if FeatureFlags.statsEnabled {
                StatsSheet(repository: repository)
                    .tabItem { Label("統計", systemImage: "chart.line.uptrend.xyaxis") }
                    .tag(2)
            }
            SettingsView(repository: repository)
                .tabItem { Label("設定", systemImage: "gearshape") }
                .tag(3)
        }
        .onChange(of: selectedTab) { oldTab, newTab in
            if newTab == 1 {
                selectedTab = 0
                if oldTab != 0 && currentWeekIndex > 0 {
                    selectedWeekForRecord = currentWeekIndex
                }
                isRecordSheetPresented = true
            } else if newTab == 0 && (oldTab == 2 || oldTab == 3) {
                // Returning from stats/settings → full reload and reset selection to today
                gridRefreshTrigger += 1
            }
        }
        .sheet(isPresented: $isRecordSheetPresented, onDismiss: {
            // Reload data to reflect saved changes, but keep user's selected week
            gridRecordRefresh += 1
        }) {
            WeekDetailSheet(lifeWeekIndex: selectedWeekForRecord, repository: repository)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .preferredColorScheme(.dark)
    }
}
