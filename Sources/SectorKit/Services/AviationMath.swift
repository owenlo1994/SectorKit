import Foundation

enum AviationMath {
    // MARK: - 1. Crosswind & Exact Wind Correction Angle (WCA)

    struct CrosswindResult: Equatable, Sendable {
        let headwindKt: Double
        let crosswindKt: Double
        let absCrosswindKt: Double
        let isTailwind: Bool
        let wcaDegrees: Double?
    }

    static func normalize360(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }

    static func normalizeSigned180(_ degrees: Double) -> Double {
        var d = normalize360(degrees)
        if d > 180.0 { d -= 360.0 }
        return d
    }

    static func crosswind(
        windDirectionDeg: Double,
        windSpeedKt: Double,
        runwayHeadingDeg: Double,
        tasKt: Double? = nil
    ) -> CrosswindResult {
        let speed = max(0.0, windSpeedKt)
        let angleDeg = normalizeSigned180(windDirectionDeg - runwayHeadingDeg)
        let angleRad = angleDeg * .pi / 180.0
        let hw = speed * cos(angleRad)
        let xw = speed * sin(angleRad)

        var wca: Double?
        if let tas = tasKt, tas > 0 {
            let ratio = xw / tas
            if (-1.0...1.0).contains(ratio) {
                wca = asin(ratio) * 180.0 / .pi
            }
        }

        return CrosswindResult(
            headwindKt: hw,
            crosswindKt: xw,
            absCrosswindKt: abs(xw),
            isTailwind: hw < -0.05,
            wcaDegrees: wca
        )
    }

    // MARK: - 2. Curfew Margin

    struct CurfewResult: Equatable, Sendable {
        let minutesUntilCurfew: Int
        let isBreached: Bool
        let statusText: String
    }

    static func curfewMargin(
        estimatedArrival: Date,
        curfewLocalHour: Int,
        curfewLocalMinute: Int,
        airportTimeZone: TimeZone
    ) -> CurfewResult {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = airportTimeZone
        let baseDay = cal.startOfDay(for: estimatedArrival)

        var bestDeltaSeconds: TimeInterval = .greatestFiniteMagnitude
        for offsetDays in [-1, 0, 1] {
            guard let day = cal.date(byAdding: .day, value: offsetDays, to: baseDay),
                  let candidate = cal.date(
                      bySettingHour: curfewLocalHour,
                      minute: curfewLocalMinute,
                      second: 0,
                      of: day
                  ) else {
                continue
            }
            let delta = candidate.timeIntervalSince(estimatedArrival)
            if abs(delta) < abs(bestDeltaSeconds) {
                bestDeltaSeconds = delta
            }
        }

        let minutes = Int((bestDeltaSeconds / 60.0).rounded())
        let breached = minutes < 0
        let absMin = abs(minutes)
        let h = absMin / 60
        let m = absMin % 60
        let formatted = String(format: "%dh %02dm", h, m)
        let statusText = breached
            ? "Curfew exceeded by \(formatted)"
            : "\(formatted) before curfew"

        return CurfewResult(
            minutesUntilCurfew: minutes,
            isBreached: breached,
            statusText: statusText
        )
    }

    // MARK: - 3. Timezone Conversion (DST-Safe)

    struct TimezoneConversion: Equatable, Sendable {
        let ianaIdentifier: String
        let utcOffsetSeconds: Int
        let utcOffsetFormatted: String
        let isDST: Bool
        let zuluText: String
        let localText: String
    }

