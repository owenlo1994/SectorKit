import XCTest
@testable import SectorKit

final class AviationMathTests: XCTestCase {
    // 1. Crosswind + WCA (>=3 checks)
    func testCrosswindAndWCA() {
        let direct = AviationMath.crosswind(windDirectionDeg: 70, windSpeedKt: 20, runwayHeadingDeg: 70, tasKt: 140)
        XCTAssertEqual(direct.headwindKt, 20.0, accuracy: 0.01)
        XCTAssertEqual(direct.crosswindKt, 0.0, accuracy: 0.01)
        XCTAssertEqual(direct.wcaDegrees ?? 99, 0.0, accuracy: 0.01)

        let right45 = AviationMath.crosswind(windDirectionDeg: 115, windSpeedKt: 20, runwayHeadingDeg: 70, tasKt: 140)
        XCTAssertEqual(right45.headwindKt, 14.14, accuracy: 0.1)
        XCTAssertEqual(right45.crosswindKt, 14.14, accuracy: 0.1)
        XCTAssertEqual(right45.wcaDegrees ?? 0, 5.8, accuracy: 0.2)

        let tailwind = AviationMath.crosswind(windDirectionDeg: 250, windSpeedKt: 10, runwayHeadingDeg: 70, tasKt: 120)
        XCTAssertEqual(tailwind.headwindKt, -10.0, accuracy: 0.01)
        XCTAssertTrue(tailwind.isTailwind)
    }

