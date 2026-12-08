import Foundation

enum DutyType: String, CaseIterable, Codable, Sendable, Identifiable {
    case flight
    case standby
    case positioning
    case leave

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .flight: return "Operating Flight"
        case .standby: return "Standby"
        case .positioning: return "Positioning (DH)"
        case .leave: return "Leave / Off"
        }
    }

    var isOperatingFlight: Bool {
        self == .flight
    }
}

enum SectorSource: String, Codable, Sendable {
    case manual
    case icsImport
}

struct Sector: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var serviceDate: Date
    var flightNumber: String
    var departureCode: String
    var arrivalCode: String
    var dutyType: DutyType
    var reportTime: Date?
    var std: Date
    var sta: Date
    var etd: Date?
    var actualOut: Date?
    var actualIn: Date?
    var aircraftType: String
    var registration: String
    var source: SectorSource
    var sourceExternalID: String?
    var isManuallyEdited: Bool
    var notes: String

    init(
        id: UUID = UUID(),
        serviceDate: Date,
        flightNumber: String,
        departureCode: String,
        arrivalCode: String,
        dutyType: DutyType = .flight,
        reportTime: Date? = nil,
        std: Date,
        sta: Date,
        etd: Date? = nil,
        actualOut: Date? = nil,
        actualIn: Date? = nil,
        aircraftType: String = "",
        registration: String = "",
        source: SectorSource = .manual,
        sourceExternalID: String? = nil,
        isManuallyEdited: Bool = false,
        notes: String = ""
    ) {
        self.id = id
        self.serviceDate = serviceDate
        self.flightNumber = flightNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.departureCode = AirportDatabase.iataCode(for: departureCode)
        self.arrivalCode = AirportDatabase.iataCode(for: arrivalCode)
        self.dutyType = dutyType
        self.reportTime = reportTime
        self.std = std
        self.sta = sta
        self.etd = etd
        self.actualOut = actualOut
        self.actualIn = actualIn
        self.aircraftType = aircraftType.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.registration = registration.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.source = source
        self.sourceExternalID = sourceExternalID
        self.isManuallyEdited = isManuallyEdited
        self.notes = notes
    }

    var canonicalKey: String {
        let day = Self.utcDateFormatter.string(from: serviceDate)
        return "\(day)|\(flightNumber)|\(departureCode)-\(arrivalCode)|\(dutyType.rawValue)"
    }

    var scheduledBlockMinutes: Int {
        max(0, Int(round(sta.timeIntervalSince(std) / 60.0)))
    }

    var departureAirport: AirportInfo? {
        AirportDatabase.lookup(departureCode)
    }

    var arrivalAirport: AirportInfo? {
        AirportDatabase.lookup(arrivalCode)
    }

    var routeLabel: String {
        "\(departureCode) -> \(arrivalCode)"
    }

    var packingTriggerDate: Date? {
        reportTime.map { $0.addingTimeInterval(-5 * 3600) }
    }

    private static let utcDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}
