import XCTest
@testable import SectorKit

final class UserRoleTests: XCTestCase {
    func testPilotRoleVisibilityAndDefaults() {
        let role = UserRole.pilot
        XCTAssertEqual(role.visibleTabs, [.today, .crewRoom, .tools, .logbook, .settings])
        XCTAssertEqual(role.defaultCrewChannel, "pilot")
        XCTAssertTrue(role.showsOfflineTools)
        XCTAssertTrue(role.showsLogbook)
        XCTAssertTrue(role.showsAWCJargon)
    }

    func testCabinRoleHidesToolsLogbookAndAWC() {
        let role = UserRole.cabin
        XCTAssertEqual(role.visibleTabs, [.today, .crewRoom, .settings])
        XCTAssertFalse(role.visibleTabs.contains(.tools))
        XCTAssertFalse(role.visibleTabs.contains(.logbook))
        XCTAssertEqual(role.defaultCrewChannel, "cabin")
        XCTAssertFalse(role.showsOfflineTools)
        XCTAssertFalse(role.showsLogbook)
        XCTAssertFalse(role.showsAWCJargon)
    }

    func testSanitizedTabFallsBackToTodayWhenSwitchingToCabin() {
        XCTAssertEqual(UserRole.sanitizedTab(.tools, for: .cabin), .today)
        XCTAssertEqual(UserRole.sanitizedTab(.logbook, for: .cabin), .today)
        XCTAssertEqual(UserRole.sanitizedTab(.crewRoom, for: .cabin), .crewRoom)
        XCTAssertEqual(UserRole.sanitizedTab(.settings, for: .cabin), .settings)
        XCTAssertEqual(UserRole.sanitizedTab(.tools, for: .pilot), .tools)
    }

    func testDesignTokenHexesMatchSpec() {
        XCTAssertEqual(SectorKitColorHex.surfaceCanvas, AdaptiveHexPair(light: "#F6F7F9", dark: "#0E1116"))
        XCTAssertEqual(SectorKitColorHex.surfaceCard, AdaptiveHexPair(light: "#FFFFFF", dark: "#171C24"))
        XCTAssertEqual(SectorKitColorHex.surfaceSubtle, AdaptiveHexPair(light: "#ECEFF4", dark: "#202733"))
        XCTAssertEqual(SectorKitColorHex.inkPrimary, AdaptiveHexPair(light: "#111827", dark: "#F3F4F6"))
        XCTAssertEqual(SectorKitColorHex.inkSecondary, AdaptiveHexPair(light: "#5B6475", dark: "#9AA4B5"))
        XCTAssertEqual(SectorKitColorHex.accentPrimary, AdaptiveHexPair(light: "#0F62FE", dark: "#4D9BFF"))
        XCTAssertEqual(SectorKitColorHex.routeFlown, AdaptiveHexPair(light: "#E5484D", dark: "#FF6369"))
        XCTAssertEqual(SectorKitColorHex.routeUpcoming, AdaptiveHexPair(light: "#E5A000", dark: "#FFB82E"))
        XCTAssertEqual(SectorKitColorHex.statusWarn, AdaptiveHexPair(light: "#D97706", dark: "#FBBF24"))
        XCTAssertEqual(SectorKitColorHex.statusSafe, AdaptiveHexPair(light: "#0D9488", dark: "#2DD4BF"))
    }
}
