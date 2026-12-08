import Foundation

enum CrewLogRole: String, CaseIterable, Codable, Sendable, Identifiable {
    case pic
    case sic
    case relief
    case instructor

    var id: String { rawValue }

    var shortCode: String {
        switch self {
        case .pic: return "PIC"
        case .sic: return "SIC"
        case .relief: return "REL"
        case .instructor: return "INST"
        }
    }

    var displayTitle: String {
        switch self {
        case .pic: return "PIC (Captain)"
        case .sic: return "SIC (First Officer)"
        case .relief: return "Relief Crew"
        case .instructor: return "Instructor / Examiner"
        }
    }
}

struct LogbookEntry: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var date: Date
    var flightNumber: String
    var aircraftType: String
    var registration: String
    var departureCode: String
    var arrivalCode: String
    var outTimeText: String
    var inTimeText: String
    var blockMinutes: Int
    var inSeatMinutes: Int
    var picMinutes: Int
    var nightMinutes: Int
    var role: CrewLogRole
    var picName: String
    var dayTakeoffs: Int
    var nightTakeoffs: Int
    var dayLandings: Int
    var nightLandings: Int
    var copiedToPaper: Bool
    var remarks: String
    var linkedSectorID: UUID?

    init(
        id: UUID = UUID(),
        date: Date,
        flightNumber: String,
        aircraftType: String,
        registration: String,
        departureCode: String,
        arrivalCode: String,
        outTimeText: String,
        inTimeText: String,
        blockMinutes: Int,
        inSeatMinutes: Int,
        picMinutes: Int,
        nightMinutes: Int,
        role: CrewLogRole = .sic,
        picName: String = "",
        dayTakeoffs: Int = 0,
        nightTakeoffs: Int = 0,
        dayLandings: Int = 0,
        nightLandings: Int = 0,
        copiedToPaper: Bool = false,
        remarks: String = "",
        linkedSectorID: UUID? = nil
    ) {
        self.id = id
        self.date = date
        self.flightNumber = flightNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.aircraftType = aircraftType.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.registration = registration.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.departureCode = AirportDatabase.iataCode(for: departureCode)
        self.arrivalCode = AirportDatabase.iataCode(for: arrivalCode)
        self.outTimeText = outTimeText
        self.inTimeText = inTimeText
        self.blockMinutes = max(0, blockMinutes)
        self.inSeatMinutes = max(0, inSeatMinutes)
        self.picMinutes = max(0, picMinutes)
        self.nightMinutes = max(0, nightMinutes)
        self.role = role
        self.picName = picName
        self.dayTakeoffs = max(0, dayTakeoffs)
        self.nightTakeoffs = max(0, nightTakeoffs)
        self.dayLandings = max(0, dayLandings)
        self.nightLandings = max(0, nightLandings)
        self.copiedToPaper = copiedToPaper
        self.remarks = remarks
        self.linkedSectorID = linkedSectorID
    }

    static func formatMinutes(_ minutes: Int) -> String {
        let clamped = max(0, minutes)
        let h = clamped / 60
        let m = clamped % 60
        return String(format: "%02d:%02d", h, m)
    }

    static func minutesBetween(outHHMM: String, inHHMM: String) -> Int? {
        guard let outM = parseClockMinutes(outHHMM), let inM = parseClockMinutes(inHHMM) else {
            return nil
        }
        if inM >= outM {
            return inM - outM
        }
        return (1440 - outM) + inM
    }

    private static func parseClockMinutes(_ text: String) -> Int? {
        let digits = text.filter { $0.isNumber }
        guard digits.count == 4, let val = Int(digits) else { return nil }
        let h = val / 100
        let m = val % 100
        guard (0...23).contains(h), (0...59).contains(m) else { return nil }
        return h * 60 + m
    }
}

struct LogbookPageTotals: Identifiable, Equatable, Sendable {
    var id: Int { pageIndex }
    let pageIndex: Int
    let entries: [LogbookEntry]
    let broughtForwardBlock: Int
    let broughtForwardPIC: Int
    let broughtForwardNight: Int
    let pageBlock: Int
    let pagePIC: Int
    let pageNight: Int
    let carriedForwardBlock: Int
    let carriedForwardPIC: Int
    let carriedForwardNight: Int
    let pageDayTO: Int
    let pageNightTO: Int
    let pageDayLdg: Int
    let pageNightLdg: Int
}