    static func convertTimezone(date: Date, timeZoneID: String) -> TimezoneConversion? {
        guard let tz = TimeZone(identifier: timeZoneID) else { return nil }
        let offset = tz.secondsFromGMT(for: date)
        let sign = offset >= 0 ? "+" : "-"
        let absOff = abs(offset)
        let hours = absOff / 3600
        let mins = (absOff % 3600) / 60
        let offsetStr = mins == 0
            ? String(format: "UTC%@%d", sign, hours)
            : String(format: "UTC%@%d:%02d", sign, hours, mins)

        let zuluFmt = DateFormatter()
        zuluFmt.locale = Locale(identifier: "en_US_POSIX")
        zuluFmt.timeZone = TimeZone(secondsFromGMT: 0)
        zuluFmt.dateFormat = "yyyy-MM-dd HH:mm 'Z'"

        let localFmt = DateFormatter()
        localFmt.locale = Locale(identifier: "en_US_POSIX")
        localFmt.timeZone = tz
        localFmt.dateFormat = "yyyy-MM-dd HH:mm"

        return TimezoneConversion(
            ianaIdentifier: tz.identifier,
            utcOffsetSeconds: offset,
            utcOffsetFormatted: offsetStr,
            isDST: tz.isDaylightSavingTime(for: date),
            zuluText: zuluFmt.string(from: date),
            localText: localFmt.string(from: date)
        )
    }

    // MARK: - 4. Distance & Time/Speed/Distance

    enum DistanceUnit: String, CaseIterable, Identifiable, Sendable {
        case nm, km, sm, ft, m

        var id: String { rawValue }

        var displayLabel: String {
            switch self {
            case .nm: return "NM"
            case .km: return "km"
            case .sm: return "SM"
            case .ft: return "ft"
            case .m: return "m"
            }
        }

        fileprivate var metersPerUnit: Double {
            switch self {
            case .nm: return 1852.0
            case .km: return 1000.0
            case .sm: return 1609.344
            case .ft: return 0.3048
            case .m: return 1.0
            }
        }
    }

    static func convertDistance(_ value: Double, from: DistanceUnit, to: DistanceUnit) -> Double {
        let meters = value * from.metersPerUnit
        return meters / to.metersPerUnit
    }

    static func timeMinutes(distanceNM: Double, groundSpeedKt: Double) -> Double? {
        guard groundSpeedKt > 0, distanceNM >= 0 else { return nil }
        return (distanceNM / groundSpeedKt) * 60.0
    }

    static func distanceNM(groundSpeedKt: Double, minutes: Double) -> Double {
        max(0.0, groundSpeedKt) * max(0.0, minutes) / 60.0
    }

    static func groundSpeedKt(distanceNM: Double, minutes: Double) -> Double? {
        guard minutes > 0, distanceNM >= 0 else { return nil }
        return (distanceNM / minutes) * 60.0
    }

    // MARK: - 5. Fuel Units + Specific Gravity

    enum FuelUnit: String, CaseIterable, Identifiable, Sendable {
        case kg, lb, liters, usg

        var id: String { rawValue }

        var displayLabel: String {
            switch self {
            case .kg: return "kg"
            case .lb: return "lb"
            case .liters: return "L"
            case .usg: return "USG"
            }
        }
    }

    static func convertFuel(
        _ value: Double,
        from: FuelUnit,
        to: FuelUnit,
        specificGravity: Double = 0.80
    ) -> Double {
        let sg = max(0.5, specificGravity)
        let lbPerKg = 2.20462262185
        let litersPerUSG = 3.785411784

        let kg: Double
        switch from {
        case .kg:
            kg = value
        case .lb:
            kg = value / lbPerKg
        case .liters:
            kg = value * sg
        case .usg:
            kg = (value * litersPerUSG) * sg
        }

        switch to {
        case .kg:
            return kg
        case .lb:
            return kg * lbPerKg
        case .liters:
            return kg / sg
        case .usg:
            return (kg / sg) / litersPerUSG
        }
    }

    // MARK: - 6. ILS / PAPI Profile (Widebody Eye-to-GS Offset)

    struct ILSPAPIProfile: Equatable, Sendable {
        let altitudeAboveThresholdFt: Double
        let eyeHeightAboveThresholdFt: Double
        let ilsGlideslopeHeightFt: Double
        let papiDeviationFt: Double
        let requiredFPM: Double
    }

