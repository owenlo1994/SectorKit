import Foundation

enum ICSParser {
    static func parse(_ content: String) -> [Sector] {
        let unfolded = unfoldLines(content)
        var sectors: [Sector] = []

        var inEvent = false
        var uid: String?
        var summary: String = ""
        var description: String = ""
        var dtStartRaw: String?
        var dtEndRaw: String?

        for line in unfolded {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == "BEGIN:VEVENT" {
                inEvent = true
                uid = nil
                summary = ""
                description = ""
                dtStartRaw = nil
                dtEndRaw = nil
                continue
            }
            if trimmed == "END:VEVENT" {
                if inEvent, let startStr = dtStartRaw, let std = parseICSTimestamp(startStr) {
                    let sta = dtEndRaw.flatMap(parseICSTimestamp) ?? std.addingTimeInterval(3 * 3600)
                    if let sector = buildSector(
                        uid: uid,
                        summary: summary,
                        description: description,
                        std: std,
                        sta: sta
                    ) {
                        sectors.append(sector)
                    }
                }
                inEvent = false
                continue
            }
            guard inEvent else { continue }

            if trimmed.hasPrefix("UID:") {
                uid = String(trimmed.dropFirst(4))
            } else if trimmed.hasPrefix("SUMMARY:") {
                summary = unescapeICS(String(trimmed.dropFirst(8)))
            } else if trimmed.hasPrefix("DESCRIPTION:") {
                description = unescapeICS(String(trimmed.dropFirst(12)))
            } else if trimmed.hasPrefix("DTSTART") {
                dtStartRaw = trimmed
            } else if trimmed.hasPrefix("DTEND") {
                dtEndRaw = trimmed
            }
        }

        return sectors.sorted { $0.std < $1.std }
    }

    static func reconcile(
        existing: [Sector],
        imported: [Sector],
        skipNonOperating: Bool = false
    ) -> [Sector] {
        var result = existing
        for item in imported {
            if skipNonOperating && !item.dutyType.isOperatingFlight {
                continue
            }
            if let idx = result.firstIndex(where: { existingItem in
                if let extA = existingItem.sourceExternalID, let extB = item.sourceExternalID, !extA.isEmpty, extA == extB {
                    return true
                }
                return existingItem.canonicalKey == item.canonicalKey
            }) {
                if result[idx].isManuallyEdited {
                    continue
                }
                var updated = item
                updated = Sector(
                    id: result[idx].id,
                    serviceDate: item.serviceDate,
                    flightNumber: item.flightNumber,
                    departureCode: item.departureCode,
                    arrivalCode: item.arrivalCode,
                    dutyType: item.dutyType,
                    reportTime: item.reportTime ?? result[idx].reportTime,
                    std: item.std,
                    sta: item.sta,
                    etd: item.etd,
                    actualOut: result[idx].actualOut,
                    actualIn: result[idx].actualIn,
                    aircraftType: item.aircraftType.isEmpty ? result[idx].aircraftType : item.aircraftType,
                    registration: item.registration.isEmpty ? result[idx].registration : item.registration,
                    source: .icsImport,
                    sourceExternalID: item.sourceExternalID,
                    isManuallyEdited: false,
                    notes: item.notes
                )
                result[idx] = updated
            } else {
                result.append(item)
            }
        }
        return result.sorted { $0.std < $1.std }
    }

