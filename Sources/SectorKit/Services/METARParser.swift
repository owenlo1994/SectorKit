import Foundation

enum FlightCategory: String, Codable, Equatable, Sendable {
    case vfr = "VFR"
    case mvfr = "MVFR"
    case ifr = "IFR"
    case lifr = "LIFR"
    case unknown = "N/A"
}

struct DecodedWeatherReport: Codable, Equatable, Sendable {
    let raw: String
    let stationICAO: String
    let observationTimeZ: String?
    let windSummary: String
    let windDirectionDeg: Int?
    let windSpeedKt: Int?
    let windGustKt: Int?
    let isVariableWind: Bool
    let visibilitySummary: String
    let ceilingFt: Int?
    let cloudsSummary: String
    let weatherPhenomena: [String]
    let temperatureC: Int?
    let dewpointC: Int?
    let qnhSummary: String
    let flightCategory: FlightCategory
    let workloadCue: String
    let isElevatedWorkload: Bool
    let isSnowtam: Bool
}

enum METARParser {
    static func decode(_ rawInput: String) -> DecodedWeatherReport {
        let trimmed = rawInput
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\n", with: " ")
        let upper = trimmed.uppercased()
        let tokens = upper.split(whereSeparator: \.isWhitespace).map(String.init)

        let isSnowtam = upper.contains("SNOWTAM") || tokens.contains(where: { $0.hasPrefix("R") && $0.contains("/") && $0.count >= 8 })

        var station = "----"
        for tok in tokens {
            if tok == "METAR" || tok == "SPECI" || tok == "TAF" || tok == "AMD" || tok == "COR" || tok == "SNOWTAM" {
                continue
            }
            if tok.count == 4 && tok.allSatisfy({ $0.isLetter }) {
                station = tok
                break
            }
        }

        let obsTime = tokens.first(where: { $0.count == 7 && $0.hasSuffix("Z") && $0.dropLast().allSatisfy(\.isNumber) })

        // Wind token e.g. 07018G28KT, VRB04KT, 24012MPS
        var windSummary = "Calm / Unknown"
        var windDir: Int?
        var windSpd: Int?
        var windGust: Int?
        var isVrb = false

        for tok in tokens {
            if tok.hasSuffix("KT") || tok.hasSuffix("MPS") {
                let unit = tok.hasSuffix("KT") ? "kt" : "m/s"
                let core = String(tok.dropLast(tok.hasSuffix("KT") ? 2 : 3))
                if core.hasPrefix("VRB"), let spd = Int(core.dropFirst(3).split(separator: "G").first ?? "") {
                    isVrb = true
                    windSpd = spd
                    windSummary = "VRB at \(spd) \(unit)"
                    break
                } else if core.count >= 5 {
                    let dirStr = String(core.prefix(3))
                    let rem = String(core.dropFirst(3))
                    if let d = Int(dirStr) {
                        let parts = rem.split(separator: "G")
                        if let s = parts.first.flatMap({ Int($0) }) {
                            windDir = d
                            windSpd = s
                            if parts.count > 1, let g = Int(parts[1]) {
                                windGust = g
                                windSummary = String(format: "%03d° at %dG%d %@", d, s, g, unit)
                            } else {
                                windSummary = String(format: "%03d° at %d %@", d, s, unit)
                            }
                            break
                        }
                    }
                }
            }
        }

        // Visibility
        var visSummary = "CAVOK / >=10 km"
        var visMeters: Int?
        if tokens.contains("CAVOK") {
            visMeters = 10000
            visSummary = "CAVOK (>=10 km)"
        } else if let visTok = tokens.first(where: { $0.count == 4 && $0.allSatisfy(\.isNumber) }) {
            if let v = Int(visTok) {
                visMeters = v
                visSummary = v == 9999 ? ">=10 km" : "\(v) m"
            }
        } else if let smTok = tokens.first(where: { $0.hasSuffix("SM") }) {
            visSummary = smTok
            let numStr = smTok.replacingOccurrences(of: "SM", with: "").replacingOccurrences(of: "P", with: "")
            if let sm = Double(numStr) {
                visMeters = Int(sm * 1609.34)
            } else if smTok.contains("/") {
                visMeters = 800
            }
        }

        // Clouds & Ceiling
        var cloudParts: [String] = []
        var minCeilingFt: Int?
        for tok in tokens {
            let prefixes = ["FEW", "SCT", "BKN", "OVC", "VV"]
            if let p = prefixes.first(where: { tok.hasPrefix($0) }) {
                let digits = String(tok.dropFirst(p.count).prefix(3))
                if digits.count == 3, let hundreds = Int(digits) {
                    let ft = hundreds * 100
                    cloudParts.append("\(p) \(ft) ft")
                    if p == "BKN" || p == "OVC" || p == "VV" {
                        if let current = minCeilingFt {
                            minCeilingFt = min(current, ft)
                        } else {
                            minCeilingFt = ft
                        }
                    }
                } else {
                    cloudParts.append(tok)
                }
            } else if tok == "NSC" || tok == "NCD" || tok == "SKC" || tok == "CLR" {
                cloudParts.append(tok)
            }
        }
        let cloudsSummary = cloudParts.isEmpty ? (tokens.contains("CAVOK") ? "Clear below 5,000 ft" : "None reported") : cloudParts.joined(separator: ", ")

        // Significant weather phenomena
        let wxCodes: [(String, String)] = [
            ("TS", "Thunderstorm"), ("CB", "Cumulonimbus"), ("SHRA", "Rain Showers"),
            ("+RA", "Heavy Rain"), ("RA", "Rain"), ("FZRA", "Freezing Rain"),
            ("DZ", "Drizzle"), ("SN", "Snow"), ("FG", "Fog"), ("BR", "Mist"),
            ("HZ", "Haze"), ("WS", "Wind Shear"), ("SQ", "Squalls"), ("GR", "Hail")
        ]
        var phenomena: [String] = []
        for tok in tokens {
            for (code, label) in wxCodes where tok.contains(code) && tok.count <= 6 {
                if !phenomena.contains(label) {
                    phenomena.append(label)
                }
            }
        }

        // Temp / Dewpoint e.g. 24/19 or M05/M08
        var tempC: Int?
        var dewC: Int?
        for tok in tokens {
            let parts = tok.split(separator: "/")
            if parts.count == 2,
               let t = parseMetarTemp(String(parts[0])),
               let d = parseMetarTemp(String(parts[1])) {
                tempC = t
                dewC = d
                break
            }
        }

        // QNH / Altimeter
        var qnhSummary = "—"
        for tok in tokens {
            if tok.hasPrefix("Q"), tok.count == 5, let q = Int(tok.dropFirst()) {
                qnhSummary = "\(q) hPa"
                break
            } else if tok.hasPrefix("A"), tok.count == 5, let a = Int(tok.dropFirst()) {
                qnhSummary = String(format: "%.2f inHg", Double(a) / 100.0)
                break
            }
        }

        // Flight Category
        let category = computeCategory(ceilingFt: minCeilingFt, visMeters: visMeters)

        // Plain-language AWC workload cue
        let (cue, elevated) = buildWorkloadCue(
            category: category,
            windSpd: windSpd,
            windGust: windGust,
            phenomena: phenomena,
            isSnowtam: isSnowtam,
            tempC: tempC
        )

        return DecodedWeatherReport(
            raw: trimmed,
            stationICAO: station,
            observationTimeZ: obsTime,
            windSummary: windSummary,
            windDirectionDeg: windDir,
            windSpeedKt: windSpd,
            windGustKt: windGust,
            isVariableWind: isVrb,
            visibilitySummary: visSummary,
            ceilingFt: minCeilingFt,
            cloudsSummary: cloudsSummary,
            weatherPhenomena: phenomena,
            temperatureC: tempC,
            dewpointC: dewC,
            qnhSummary: qnhSummary,
            flightCategory: category,
            workloadCue: cue,
            isElevatedWorkload: elevated,
            isSnowtam: isSnowtam
        )
    }