    static func ilsPAPIProfile(
        distanceNM: Double,
        glideslopeDeg: Double = 3.0,
        groundSpeedKt: Double = 140.0,
        eyeToGSOffsetFt: Double = 0.0,
        thresholdCrossingHeightFt: Double = 50.0
    ) -> ILSPAPIProfile {
        let d = max(0.0, distanceNM)
        let rad = glideslopeDeg * .pi / 180.0
        let gsHeight = thresholdCrossingHeightFt + d * 6076.115 * tan(rad)
        let eyeHeight = gsHeight + eyeToGSOffsetFt
        let fpm = requiredFPM(groundSpeedKt: groundSpeedKt, vpaDeg: glideslopeDeg)
        return ILSPAPIProfile(
            altitudeAboveThresholdFt: gsHeight,
            eyeHeightAboveThresholdFt: eyeHeight,
            ilsGlideslopeHeightFt: gsHeight,
            papiDeviationFt: eyeToGSOffsetFt,
            requiredFPM: fpm
        )
    }

    // MARK: - 7. GS & FPM + TOD / VPA

    static func requiredFPM(groundSpeedKt: Double, vpaDeg: Double = 3.0) -> Double {
        let gs = max(0.0, groundSpeedKt)
        let feetPerMinute = (gs * 6076.115) / 60.0
        return feetPerMinute * tan(vpaDeg * .pi / 180.0)
    }

    static func todDistanceNM(altitudeToLoseFt: Double, vpaDeg: Double = 3.0) -> Double {
        let alt = max(0.0, altitudeToLoseFt)
        let tanAngle = tan(max(0.5, vpaDeg) * .pi / 180.0)
        return alt / (6076.115 * tanAngle)
    }

    static func verticalPathAngleDeg(altitudeToLoseFt: Double, distanceNM: Double) -> Double? {
        guard distanceNM > 0, altitudeToLoseFt >= 0 else { return nil }
        return atan(altitudeToLoseFt / (distanceNM * 6076.115)) * 180.0 / .pi
    }

    // MARK: - 8. Turn Radius & Rate 1 Bank Warning

    struct TurnPerformance: Equatable, Sendable {
        let rate1BankDeg: Double
        let appliedBankDeg: Double
        let turnRadiusNM: Double
        let turnRateDegPerSec: Double
        let exceeds25Deg: Bool
        let exceeds30Deg: Bool
        let warningText: String?
    }

    static func turnPerformance(tasKt: Double, customBankDeg: Double? = nil) -> TurnPerformance {
        let tas = max(1.0, tasKt)
        let g = 9.80665
        let speedMS = tas * 1852.0 / 3600.0
        let rate1RadPerSec = 3.0 * .pi / 180.0
        let rate1BankRad = atan((speedMS * rate1RadPerSec) / g)
        let rate1BankDeg = rate1BankRad * 180.0 / .pi

        let appliedBank = max(1.0, customBankDeg ?? rate1BankDeg)
        let appliedBankRad = appliedBank * .pi / 180.0
        let radiusMeters = (speedMS * speedMS) / (g * tan(appliedBankRad))
        let radiusNM = radiusMeters / 1852.0
        let turnRateDegPerSec = (g * tan(appliedBankRad) / speedMS) * 180.0 / .pi

        let over25 = appliedBank > 25.0
        let over30 = appliedBank > 30.0
        let warning: String?
        if over30 {
            warning = "Bank > 30° limit — use 25°/30° max bank (half-rate turn)"
        } else if over25 {
            warning = "Bank > 25° — check airline SOP / high-altitude bank limit"
        } else {
            warning = nil
        }

        return TurnPerformance(
            rate1BankDeg: rate1BankDeg,
            appliedBankDeg: appliedBank,
            turnRadiusNM: radiusNM,
            turnRateDegPerSec: turnRateDegPerSec,
            exceeds25Deg: over25,
            exceeds30Deg: over30,
            warningText: warning
        )
    }

    // MARK: - 9. Cold Weather Altimetry (ICAO Doc 8168 Exact)

    struct ColdWeatherResult: Equatable, Sendable {
        let correctionFt: Double
        let correctedAltitudeFt: Double
        let deltaTempFromISAC: Double
        let isCorrectionRequired: Bool
    }

