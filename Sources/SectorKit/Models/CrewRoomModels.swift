import Foundation

enum CrewChannel: String, CaseIterable, Codable, Sendable, Identifiable {
    case pilot
    case cabin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pilot: return "Pilot"
        case .cabin: return "Cabin"
        }
    }

    var badgeLabel: String {
        switch self {
        case .pilot: return "Pilot Channel"
        case .cabin: return "Cabin Channel"
        }
    }

    static func defaultChannel(for role: UserRole) -> CrewChannel {
        role == .pilot ? .pilot : .cabin
    }
}

enum CrewPostTag: String, CaseIterable, Codable, Sendable, Identifiable {
    case general
    case foodLayover
    case opsTip
    case hotelTransport

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .foodLayover: return "Food / Layover"
        case .opsTip: return "Ops Tip"
        case .hotelTransport: return "Hotel & Transport"
        }
    }
}

struct CrewReply: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let postID: UUID
    let authorID: String
    let authorCallsign: String
    var body: String
    let createdAt: Date
    var isWithdrawn: Bool
    var isRemovedByModerator: Bool

    init(
        id: UUID = UUID(),
        postID: UUID,
        authorID: String,
        authorCallsign: String,
        body: String,
        createdAt: Date = Date(),
        isWithdrawn: Bool = false,
        isRemovedByModerator: Bool = false
    ) {
        self.id = id
        self.postID = postID
        self.authorID = authorID
        self.authorCallsign = authorCallsign
        self.body = body
        self.createdAt = createdAt
        self.isWithdrawn = isWithdrawn
        self.isRemovedByModerator = isRemovedByModerator
    }
}

struct CrewPost: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var airportCode: String
    var channel: CrewChannel
    var tag: CrewPostTag
    let authorID: String
    let authorCallsign: String
    var title: String
    var body: String
    let createdAt: Date
    var updatedAt: Date
    var isWithdrawn: Bool
    var isRemovedByModerator: Bool
    var replies: [CrewReply]

    init(
        id: UUID = UUID(),
        airportCode: String,
        channel: CrewChannel,
        tag: CrewPostTag = .general,
        authorID: String,
        authorCallsign: String,
        title: String,
        body: String,
        createdAt: Date = Date(),
        updatedAt: Date? = nil,
        isWithdrawn: Bool = false,
        isRemovedByModerator: Bool = false,
        replies: [CrewReply] = []
    ) {
        self.id = id
        self.airportCode = AirportDatabase.iataCode(for: airportCode)
        self.channel = channel
        self.tag = tag
        self.authorID = authorID
        self.authorCallsign = authorCallsign
        self.title = title
        self.body = body
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.isWithdrawn = isWithdrawn
        self.isRemovedByModerator = isRemovedByModerator
        self.replies = replies
    }
}

enum ReportTargetKind: String, Codable, Sendable {
    case post
    case reply
}

struct CrewReport: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let targetID: UUID
    let targetKind: ReportTargetKind
    let reporterID: String
    let reason: String
    let details: String
    let createdAt: Date

    init(
        id: UUID = UUID(),
        targetID: UUID,
        targetKind: ReportTargetKind,
        reporterID: String,
        reason: String,
        details: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.targetID = targetID
        self.targetKind = targetKind
        self.reporterID = reporterID
        self.reason = reason
        self.details = details
        self.createdAt = createdAt
    }
}

enum ModerationViolation: Error, LocalizedError, Equatable, Sendable {
    case emptyContent
    case authorSuspended
    case blockedKeyword(String)
    case piiDetected

    var errorDescription: String? {
        switch self {
        case .emptyContent:
            return "Message cannot be empty."
        case .authorSuspended:
            return "Posting is temporarily suspended for this account."
        case .blockedKeyword(let word):
            return "Blocked content detected (\(word)). Please keep Crew Room respectful and free of restricted terms."
        case .piiDetected:
            return "Please remove personal contact details (email addresses or phone numbers) before posting."
        }
    }
}
