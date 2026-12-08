import SwiftUI

@main
struct SectorKitApp: App {
    @AppStorage("sectorkit.userRole") private var storedRoleRaw: String = UserRole.pilot.rawValue
    @AppStorage("sectorkit.hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("sectorkit.homeTimeZoneID") private var homeTimeZoneID: String = TimeZone.current.identifier

    @State private var sectorStore = SectorStore()
    @State private var weatherService = WeatherService()
    @State private var crewRoomStore = CrewRoomStore()
    @State private var logbookStore = LogbookStore()

    private var roleBinding: Binding<UserRole> {
        Binding(
            get: { UserRole(rawValue: storedRoleRaw) ?? .pilot },
            set: { storedRoleRaw = $0.rawValue }
        )
    }

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                RootShellView(
                    role: roleBinding,
                    homeTimeZoneID: $homeTimeZoneID,
                    sectorStore: sectorStore,
                    weatherService: weatherService,
                    crewRoomStore: crewRoomStore,
                    logbookStore: logbookStore
                )
            } else {
                OnboardingRoleView(selectedRole: roleBinding) {
                    hasCompletedOnboarding = true
                }
            }
        }
    }
}
