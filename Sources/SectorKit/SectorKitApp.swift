import SwiftUI

@main
struct SectorKitApp: App {
    @AppStorage("sectorkit.userRole") private var storedRoleRaw: String = UserRole.pilot.rawValue
    @AppStorage("sectorkit.hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    private var roleBinding: Binding<UserRole> {
        Binding(
            get: { UserRole(rawValue: storedRoleRaw) ?? .pilot },
            set: { storedRoleRaw = $0.rawValue }
        )
    }

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                RootShellView(role: roleBinding)
            } else {
                OnboardingRoleView(selectedRole: roleBinding) {
                    hasCompletedOnboarding = true
                }
            }
        }
    }
}
