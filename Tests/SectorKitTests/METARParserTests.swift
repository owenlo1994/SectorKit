import XCTest
@testable import SectorKit

final class METARParserTests: XCTestCase {
    func testDecodeGustyRainyMETAR() {
        let raw = "METAR VHHH 080200Z 07018G28KT 5000 -RA SCT018 BKN025 22/19 Q1011"
        let decoded = METARParser.decode(raw)
        XCTAssertEqual(decoded.stationICAO, "VHHH")
        XCTAssertEqual(decoded.windDirectionDeg, 70)
        XCTAssertEqual(decoded.windSpeedKt, 18)
        XCTAssertEqual(decoded.windGustKt, 28)
        XCTAssertEqual(decoded.ceilingFt, 2500)
        XCTAssertEqual(decoded.temperatureC, 22)
        XCTAssertEqual(decoded.dewpointC, 19)
        XCTAssertEqual(decoded.qnhSummary, "1011 hPa")
        XCTAssertEqual(decoded.flightCategory, .mvfr)
        XCTAssertTrue(decoded.isElevatedWorkload)
        XCTAssertTrue(decoded.weatherPhenomena.contains("Rain"))
    }

    func testDecodeNegativeTempAndAltimeter() {
        let raw = "METAR KJFK 080151Z VRB04KT 10SM OVC004 M05/M08 A2992"
        let decoded = METARParser.decode(raw)
        XCTAssertEqual(decoded.stationICAO, "KJFK")
        XCTAssertTrue(decoded.isVariableWind)
        XCTAssertEqual(decoded.temperatureC, -5)
        XCTAssertEqual(decoded.dewpointC, -8)
        XCTAssertEqual(decoded.qnhSummary, "29.92 inHg")
        XCTAssertEqual(decoded.flightCategory, .lifr)
        XCTAssertTrue(decoded.isElevatedWorkload)
    }

    func testDecodeSnowtamCue() {
        let raw = "SNOWTAM RJCC 01120600 R01L/522510"
        let decoded = METARParser.decode(raw)
        XCTAssertEqual(decoded.stationICAO, "RJCC")
        XCTAssertTrue(decoded.isSnowtam)
        XCTAssertTrue(decoded.isElevatedWorkload)
    }
}
