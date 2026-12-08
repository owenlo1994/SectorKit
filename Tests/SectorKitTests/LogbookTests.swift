import XCTest
@testable import SectorKit

final class LogbookTests: XCTestCase {
    func testMinutesBetweenHandlesOvernightWrap() {
        XCTAssertEqual(LogbookEntry.minutesBetween(outHHMM: "02:15Z", inHHMM: "05:45Z"), 210)
        XCTAssertEqual(LogbookEntry.minutesBetween(outHHMM: "22:30Z", inHHMM: "01:15Z"), 165)
        XCTAssertEqual(LogbookEntry.formatMinutes(210), "03:30")
    }

    func testPaginationBroughtForwardCarriedForward() {
        let base = Date(timeIntervalSince1970: 1_796_800_000)
        var entries: [LogbookEntry] = []
        for i in 0..<15 {
            entries.append(
                LogbookEntry(
                    date: base.addingTimeInterval(Double(i) * 86400),
                    flightNumber: "CX\(100 + i)",
                    aircraftType: "B77W",
                    registration: "B-KPY",
                    departureCode: "HKG",
                    arrivalCode: "KIX",
                    outTimeText: "02:00Z",
                    inTimeText: "04:00Z",
                    blockMinutes: 120,
                    inSeatMinutes: 120,
                    picMinutes: 60,
                    nightMinutes: 30,
                    role: .pic,
                    dayTakeoffs: 1,
                    dayLandings: 1
                )
            )
        }

        let pages = LogbookPagination.paginate(entries, pageSize: 12)
        XCTAssertEqual(pages.count, 2)
        XCTAssertEqual(pages[0].broughtForwardBlock, 0)
        XCTAssertEqual(pages[0].pageBlock, 12 * 120)
        XCTAssertEqual(pages[0].carriedForwardBlock, 12 * 120)

        XCTAssertEqual(pages[1].broughtForwardBlock, 12 * 120)
        XCTAssertEqual(pages[1].pageBlock, 3 * 120)
        XCTAssertEqual(pages[1].carriedForwardBlock, 15 * 120)
        XCTAssertEqual(pages[1].carriedForwardPIC, 15 * 60)
        XCTAssertEqual(pages[1].carriedForwardNight, 15 * 30)
    }

    func testCSVExportContainsHeaderAndExplicitTotals() {
        let entry = LogbookEntry(
            date: Date(timeIntervalSince1970: 1_796_800_000),
            flightNumber: "CX506",
            aircraftType: "B77W",
            registration: "B-KPY",
            departureCode: "HKG",
            arrivalCode: "KIX",
            outTimeText: "02:00Z",
            inTimeText: "05:30Z",
            blockMinutes: 210,
            inSeatMinutes: 210,
            picMinutes: 0,
            nightMinutes: 45,
            role: .sic,
            picName: "Capt. Wong",
            dayTakeoffs: 1,
            nightTakeoffs: 0,
            dayLandings: 1,
            nightLandings: 0,
            copiedToPaper: true,
            remarks: "Line check, smooth"
        )

        let csv = LogbookCSVExporter.exportCSV(entries: [entry])
        XCTAssertTrue(csv.contains("Date,Flight,Type,Reg,DEP,ARR,OUT,IN,BlockMin,BlockHHMM"))
        XCTAssertTrue(csv.contains("CX506,B77W,B-KPY,HKG,KIX,02:00Z,05:30Z,210,03:30"))
        XCTAssertTrue(csv.contains("\"Line check, smooth\""))
    }
}