    static func sampleICSContent() -> String {
        let now = Date()
        let cal = Calendar(identifier: .gregorian)
        let tomorrow = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now))!
        let day2 = cal.date(byAdding: .day, value: 2, to: cal.startOfDay(for: now))!
        let day4 = cal.date(byAdding: .day, value: 4, to: cal.startOfDay(for: now))!

        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyyMMdd'T'HHmmss'Z'"

        let d1Std = tomorrow.addingTimeInterval(2 * 3600) // 02:00Z = 10:00 HKT
        let d1Sta = d1Std.addingTimeInterval(3.5 * 3600)
        let d2Std = day2.addingTimeInterval(7 * 3600)
        let d2Sta = d2Std.addingTimeInterval(4 * 3600)
        let d4Std = day4.addingTimeInterval(1 * 3600)
        let d4Sta = d4Std.addingTimeInterval(4.5 * 3600)

        return """
        BEGIN:VCALENDAR
        VERSION:2.0
        PRODID:-//SectorKit//Sample Crew Roster//EN
        BEGIN:VEVENT
        UID:sample-cx506-hkg-kix
        DTSTART:\(f.string(from: d1Std))
        DTEND:\(f.string(from: d1Sta))
        SUMMARY:CX506 HKG-KIX
        DESCRIPTION:REPORT 00:45Z\\nACFT B77W\\nREG B-KPY
        END:VEVENT
        BEGIN:VEVENT
        UID:sample-cx507-kix-hkg
        DTSTART:\(f.string(from: d2Std))
        DTEND:\(f.string(from: d2Sta))
        SUMMARY:CX507 KIX-HKG
        DESCRIPTION:REPORT 05:45Z\\nACFT B77W\\nREG B-KPY
        END:VEVENT
        BEGIN:VEVENT
        UID:sample-cx520-hkg-nrt
        DTSTART:\(f.string(from: d4Std))
        DTEND:\(f.string(from: d4Sta))
        SUMMARY:CX520 HKG-NRT
        DESCRIPTION:REPORT 23:45Z-1D\\nACFT A359
        END:VEVENT
        END:VCALENDAR
        """
    }

    private static func unfoldLines(_ text: String) -> [String] {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        var result: [String] = []
        for rawLine in normalized.components(separatedBy: "\n") {
            if (rawLine.hasPrefix(" ") || rawLine.hasPrefix("\t")), !result.isEmpty {
                result[result.count - 1] += String(rawLine.dropFirst())
            } else {
                result.append(rawLine)
            }
        }
        return result
    }

    private static func parseICSTimestamp(_ line: String) -> Date? {
        guard let colonIdx = line.firstIndex(of: ":") else { return nil }
        let meta = String(line[..<colonIdx])
        let value = String(line[line.index(after: colonIdx)...]).trimmingCharacters(in: .whitespacesAndNewlines)

        var tz = TimeZone(secondsFromGMT: 0)!
        if let tzRange = meta.range(of: "TZID=") {
            let tzID = String(meta[tzRange.upperBound...]).split(separator: ";").first.map(String.init) ?? ""
            if let resolved = TimeZone(identifier: tzID) {
                tz = resolved
            }
        }

        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        if value.hasSuffix("Z") {
            fmt.timeZone = TimeZone(secondsFromGMT: 0)
            fmt.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
            if let d = fmt.date(from: value) { return d }
            fmt.dateFormat = "yyyyMMdd'T'HHmm'Z'"
            return fmt.date(from: value)
        } else if value.contains("T") {
            fmt.timeZone = tz
            fmt.dateFormat = "yyyyMMdd'T'HHmmss"
            if let d = fmt.date(from: value) { return d }
            fmt.dateFormat = "yyyyMMdd'T'HHmm"
            return fmt.date(from: value)
        } else {
            fmt.timeZone = tz
            fmt.dateFormat = "yyyyMMdd"
            return fmt.date(from: value)
        }
    }

    private static func buildSector(
        uid: String?,
        summary: String,
        description: String,
        std: Date,
        sta: Date
    ) -> Sector? {
        let combined = "\(summary) \(description)".uppercased()

        let dutyType: DutyType
        if combined.contains("STANDBY") || combined.contains("SBY") || combined.contains("RESV") {
            dutyType = .standby
        } else if combined.contains("LEAVE") || combined.contains("DAY OFF") || combined.contains("OFF DUTY") {
            dutyType = .leave
        } else if combined.contains("DEADHEAD") || combined.contains("DH ") || combined.contains("POSITION") {
            dutyType = .positioning
        } else {
            dutyType = .flight
        }

        let routeCodes = extractRouteCodes(from: summary) ?? extractRouteCodes(from: description)
        let dep = routeCodes?.0 ?? "HKG"
        let arr = routeCodes?.1 ?? (dutyType == .flight ? "KIX" : dep)

        let flightNum = extractFlightNumber(from: summary) ?? extractFlightNumber(from: description) ?? (dutyType == .flight ? "FLT" : dutyType.displayName.uppercased())
        let reportTime = extractExplicitReportTime(from: description, relativeTo: std)
        let aircraft = extractTagValue("ACFT", in: description) ?? ""
        let reg = extractTagValue("REG", in: description) ?? ""

        return Sector(
            serviceDate: std,
            flightNumber: flightNum,
            departureCode: dep,
            arrivalCode: arr,
            dutyType: dutyType,
            reportTime: reportTime,
            std: std,
            sta: sta,
            aircraftType: aircraft,
            registration: reg,
            source: .icsImport,
            sourceExternalID: uid,
            isManuallyEdited: false,
            notes: description
        )
    }

    private static func extractRouteCodes(from text: String) -> (String, String)? {
        let pattern = #"\b([A-Z]{3,4})\s*(?:-|->|TO|/)\s*([A-Z]{3,4})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let upper = text.uppercased()
        let range = NSRange(upper.startIndex..., in: upper)
        guard let match = regex.firstMatch(in: upper, range: range),
              let r1 = Range(match.range(at: 1), in: upper),
              let r2 = Range(match.range(at: 2), in: upper) else {
            return nil
        }
        return (String(upper[r1]), String(upper[r2]))
    }

    private static func extractFlightNumber(from text: String) -> String? {
        let pattern = #"\b([A-Z]{2,3}\d{1,4})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let upper = text.uppercased()
        let range = NSRange(upper.startIndex..., in: upper)
        guard let match = regex.firstMatch(in: upper, range: range),
              let r1 = Range(match.range(at: 1), in: upper) else {
            return nil
        }
        return String(upper[r1])
    }

    private static func extractExplicitReportTime(from description: String, relativeTo std: Date) -> Date? {
        let pattern = #"(?:REPORT|SIGN[- ]?ON|CI)\s*[:=]?\s*(\d{2}):?(\d{2})Z?(-1D)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(description.startIndex..., in: description)
        guard let match = regex.firstMatch(in: description, range: range),
              let hrR = Range(match.range(at: 1), in: description),
              let minR = Range(match.range(at: 2), in: description),
              let hour = Int(description[hrR]),
              let minute = Int(description[minR]),
              (0...23).contains(hour), (0...59).contains(minute) else {
            return nil
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var day = cal.startOfDay(for: std)
        if match.range(at: 3).location != NSNotFound {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        guard var candidate = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day) else {
            return nil
        }
        if candidate > std && match.range(at: 3).location == NSNotFound {
            candidate = cal.date(byAdding: .day, value: -1, to: candidate) ?? candidate
        }
        return candidate
    }

    private static func extractTagValue(_ tag: String, in text: String) -> String? {
        let pattern = "\(tag)\\s+([A-Z0-9-]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let r1 = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[r1]).uppercased()
    }

    private static func unescapeICS(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
    }
}

