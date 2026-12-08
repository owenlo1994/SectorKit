import XCTest
@testable import SectorKit

final class CrewRoomModerationTests: XCTestCase {
    @MainActor
    private func makeIsolatedStore() -> CrewRoomStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("crew_room_test_\(UUID().uuidString).json")
        return CrewRoomStore(storageURL: url, defaultAuthorID: "author-a")
    }

    @MainActor
    func testZeroFabricatedSeedPostsOnFreshStore() {
        let store = makeIsolatedStore()
        XCTAssertTrue(store.posts.isEmpty)
        XCTAssertTrue(store.visiblePosts(airportCode: "HKG", channel: .pilot).isEmpty)
        XCTAssertTrue(store.visiblePosts(airportCode: "KIX", channel: .cabin).isEmpty)
    }

    @MainActor
    func testKeywordFilterEnforcedOnPostsAndReplies() throws {
        let store = makeIsolatedStore()
        XCTAssertThrowsError(
            try store.createPost(
                airportCode: "KIX",
                channel: .pilot,
                tag: .opsTip,
                title: "Check this",
                body: "Here is the confidential sop from company"
            )
        )

        let valid = try store.createPost(
            airportCode: "KIX",
            channel: .pilot,
            tag: .foodLayover,
            title: "Great ramen near Namba",
            body: "Open until 23:00 local, easy walk from Nankai station."
        )

        XCTAssertThrowsError(
            try store.addReply(postID: valid.id, body: "Email me at test@example.com for details")
        )
    }

    @MainActor
    func testAppWideBlockingAndModeratorActions() throws {
        let store = makeIsolatedStore()
        let postA = try store.createPost(
            airportCode: "HKG",
            channel: .pilot,
            tag: .general,
            title: "Crew bus gate",
            body: "Leaves from bay 4 every 15 mins.",
            authorID: "author-b",
            authorCallsign: "Crew B"
        )
        let postB = try store.createPost(
            airportCode: "NRT",
            channel: .cabin,
            tag: .foodLayover,
            title: "Narita coffee",
            body: "Nice espresso in terminal 2.",
            authorID: "author-b",
            authorCallsign: "Crew B"
        )

        // Private report recorded
        store.reportItem(targetID: postA.id, kind: .post, reason: "Spam")
        XCTAssertEqual(store.reports.count, 1)

        // App-wide author block hides across all airports & channels
        store.blockAuthor("author-b")
        XCTAssertTrue(store.visiblePosts(airportCode: "HKG", channel: .pilot).isEmpty)
        XCTAssertTrue(store.visiblePosts(airportCode: "NRT", channel: .cabin).isEmpty)

        // Unblock restores until moderator removes/suspends
        store.unblockAuthor("author-b")
        XCTAssertEqual(store.visiblePosts(airportCode: "NRT", channel: .cabin).count, 1)

        store.moderatorRemovePost(id: postB.id)
        XCTAssertTrue(store.visiblePosts(airportCode: "NRT", channel: .cabin).isEmpty)

        store.moderatorSuspendAuthor("author-b")
        XCTAssertThrowsError(
            try store.createPost(
                airportCode: "NRT",
                channel: .cabin,
                tag: .general,
                title: "Retry",
                body: "Should be suspended",
                authorID: "author-b"
            )
        )
    }

    @MainActor
    func testWithdrawPurgesBody() throws {
        let store = makeIsolatedStore()
        let post = try store.createPost(
            airportCode: "SIN",
            channel: .cabin,
            tag: .hotelTransport,
            title: "Shuttle update",
            body: "Pickup moved to Door 3."
        )
        store.withdrawPost(id: post.id)
        XCTAssertTrue(store.visiblePosts(airportCode: "SIN", channel: .cabin).isEmpty)
        let stored = store.posts.first(where: { $0.id == post.id })
        XCTAssertEqual(stored?.isWithdrawn, true)
        XCTAssertEqual(stored?.body, "")
    }
}
