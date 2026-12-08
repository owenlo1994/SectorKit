import Foundation
import Observation

@MainActor
@Observable
final class SectorStore {
    var sectors: [Sector] = []
    var selectedSectorID: UUID?

    private let storageURL: URL

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = support.appendingPathComponent("SectorKit", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.storageURL = dir.appendingPathComponent("sectors.json")
        }
        load()
    }

    var activeSector: Sector? {
        if let selectedSectorID, let found = sectors.first(where: { $0.id == selectedSectorID }) {
            return found
        }
        let now = Date()
        if let upcoming = sectors.first(where: { $0.dutyType.isOperatingFlight && $0.sta >= now }) {
            return upcoming
        }
        return sectors.first(where: { $0.dutyType.isOperatingFlight }) ?? sectors.first
    }

    func upsert(_ sector: Sector) {
        if let idx = sectors.firstIndex(where: { $0.id == sector.id }) {
            sectors[idx] = sector
        } else {
            sectors.append(sector)
        }
        sectors.sort { $0.std < $1.std }
        selectedSectorID = sector.id
        save()
    }

    func delete(id: UUID) {
        sectors.removeAll { $0.id == id }
        if selectedSectorID == id {
            selectedSectorID = nil
        }
        save()
    }

    func importICS(_ content: String, skipNonOperating: Bool = true) -> Int {
        let parsed = ICSParser.parse(content)
        let beforeCount = sectors.count
        sectors = ICSParser.reconcile(existing: sectors, imported: parsed, skipNonOperating: skipNonOperating)
        if selectedSectorID == nil {
            selectedSectorID = activeSector?.id
        }
        save()
        return max(parsed.filter { !skipNonOperating || $0.dutyType.isOperatingFlight }.count, sectors.count - beforeCount)
    }

    func loadSampleRoster() -> Int {
        importICS(ICSParser.sampleICSContent(), skipNonOperating: true)
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode([Sector].self, from: data) else {
            return
        }
        sectors = decoded.sorted { $0.std < $1.std }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sectors) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
}
