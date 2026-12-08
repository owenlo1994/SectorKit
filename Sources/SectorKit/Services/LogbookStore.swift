import Foundation
import Observation

@MainActor
@Observable
final class LogbookStore {
    var entries: [LogbookEntry] = []

    private let storageURL: URL

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = support.appendingPathComponent("SectorKit", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.storageURL = dir.appendingPathComponent("logbook_entries.json")
        }
        load()
    }

    func draftEntry(from sector: Sector) -> LogbookEntry {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = TimeZone(secondsFromGMT: 0)
        fmt.dateFormat = "HH:mm"

        let outDate = sector.actualOut ?? sector.std
        let inDate = sector.actualIn ?? sector.sta
        let blockMin = max(0, Int(round(inDate.timeIntervalSince(outDate) / 60.0)))

        return LogbookEntry(
            date: sector.serviceDate,
            flightNumber: sector.flightNumber,
            aircraftType: sector.aircraftType,
            registration: sector.registration,
            departureCode: sector.departureCode,
            arrivalCode: sector.arrivalCode,
            outTimeText: fmt.string(from: outDate) + "Z",
            inTimeText: fmt.string(from: inDate) + "Z",
            blockMinutes: blockMin,
            inSeatMinutes: blockMin,
            picMinutes: 0,
            nightMinutes: 0,
            role: .sic,
            picName: "",
            dayTakeoffs: 0,
            nightTakeoffs: 0,
            dayLandings: 0,
            nightLandings: 0,
            copiedToPaper: false,
            remarks: sector.flightNumber,
            linkedSectorID: sector.id
        )
    }

    func upsert(_ entry: LogbookEntry) {
        if let idx = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[idx] = entry
        } else {
            entries.append(entry)
        }
        entries.sort { $0.date > $1.date }
        save()
    }

    func delete(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    func toggleCopiedToPaper(id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].copiedToPaper.toggle()
        save()
    }

    func paginatedPages(pageSize: Int = 12) -> [LogbookPageTotals] {
        LogbookPagination.paginate(entries, pageSize: pageSize)
    }

    func totalBlockMinutes() -> Int {
        entries.reduce(0) { $0 + $1.blockMinutes }
    }

    func exportCSVFileURL() -> URL {
        let csv = LogbookCSVExporter.exportCSV(entries: entries)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SectorKit_Logbook.csv")
        try? csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode([LogbookEntry].self, from: data) else {
            return
        }
        entries = decoded.sorted { $0.date > $1.date }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
}