enum LogbookPagination {
    static func paginate(_ entries: [LogbookEntry], pageSize: Int = 12) -> [LogbookPageTotals] {
        let safeSize = max(1, pageSize)
        let sorted = entries.sorted { $0.date < $1.date }
        guard !sorted.isEmpty else {
            return [
                LogbookPageTotals(
                    pageIndex: 0,
                    entries: [],
                    broughtForwardBlock: 0,
                    broughtForwardPIC: 0,
                    broughtForwardNight: 0,
                    pageBlock: 0,
                    pagePIC: 0,
                    pageNight: 0,
                    carriedForwardBlock: 0,
                    carriedForwardPIC: 0,
                    carriedForwardNight: 0,
                    pageDayTO: 0,
                    pageNightTO: 0,
                    pageDayLdg: 0,
                    pageNightLdg: 0
                )
            ]
        }

        var pages: [LogbookPageTotals] = []
        var bfBlock = 0
        var bfPIC = 0
        var bfNight = 0
        var idx = 0
        var pageIndex = 0

        while idx < sorted.count {
            let end = min(idx + safeSize, sorted.count)
            let slice = Array(sorted[idx..<end])
            let pBlock = slice.reduce(0) { $0 + $1.blockMinutes }
            let pPIC = slice.reduce(0) { $0 + $1.picMinutes }
            let pNight = slice.reduce(0) { $0 + $1.nightMinutes }
            let pDayTO = slice.reduce(0) { $0 + $1.dayTakeoffs }
            let pNightTO = slice.reduce(0) { $0 + $1.nightTakeoffs }
            let pDayLdg = slice.reduce(0) { $0 + $1.dayLandings }
            let pNightLdg = slice.reduce(0) { $0 + $1.nightLandings }

            let cfBlock = bfBlock + pBlock
            let cfPIC = bfPIC + pPIC
            let cfNight = bfNight + pNight

            pages.append(
                LogbookPageTotals(
                    pageIndex: pageIndex,
                    entries: slice,
                    broughtForwardBlock: bfBlock,
                    broughtForwardPIC: bfPIC,
                    broughtForwardNight: bfNight,
                    pageBlock: pBlock,
                    pagePIC: pPIC,
                    pageNight: pNight,
                    carriedForwardBlock: cfBlock,
                    carriedForwardPIC: cfPIC,
                    carriedForwardNight: cfNight,
                    pageDayTO: pDayTO,
                    pageNightTO: pNightTO,
                    pageDayLdg: pDayLdg,
                    pageNightLdg: pNightLdg
                )
            )

            bfBlock = cfBlock
            bfPIC = cfPIC
            bfNight = cfNight
            idx = end
            pageIndex += 1
        }

        return pages
    }
}

enum LogbookCSVExporter {
    static func exportCSV(entries: [LogbookEntry]) -> String {
        let sorted = entries.sorted { $0.date < $1.date }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"

        var lines = [
            "Date,Flight,Type,Reg,DEP,ARR,OUT,IN,BlockMin,BlockHHMM,InSeatMin,Role,PICName,PICMin,NightMin,DayTO,NightTO,DayLdg,NightLdg,CopiedToPaper,Remarks"
        ]
        for e in sorted {
            let fields: [String] = [
                df.string(from: e.date),
                e.flightNumber,
                e.aircraftType,
                e.registration,
                e.departureCode,
                e.arrivalCode,
                e.outTimeText,
                e.inTimeText,
                "\(e.blockMinutes)",
                LogbookEntry.formatMinutes(e.blockMinutes),
                "\(e.inSeatMinutes)",
                e.role.shortCode,
                e.picName,
                "\(e.picMinutes)",
                "\(e.nightMinutes)",
                "\(e.dayTakeoffs)",
                "\(e.nightTakeoffs)",
                "\(e.dayLandings)",
                "\(e.nightLandings)",
                e.copiedToPaper ? "YES" : "NO",
                e.remarks
            ]
            lines.append(fields.map(escapeCSV).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            let doubled = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(doubled)\""
        }
        return value
    }
}
