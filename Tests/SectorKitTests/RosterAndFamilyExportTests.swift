import XCTest
@testable import SectorKit

final class RosterAndFamilyExportTests: XCTestCase {
    func testParseICSRespectsExplicitReportAndFoldedLines() throws {
        let ics = """
        BEGIN:VCALENDAR\r
        BEGIN:VEVENT\r
        UID:cx-506-1\r
        DTSTART:20261210T020000Z\r
        DTEND:20261210T053000Z\r
        SUMMARY:CX506 HKG-KIX\r
        DESCRIPTION:REPORT 00:45Z\\nACFT B\r
         77W\\nREG B-KPY\r
        END:VEVENT\r
        BEGIN:VEVENT\r
        UID:cx-507-2\r
        DTSTART:20261211T070000Z\r
        DTEND:20261211T110000Z\r
        SUMMARY:CX507 KIX-HKG\r
        DESCRIPTION:NO SIGN ON GIVEN\r
        END:VEVENT\r
        BEGIN:VEVENT\r
        UID:sby-1\r
        DTSTART:20261212T000000Z\r
        DTEND:20261212T060000Z\r
        SUMMARY:STANDBY AM\r
        END:VEVENT\r
        END:VCALENDAR
        """

        let parsed = ICSParser.parse(ics)
        XCTAssertEqual(parsed.count, 3)

        let first = parsed[0]
        XCTAssertEqual(first.flightNumber, "CX506")
        XCTAssertEqual(first.departureCode, "HKG")
        XCTAssertEqual(first.arrivalCode, "KIX")
        XCTAssertEqual(first.aircraftType, "B77W")
        let reportTime = try XCTUnwrap(first.reportTime)
        let packingTrigger = try XCTUnwrap(first.packingTriggerDate)
        XCTAssertEqual(reportTime.timeIntervalSince(packingTrigger), 5 * 3600, accuracy: 1.0)

        // Never silently substitute STD when report time is missing
        let second = parsed[1]
        XCTAssertNil(second.reportTime)
        XCTAssertNil(second.packingTriggerDate)

        // Standby detected as non-operating
        XCTAssertEqual(parsed[2].dutyType, .standby)
        XCTAssertFalse(parsed[2].dutyType.isOperatingFlight)
    }

    func testReconcileProtectsManualEdits() {
        let baseDate = Date(timeIntervalSince1970: 1_796_800_000)
        var manual = Sector(
            serviceDate: baseDate,
            flightNumber: "CX506",
            departureCode: "HKG",
            arrivalCode: "KIX",
            reportTime: baseDate.addingTimeInterval(-3600),
            std: baseDate,
            sta: baseDate.addingTimeInterval(10800),
            aircraftType: "A359",
            source: .icsImport,
            sourceExternalID: "uid-1",
            isManuallyEdited: true
        )

        let incoming = Sector(
            serviceDate: baseDate,
            flightNumber: "CX506",
            departureCode: "HKG",
            arrivalCode: "KIX",
            reportTime: nil,
            std: baseDate,
            sta: baseDate.addingTimeInterval(12000),
            aircraftType: "B77W",
            source: .icsImport,
            sourceExternalID: "uid-1",
            isManuallyEdited: false
        )

        let reconciled = ICSParser.reconcile(existing: [manual], imported: [incoming], skipNonOperating: true)
        XCTAssertEqual(reconciled.count, 1)
        XCTAssertEqual(reconciled[0].aircraftType, "A359")
        XCTAssertNotNil(reconciled[0].reportTime)
        manual.notes = "unused"
    }

    func testFamilyExportUsesPlainCityNamesAndHomeTimeZone() {
        let hkt = TimeZone(identifier: "Asia/Hong_Kong")!
        let std = Date(timeIntervalSince1970: 1_796_868_000)
        let sta = std.addingTimeInterval(3.5 * 3600)
        let s = Sector(
            serviceDate: std,
            flightNumber: "CX520",
            departureCode: "HKG",
            arrivalCode: "NRT",
            dutyType: .flight,
            std: std,
            sta: sta
        )
        let sby = Sector(
            serviceDate: std,
            flightNumber: "SBY",
            departureCode: "HKG",
            arrivalCode: "HKG",
            dutyType: .standby,
            std: std,
            sta: sta
        )

        let summary = FamilyRosterExporter.familySummaryText(sectors: [s, sby], homeTimeZone: hkt)
        XCTAssertTrue(summary.contains("Hong Kong"))
        XCTAssertTrue(summary.contains("Tokyo (Narita)"))
        XCTAssertFalse(summary.contains("SBY"))

        let familyICS = FamilyRosterExporter.familyICS(sectors: [s, sby], homeTimeZone: hkt)
        XCTAssertTrue(familyICS.contains("Away: Tokyo (Narita)"))
        XCTAssertFalse(familyICS.contains("SBY"))
    }
}
