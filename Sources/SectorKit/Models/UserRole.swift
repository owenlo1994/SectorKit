import Foundation

enum AppTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    case today
    case crewRoom
    case tools
    case logbook
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today:
            return "Today"
        case .crewRoom:
            return "Crew Room"
        case .tools:
            return "Tools"
        case .logbook:
            return "Logbook"
        case .settings:
            return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .today:
            return "sun.horizon"
        case .crewRoom:
            return "bubble.left.and.bubble.right"
        case .tools:
            return "wrench.and.screwdriver"
        case .logbook:
            return "book.closed"
        case .settings:
            return "gearshape"
        }
    }
}

enum UserRole: String, CaseIterable, Identifiable, Codable, Sendable {
    case pilot
    case cabin

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .pilot:
            return "Pilot"
        case .cabin:
            return "Cabin Crew"
        }
    }

    var subtitle: String {
        switch self {
        case .pilot:
            return "Aviation weather briefings, offline flight tools, and personal paper-copy logbook."
        case .cabin:
            return "Clean hourly weather, packing guidance, family roster sharing, and cabin crew notes."
        }
    }

    var systemImage: String {
        switch self {
        case .pilot:
            return "airplane"
        case .cabin:
            return "suitcase.rolling"
        }
    }

    var defaultCrewChannel: String {
        switch self {
        case .pilot:
            return "pilot"
        case .cabin:
            return "cabin"
        }
    }

    var crewChannelLabel: String {
        switch self {
        case .pilot:
            return "Pilot Channel"
        case .cabin:
            return "Cabin Channel"
        }
    }

    var showsOfflineTools: Bool {
        self == .pilot
    }

    var showsLogbook: Bool {
        self == .pilot
    }

    var showsAWCJargon: Bool {
        self == .pilot
    }

    var visibleTabs: [AppTab] {
        switch self {
        case .pilot:
            return [.today, .crewRoom, .tools, .logbook, .settings]
        case .cabin:
            return [.today, .crewRoom, .settings]
        }
    }

    static func sanitizedTab(_ current: AppTab, for role: UserRole) -> AppTab {
        role.visibleTabs.contains(current) ? current : .today
    }
}