enum FamilyRosterExporter {
    static func familySummaryText(sectors: [Sector], homeTimeZone: TimeZone) -> String {
        let operating = sectors.filter { $0.dutyType.isOperatingFlight }.sorted { $0.std < $1.std }
        guard !operating.isEmpty else {
            return "No upcoming operating trips scheduled."
        }

        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = homeTimeZone
        fmt.dateFormat = "EEE d MMM HH:mm"

        return operating.map { sector in
            let depCity = AirportDatabase.plainCityName(for: sector.departureCode)
            let arrCity = AirportDatabase.plainCityName(for: sector.arrivalCode)
            let leaveText = fmt.string(from: sector.std)
            let backText = fmt.string(from: sector.sta)
            return "\(depCity) to \(arrCity) · Leave \(leaveText) · Arrive \(backText)"
        }.joined(separator: "\n")
    }

    static func familyICS(sectors: [Sector], homeTimeZone: TimeZone) -> String {
        let operating = sectors.filter { $0.dutyType.isOperatingFlight }.sorted { $0.std < $1.std }
        let utcFmt = DateFormatter()
        utcFmt.locale = Locale(identifier: "en_US_POSIX")
        utcFmt.timeZone = TimeZone(secondsFromGMT: 0)
        utcFmt.dateFormat = "yyyyMMdd'T'HHmmss'Z'"

        let homeFmt = DateFormatter()
        homeFmt.locale = Locale(identifier: "en_US_POSIX")
        homeFmt.timeZone = homeTimeZone
        homeFmt.dateFormat = "EEE HH:mm"

        var lines = [
            "BEGIN:VCALENDAR",
            "VERSION:2.0",
            "PRODID:-//SectorKit//Family Roster Export//EN",
            "CALSCALE:GREGORIAN"
        ]

        for sector in operating {
            let city = AirportDatabase.plainCityName(for: sector.arrivalCode)
            let depCity = AirportDatabase.plainCityName(for: sector.departureCode)
            let backLocal = homeFmt.string(from: sector.sta)
            let summary = "Away: \(city) · Back \(backLocal)"
            let desc = "From \(depCity) to \(city) (Home Local Time: \(homeTimeZone.identifier))"
            lines.append("BEGIN:VEVENT")
            lines.append("UID:family-\(sector.id.uuidString)")
            lines.append("DTSTART:\(utcFmt.string(from: sector.std))")
            lines.append("DTEND:\(utcFmt.string(from: sector.sta))")
            lines.append("SUMMARY:\(summary)")
            lines.append("DESCRIPTION:\(desc)")
            lines.append("END:VEVENT")
        }

        lines.append("END:VCALENDAR")
        return lines.joined(separator: "\r\n") + "\r\n"
    }
}
