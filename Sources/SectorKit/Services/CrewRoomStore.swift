import Foundation
import Observation

private struct CrewRoomDiskState: Codable {
    var posts: [CrewPost]
    var reports: [CrewReport]
    var blockedAuthorIDs: [String]
    var suspendedAuthorIDs: [String]
    var currentAuthorID: String
    var currentCallsign: String
}

@MainActor
@Observable
final class CrewRoomStore {
    var posts: [CrewPost] = []
    var reports: [CrewReport] = []
    var blockedAuthorIDs: Set<String> = []
    var suspendedAuthorIDs: Set<String> = []
    var currentAuthorID: String
    var currentCallsign: String

    private let storageURL: URL

    init(storageURL: URL? = nil, defaultAuthorID: String? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = support.appendingPathComponent("SectorKit", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.storageURL = dir.appendingPathComponent("crew_room.json")
        }
        self.currentAuthorID = defaultAuthorID ?? "crew-\(UUID().uuidString.prefix(8))"
        self.currentCallsign = "Crew Member"
        load()
    }

    func visiblePosts(
        airportCode: String?,
        channel: CrewChannel,
        tagFilter: CrewPostTag? = nil
    ) -> [CrewPost] {
        let normalizedAirport = airportCode.map { AirportDatabase.iataCode(for: $0) }
        return posts
            .filter { post in
                guard !post.isWithdrawn, !post.isRemovedByModerator else { return false }
                guard !blockedAuthorIDs.contains(post.authorID) else { return false }
                guard post.channel == channel else { return false }
                if let normalizedAirport, !normalizedAirport.isEmpty, post.airportCode != normalizedAirport {
                    return false
                }
                if let tagFilter, post.tag != tagFilter {
                    return false
                }
                return true
            }
            .map { post in
                var copy = post
                copy.replies = post.replies.filter {
                    !$0.isWithdrawn && !$0.isRemovedByModerator && !blockedAuthorIDs.contains($0.authorID)
                }
                return copy
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func latestPreviewPosts(airportCode: String, channel: CrewChannel, limit: Int = 2) -> [CrewPost] {
        Array(visiblePosts(airportCode: airportCode, channel: channel).prefix(limit))
    }

    @discardableResult
    func createPost(
        airportCode: String,
        channel: CrewChannel,
        tag: CrewPostTag,
        title: String,
        body: String,
        authorID: String? = nil,
        authorCallsign: String? = nil
    ) throws -> CrewPost {
        let aid = authorID ?? currentAuthorID
        try ModerationService.validateContent(title, authorID: aid, suspendedAuthorIDs: suspendedAuthorIDs)
        try ModerationService.validateContent(body, authorID: aid, suspendedAuthorIDs: suspendedAuthorIDs)

        let post = CrewPost(
            airportCode: airportCode,
            channel: channel,
            tag: tag,
            authorID: aid,
            authorCallsign: authorCallsign ?? currentCallsign,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            body: body.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        posts.insert(post, at: 0)
        save()
        return post
    }

    @discardableResult
    func addReply(
        postID: UUID,
        body: String,
        authorID: String? = nil,
        authorCallsign: String? = nil
    ) throws -> CrewReply {
        let aid = authorID ?? currentAuthorID
        try ModerationService.validateContent(body, authorID: aid, suspendedAuthorIDs: suspendedAuthorIDs)
        guard let idx = posts.firstIndex(where: { $0.id == postID }) else {
            throw ModerationViolation.emptyContent
        }

        let reply = CrewReply(
            postID: postID,
            authorID: aid,
            authorCallsign: authorCallsign ?? currentCallsign,
            body: body.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        posts[idx].replies.append(reply)
        posts[idx].updatedAt = reply.createdAt
        save()
        return reply
    }

    func withdrawPost(id: UUID, byAuthorID: String? = nil) {
        let aid = byAuthorID ?? currentAuthorID
        guard let idx = posts.firstIndex(where: { $0.id == id && $0.authorID == aid }) else { return }
        posts[idx].isWithdrawn = true
        posts[idx].title = ""
        posts[idx].body = ""
        posts[idx].updatedAt = Date()
        save()
    }

    func withdrawReply(postID: UUID, replyID: UUID, byAuthorID: String? = nil) {
        let aid = byAuthorID ?? currentAuthorID
        guard let pIdx = posts.firstIndex(where: { $0.id == postID }),
              let rIdx = posts[pIdx].replies.firstIndex(where: { $0.id == replyID && $0.authorID == aid }) else {
            return
        }
        posts[pIdx].replies[rIdx].isWithdrawn = true
        posts[pIdx].replies[rIdx].body = ""
        save()
    }

    func reportItem(targetID: UUID, kind: ReportTargetKind, reason: String, details: String = "", reporterID: String? = nil) {
        let report = CrewReport(
            targetID: targetID,
            targetKind: kind,
            reporterID: reporterID ?? currentAuthorID,
            reason: reason,
            details: details
        )
        reports.append(report)
        save()
    }

    func blockAuthor(_ authorID: String) {
        guard authorID != currentAuthorID else { return }
        blockedAuthorIDs.insert(authorID)
        save()
    }

    func unblockAuthor(_ authorID: String) {
        blockedAuthorIDs.remove(authorID)
        save()
    }

    func moderatorRemovePost(id: UUID) {
        guard let idx = posts.firstIndex(where: { $0.id == id }) else { return }
        posts[idx].isRemovedByModerator = true
        posts[idx].title = ""
        posts[idx].body = ""
        save()
    }

    func moderatorRemoveReply(postID: UUID, replyID: UUID) {
        guard let pIdx = posts.firstIndex(where: { $0.id == postID }),
              let rIdx = posts[pIdx].replies.firstIndex(where: { $0.id == replyID }) else {
            return
        }
        posts[pIdx].replies[rIdx].isRemovedByModerator = true
        posts[pIdx].replies[rIdx].body = ""
        save()
    }

    func moderatorSuspendAuthor(_ authorID: String) {
        suspendedAuthorIDs.insert(authorID)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL),
              let state = try? JSONDecoder().decode(CrewRoomDiskState.self, from: data) else {
            return
        }
        posts = state.posts
        reports = state.reports
        blockedAuthorIDs = Set(state.blockedAuthorIDs)
        suspendedAuthorIDs = Set(state.suspendedAuthorIDs)
        currentAuthorID = state.currentAuthorID
        currentCallsign = state.currentCallsign
    }

    private func save() {
        let state = CrewRoomDiskState(
            posts: posts,
            reports: reports,
            blockedAuthorIDs: Array(blockedAuthorIDs).sorted(),
            suspendedAuthorIDs: Array(suspendedAuthorIDs).sorted(),
            currentAuthorID: currentAuthorID,
            currentCallsign: currentCallsign
        )
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
}
