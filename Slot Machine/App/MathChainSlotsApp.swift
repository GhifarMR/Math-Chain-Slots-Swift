import SwiftData
import SwiftUI

@main
struct MathChainSlotsApp: App {
    @State private var appState = AppState()

    private let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            PlayerProfile.self,
            OwnedUpgrade.self,
            ModifierChip.self,
            MinedBlockRecord.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup("MathChain Slots", id: "main") {
            MainContainerView(appState: appState)
                .frame(minWidth: 1060, minHeight: 720)
                .onAppear {
                    appState.attach(modelContext: sharedModelContainer.mainContext)
                }
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1240, height: 820)
        .commands {
            CommandMenu("Navigate") {
                ForEach(AppTab.allCases) { tab in
                    Button(tab.title) {
                        appState.selectedTab = tab
                    }
                    .keyboardShortcut(tab.shortcutKey, modifiers: [.command])
                }
            }
        }

        Window("MathChain PiP", id: "pip") {
            CompactPiPView(appState: appState)
                .onAppear {
                    appState.attach(modelContext: sharedModelContainer.mainContext)
                    appState.isPiPOpen = true
                }
                .onDisappear {
                    appState.isPiPOpen = false
                }
        }
        .modelContainer(sharedModelContainer)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 330, height: 178)
    }
}