    // 2. Curfew (>=3 checks)
    func testCurfewMarginCrossMidnight() {
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tokyo

        let before = cal.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 22, minute: 15))!
        let r1 = AviationMath.curfewMargin(estimatedArrival: before, curfewLocalHour: 23, curfewLocalMinute: 0, airportTimeZone: tokyo)
        XCTAssertEqual(r1.minutesUntilCurfew, 45)
        XCTAssertFalse(r1.isBreached)

        let breached = cal.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 23, minute: 20))!
        let r2 = AviationMath.curfewMargin(estimatedArrival: breached, curfewLocalHour: 23, curfewLocalMinute: 0, airportTimeZone: tokyo)
        XCTAssertEqual(r2.minutesUntilCurfew, -20)
        XCTAssertTrue(r2.isBreached)

        let midnightApproach = cal.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 23, minute: 30))!
        let r3 = AviationMath.curfewMargin(estimatedArrival: midnightApproach, curfewLocalHour: 0, curfewLocalMinute: 0, airportTimeZone: tokyo)
        XCTAssertEqual(r3.minutesUntilCurfew, 30)
        XCTAssertFalse(r3.isBreached)
    }

    // 3. Timezone DST (>=3 checks)
    func testTimezoneConversionDST() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let summer = cal.date(from: DateComponents(year: 2026, month: 7, day: 15, hour: 12, minute: 0))!
        let winter = cal.date(from: DateComponents(year: 2026, month: 1, day: 15, hour: 12, minute: 0))!

        let lhrSummer = AviationMath.convertTimezone(date: summer, timeZoneID: "Europe/London")
        XCTAssertEqual(lhrSummer?.utcOffsetSeconds, 3600)
        XCTAssertEqual(lhrSummer?.isDST, true)

        let lhrWinter = AviationMath.convertTimezone(date: winter, timeZoneID: "Europe/London")
        XCTAssertEqual(lhrWinter?.utcOffsetSeconds, 0)
        XCTAssertEqual(lhrWinter?.isDST, false)

        let hkg = AviationMath.convertTimezone(date: summer, timeZoneID: "Asia/Hong_Kong")
        XCTAssertEqual(hkg?.utcOffsetFormatted, "UTC+8")
    }

    // 4. Distance & T/S/D (>=3 checks)
    func testDistanceAndTSD() {
        XCTAssertEqual(AviationMath.convertDistance(100, from: .nm, to: .km), 185.2, accuracy: 0.01)
        XCTAssertEqual(AviationMath.convertDistance(1000, from: .ft, to: .m), 304.8, accuracy: 0.01)
        XCTAssertEqual(AviationMath.timeMinutes(distanceNM: 450, groundSpeedKt: 450) ?? 0, 60.0, accuracy: 0.01)
        XCTAssertEqual(AviationMath.distanceNM(groundSpeedKt: 480, minutes: 30), 240.0, accuracy: 0.01)
        XCTAssertEqual(AviationMath.groundSpeedKt(distanceNM: 300, minutes: 45) ?? 0, 400.0, accuracy: 0.01)
    }

    // 5. Fuel Units + SG (>=3 checks)
    func testFuelUnitsWithSpecificGravity() {
        XCTAssertEqual(AviationMath.convertFuel(1000, from: .kg, to: .lb, specificGravity: 0.8), 2204.62, accuracy: 0.5)
        XCTAssertEqual(AviationMath.convertFuel(800, from: .kg, to: .liters, specificGravity: 0.8), 1000.0, accuracy: 0.1)
        XCTAssertEqual(AviationMath.convertFuel(100, from: .usg, to: .liters, specificGravity: 0.8), 378.54, accuracy: 0.1)
    }

    // 6. ILS / PAPI + Widebody Eye-to-GS Offset (>=3 checks)
    func testILSPAPIProfile() {
        let p3 = AviationMath.ilsPAPIProfile(distanceNM: 3.0, glideslopeDeg: 3.0, groundSpeedKt: 140, eyeToGSOffsetFt: 0, thresholdCrossingHeightFt: 50)
        XCTAssertEqual(p3.ilsGlideslopeHeightFt, 1005.7, accuracy: 5.0)
        XCTAssertEqual(p3.eyeHeightAboveThresholdFt, p3.ilsGlideslopeHeightFt, accuracy: 0.1)

        let widebody = AviationMath.ilsPAPIProfile(distanceNM: 4.0, glideslopeDeg: 3.0, groundSpeedKt: 150, eyeToGSOffsetFt: 24, thresholdCrossingHeightFt: 50)
        XCTAssertEqual(widebody.eyeHeightAboveThresholdFt - widebody.ilsGlideslopeHeightFt, 24.0, accuracy: 0.1)
        XCTAssertEqual(widebody.requiredFPM, 796.0, accuracy: 15.0)
    }

    // 7. GS & FPM + TOD / VPA (>=3 checks)
    func testGSFPMAndTOD() {
        XCTAssertEqual(AviationMath.requiredFPM(groundSpeedKt: 140, vpaDeg: 3.0), 743.0, accuracy: 15.0)
        XCTAssertEqual(AviationMath.todDistanceNM(altitudeToLoseFt: 30000, vpaDeg: 3.0), 94.2, accuracy: 1.5)
        XCTAssertEqual(AviationMath.verticalPathAngleDeg(altitudeToLoseFt: 3184, distanceNM: 10.0) ?? 0, 3.0, accuracy: 0.1)
    }

    // 8. Turn Radius & Rate 1 Bank Warning (>=3 checks)
    func testTurnRadiusAndWarnings() {
        let lowSpeed = AviationMath.turnPerformance(tasKt: 120)
        XCTAssertEqual(lowSpeed.rate1BankDeg, 18.2, accuracy: 1.0)
        XCTAssertFalse(lowSpeed.exceeds25Deg)

        let midSpeed = AviationMath.turnPerformance(tasKt: 200)
        XCTAssertTrue(midSpeed.exceeds25Deg)
        XCTAssertNotNil(midSpeed.warningText)

        let highSpeed = AviationMath.turnPerformance(tasKt: 260)
        XCTAssertTrue(highSpeed.exceeds30Deg)
        XCTAssertGreaterThan(highSpeed.turnRadiusNM, 1.0)
    }

    // 9. Cold Weather Altimetry (ICAO Doc 8168 <=10 ft vs table) (>=3 checks)
    func testColdWeatherAltimetryICAODoc8168() {
        let c1 = AviationMath.coldWeatherCorrection(indicatedAltitudeFt: 1000, aerodromeElevationFt: 0, aerodromeTempC: -30)
        XCTAssertEqual(c1.correctionFt, 190.0, accuracy: 10.0)

        let c2 = AviationMath.coldWeatherCorrection(indicatedAltitudeFt: 5000, aerodromeElevationFt: 0, aerodromeTempC: -30)
        XCTAssertEqual(c2.correctionFt, 940.0, accuracy: 10.0)

        let c3 = AviationMath.coldWeatherCorrection(indicatedAltitudeFt: 1000, aerodromeElevationFt: 0, aerodromeTempC: -10)
        XCTAssertEqual(c3.correctionFt, 100.0, accuracy: 10.0)

        let isa = AviationMath.coldWeatherCorrection(indicatedAltitudeFt: 2000, aerodromeElevationFt: 0, aerodromeTempC: 15)
        XCTAssertEqual(isa.correctionFt, 0.0, accuracy: 0.1)
    }

    // 10. Holding Pattern (70° + ±5° Flex) (>=3 checks)
    func testHoldingPatternEntry() {
        let direct = AviationMath.holdingEntry(inboundCourseDeg: 360, aircraftHeadingDeg: 360, turnDirection: .right)
        XCTAssertEqual(direct.primaryEntry, .direct)

        let parallel = AviationMath.holdingEntry(inboundCourseDeg: 360, aircraftHeadingDeg: 135, turnDirection: .right)
        XCTAssertEqual(parallel.primaryEntry, .parallel)

        let teardrop = AviationMath.holdingEntry(inboundCourseDeg: 360, aircraftHeadingDeg: 215, turnDirection: .right)
        XCTAssertEqual(teardrop.primaryEntry, .teardrop)

        let flexBoundary = AviationMath.holdingEntry(inboundCourseDeg: 360, aircraftHeadingDeg: 68, turnDirection: .right)
        XCTAssertEqual(flexBoundary.primaryEntry, .direct)
        XCTAssertEqual(flexBoundary.alternateFlexEntry, .parallel)

        let leftTeardrop = AviationMath.holdingEntry(inboundCourseDeg: 360, aircraftHeadingDeg: 150, turnDirection: .left)
        XCTAssertEqual(leftTeardrop.primaryEntry, .teardrop)
    }

    // 11. Density Altitude (>=3 checks)
    func testDensityAltitude() {
        let std = AviationMath.densityAltitude(fieldElevationFt: 0, qnhHPa: 1013.25, oatC: 15)
        XCTAssertEqual(std.pressureAltitudeFt, 0.0, accuracy: 5.0)
        XCTAssertEqual(std.densityAltitudeFt, 0.0, accuracy: 15.0)

        let hotHigh = AviationMath.densityAltitude(fieldElevationFt: 5000, qnhHPa: 1013.25, oatC: 30)
        XCTAssertEqual(hotHigh.isaDeviationC, 24.9, accuracy: 0.5)
        XCTAssertEqual(hotHigh.densityAltitudeFt, 7958.0, accuracy: 120.0)

        let lowPressure = AviationMath.densityAltitude(fieldElevationFt: 1000, qnhHPa: 993.25, oatC: 25)
        XCTAssertGreaterThan(lowPressure.pressureAltitudeFt, 1500.0)
        XCTAssertGreaterThan(lowPressure.densityAltitudeFt, 2500.0)
    }
}
