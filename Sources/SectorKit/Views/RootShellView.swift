import SwiftUI

struct RootShellView: View {
    @Binding var role: UserRole
    @Binding var homeTimeZoneID: String
    @Bindable var sectorStore: SectorStore
    @Bindable var weatherService: WeatherService
    @Bindable var crewRoomStore: CrewRoomStore
    @Bindable var logbookStore: LogbookStore

    @State private var selectedTab: AppTab = .today
    @State private var crewRoomAirport: String = "HKG"
    @State private var pendingLogbookSector: Sector?

    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(role.visibleTabs) { tab in
                NavigationStack {
                    tabContent(for: tab)
                }
                .tabItem {
                    Label(tab.title, systemImage: tab.systemImage)
                }
                .tag(tab)
            }
        }
        .tint(SectorKitColors.accentPrimary)
        .onChange(of: role) { _, newRole in
            selectedTab = UserRole.sanitizedTab(selectedTab, for: newRole)
        }
    }

    @ViewBuilder
    private func tabContent(for tab: AppTab) -> some View {
        switch tab {
        case .today:
            TodayView(
                role: role,
                sectorStore: sectorStore,
                weatherService: weatherService,
                crewRoomStore: crewRoomStore,
                homeTimeZoneID: homeTimeZoneID,
                onLogFlight: { sector in
                    pendingLogbookSector = sector
                    selectedTab = .logbook
                },
                onOpenTools: {
                    selectedTab = .tools
                },
                onOpenCrewRoom: { airport in
                    crewRoomAirport = airport
                    selectedTab = .crewRoom
                }
            )
        case .crewRoom:
            CrewRoomView(
                role: role,
                crewRoomStore: crewRoomStore,
                selectedAirport: $crewRoomAirport
            )
        case .tools:
            ToolsView(
                activeSector: sectorStore.activeSector,
                weatherService: weatherService
            )
        case .logbook:
            LogbookView(
                logbookStore: logbookStore,
                prefillSector: $pendingLogbookSector
            )
        case .settings:
            SettingsView(
                role: $role,
                homeTimeZoneID: $homeTimeZoneID,
                crewRoomStore: crewRoomStore
            )
        }
    }
}