    static func coldWeatherCorrection(
        indicatedAltitudeFt: Double,
        aerodromeElevationFt: Double,
        aerodromeTempC: Double
    ) -> ColdWeatherResult {
        let lapseRatePerFt = 0.0019812
        let isaSLTempC = 15.0
        let heightAboveAD = max(0.0, indicatedAltitudeFt - aerodromeElevationFt)
        let t0 = aerodromeTempC + lapseRatePerFt * aerodromeElevationFt
        let deltaISA = t0 - isaSLTempC

        let correction: Double
        if t0 < isaSLTempC && heightAboveAD > 0 {
            let denominator = 273.15 + t0 - 0.5 * lapseRatePerFt * (indicatedAltitudeFt + aerodromeElevationFt)
            correction = heightAboveAD * ((isaSLTempC - t0) / max(150.0, denominator))
        } else {
            correction = 0.0
        }

        return ColdWeatherResult(
            correctionFt: correction,
            correctedAltitudeFt: indicatedAltitudeFt + correction,
            deltaTempFromISAC: deltaISA,
            isCorrectionRequired: aerodromeTempC <= 0.0
        )
    }

    // MARK: - 10. Holding Pattern Entry (70° + ±5° Flex)

    enum HoldingTurnDirection: String, CaseIterable, Identifiable, Sendable {
        case right
        case left

        var id: String { rawValue }

        var displayLabel: String {
            self == .right ? "Right Turns (Standard)" : "Left Turns (Non-Standard)"
        }
    }

    enum HoldingEntryType: String, Equatable, Sendable {
        case direct = "Direct"
        case teardrop = "Teardrop (Offset)"
        case parallel = "Parallel"
    }

    struct HoldingEntryResult: Equatable, Sendable {
        let primaryEntry: HoldingEntryType
        let alternateFlexEntry: HoldingEntryType?
        let outboundCourseDeg: Double
        let relativeAngleDeg: Double
    }

    static func holdingEntry(
        inboundCourseDeg: Double,
        aircraftHeadingDeg: Double,
        turnDirection: HoldingTurnDirection = .right
    ) -> HoldingEntryResult {
        let inbound = normalize360(inboundCourseDeg)
        let outbound = normalize360(inbound + 180.0)
        let rawDiff = normalize360(aircraftHeadingDeg - inbound)
        let eff = turnDirection == .right ? rawDiff : normalize360(360.0 - rawDiff)

        let primary: HoldingEntryType
        if eff >= 70.0 && eff < 180.0 {
            primary = .parallel
        } else if eff >= 180.0 && eff < 250.0 {
            primary = .teardrop
        } else {
            primary = .direct
        }

        var flex: HoldingEntryType?
        if abs(eff - 70.0) <= 5.0 {
            flex = (primary == .direct) ? .parallel : .direct
        } else if abs(eff - 180.0) <= 5.0 {
            flex = (primary == .parallel) ? .teardrop : .parallel
        } else if abs(eff - 250.0) <= 5.0 {
            flex = (primary == .teardrop) ? .direct : .teardrop
        }

        return HoldingEntryResult(
            primaryEntry: primary,
            alternateFlexEntry: flex,
            outboundCourseDeg: outbound,
            relativeAngleDeg: eff
        )
    }

    // MARK: - 11. Density Altitude (PA / ISA Dev / DA)

    struct DensityAltitudeResult: Equatable, Sendable {
        let pressureAltitudeFt: Double
        let isaTempC: Double
        let isaDeviationC: Double
        let densityAltitudeFt: Double
    }

    static func densityAltitude(
        fieldElevationFt: Double,
        qnhHPa: Double,
        oatC: Double
    ) -> DensityAltitudeResult {
        let clampedQNH = max(850.0, min(1080.0, qnhHPa))
        let pressureCorrection = (1.0 - pow(clampedQNH / 1013.25, 0.190284)) * 145366.45
        let pa = fieldElevationFt + pressureCorrection
        let isaTemp = 15.0 - 0.0019812 * pa
        let isaDev = oatC - isaTemp
        let da = pa + 118.8 * isaDev

        return DensityAltitudeResult(
            pressureAltitudeFt: pa,
            isaTempC: isaTemp,
            isaDeviationC: isaDev,
            densityAltitudeFt: da
        )
    }
}