    private static func parseMetarTemp(_ token: String) -> Int? {
        if token.hasPrefix("M"), let v = Int(token.dropFirst()) {
            return -v
        }
        if token.allSatisfy(\.isNumber), !token.isEmpty, token.count <= 2 {
            return Int(token)
        }
        return nil
    }

    private static func computeCategory(ceilingFt: Int?, visMeters: Int?) -> FlightCategory {
        if ceilingFt == nil && visMeters == nil { return .unknown }
        let c = ceilingFt ?? 99999
        let v = visMeters ?? 99999
        if c < 500 || v < 1600 { return .lifr }
        if c < 1000 || v < 5000 { return .ifr }
        if c <= 3000 || v <= 8000 { return .mvfr }
        return .vfr
    }

    private static func buildWorkloadCue(
        category: FlightCategory,
        windSpd: Int?,
        windGust: Int?,
        phenomena: [String],
        isSnowtam: Bool,
        tempC: Int?
    ) -> (String, Bool) {
        var alerts: [String] = []
        if isSnowtam { alerts.append("SNOWTAM runway surface check") }
        if phenomena.contains("Thunderstorm") || phenomena.contains("Cumulonimbus") {
            alerts.append("Convective / TS nearby")
        }
        if phenomena.contains("Wind Shear") {
            alerts.append("Low-level wind shear")
        }
        if phenomena.contains("Freezing Rain") || phenomena.contains("Snow") || (tempC ?? 15) <= 0 {
            alerts.append("Cold ops / anti-ice check")
        }
        if let g = windGust, g >= 25 {
            alerts.append("Gusts \(g) kt")
        } else if let s = windSpd, s >= 20 {
            alerts.append("Strong wind \(s) kt")
        }
        if category == .ifr || category == .lifr {
            alerts.append("\(category.rawValue) minima")
        } else if category == .mvfr && alerts.isEmpty {
            alerts.append("MVFR ceiling/vis")
        }

        if alerts.isEmpty {
            return ("Routine VFR · Low weather workload", false)
        }
        return (alerts.joined(separator: " · "), true)
    }
}
