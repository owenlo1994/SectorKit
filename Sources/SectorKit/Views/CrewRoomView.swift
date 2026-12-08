import SwiftUI

struct CrewRoomView: View {
    let role: UserRole
    @Bindable var crewRoomStore: CrewRoomStore
    @Binding var selectedAirport: String

    @State private var selectedChannel: CrewChannel
    @State private var selectedTagFilter: CrewPostTag?
    @State private var showingCompose = false
    @State private var reportingTarget: (id: UUID, kind: ReportTargetKind)?
    @State private var reportReason: String = "Inappropriate or unsafe content"
    @State private var statusBanner: String?

    init(role: UserRole, crewRoomStore: CrewRoomStore, selectedAirport: Binding<String>) {
        self.role = role
        self.crewRoomStore = crewRoomStore
        self._selectedAirport = selectedAirport
        self._selectedChannel = State(initialValue: CrewChannel.defaultChannel(for: role))
    }

    private var visiblePosts: [CrewPost] {
        crewRoomStore.visiblePosts(
            airportCode: selectedAirport,
            channel: selectedChannel,
            tagFilter: selectedTagFilter
        )
    }

    private var quickAirports: [String] {
        let base = ["HKG", "KIX", "NRT", "SIN", "LHR", "JFK", "LAX", "DXB"]
        let norm = AirportDatabase.iataCode(for: selectedAirport)
        if !norm.isEmpty, !base.contains(norm) {
            return [norm] + base
        }
        return base
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                airportSelectorBar

                Picker("Channel", selection: $selectedChannel) {
                    ForEach(CrewChannel.allCases) { ch in
                        Text(ch.badgeLabel).tag(ch)
                    }
                }
                .pickerStyle(.segmented)

                tagFilterBar

                if let statusBanner {
                    Text(statusBanner)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SectorKitColors.statusSafe)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SectorKitColors.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if visiblePosts.isEmpty {
                    emptyStateCard
                } else {
                    ForEach(visiblePosts) { post in
                        NavigationLink {
                            CrewThreadDetailView(
                                postID: post.id,
                                crewRoomStore: crewRoomStore
                            )
                        } label: {
                            postCard(post)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Crew Room")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCompose = true
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("New Crew Room post")
            }
        }
        .onChange(of: role) { _, newRole in
            selectedChannel = CrewChannel.defaultChannel(for: newRole)
        }
        .sheet(isPresented: $showingCompose) {
            ComposeCrewPostSheet(
                airportCode: selectedAirport,
                channel: selectedChannel,
                crewRoomStore: crewRoomStore
            )
        }
        .alert("Report Content", isPresented: Binding(
            get: { reportingTarget != nil },
            set: { if !$0 { reportingTarget = nil } }
        )) {
            TextField("Reason", text: $reportReason)
            Button("Submit Private Report", role: .destructive) {
                if let target = reportingTarget {
                    crewRoomStore.reportItem(targetID: target.id, kind: target.kind, reason: reportReason)
                    statusBanner = "Private report recorded for review."
                }
                reportingTarget = nil
            }
            Button("Cancel", role: .cancel) {
                reportingTarget = nil
            }
        } message: {
            Text("Reports are private and reviewed within 24 hours.")
        }
    }

    private var airportSelectorBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickAirports, id: \.self) { code in
                    let isSelected = AirportDatabase.iataCode(for: selectedAirport) == code
                    Button {
                        selectedAirport = code
                    } label: {
                        Text(code)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? SectorKitColors.accentPrimary : SectorKitColors.surfaceCard)
                            .foregroundStyle(isSelected ? Color.white : SectorKitColors.inkPrimary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                tagPill(label: "All", isSelected: selectedTagFilter == nil) {
                    selectedTagFilter = nil
                }
                ForEach(CrewPostTag.allCases) { tag in
                    tagPill(label: tag.title, isSelected: selectedTagFilter == tag) {
                        selectedTagFilter = tag
                    }
                }
            }
        }
    }

    private func tagPill(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isSelected ? SectorKitColors.surfaceSubtle : SectorKitColors.surfaceCard)
                .foregroundStyle(isSelected ? SectorKitColors.accentPrimary : SectorKitColors.inkSecondary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func postCard(_ post: CrewPost) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(post.tag.title)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(SectorKitColors.surfaceSubtle)
                    .foregroundStyle(SectorKitColors.accentPrimary)
                    .clipShape(Capsule())

                Spacer()

                Text(post.updatedAt, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }

            Text(post.title)
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            Text(post.body)
                .font(.subheadline)
                .foregroundStyle(SectorKitColors.inkSecondary)
                .lineLimit(3)

            HStack {
                Text(post.authorCallsign)
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                Spacer()
                Label("\(post.replies.count)", systemImage: "bubble.right")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .numericMetric()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contextMenu {
            if post.authorID == crewRoomStore.currentAuthorID {
                Button("Withdraw Post", role: .destructive) {
                    crewRoomStore.withdrawPost(id: post.id)
                    statusBanner = "Post withdrawn."
                }
            } else {
                Button("Report Post") {
                    reportingTarget = (post.id, .post)
                }
                Button("Block Author App-Wide", role: .destructive) {
                    crewRoomStore.blockAuthor(post.authorID)
                    statusBanner = "Author blocked across all airports and channels."
                }
            }
        }
    }

    private var emptyStateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("No \(selectedChannel.title) Notes for \(selectedAirport)")
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            Text("Share layover food spots, transport tips, or local airport updates with fellow crew. Never post company manuals, SOPs, or personal PII.")
                .font(.subheadline)
                .foregroundStyle(SectorKitColors.inkSecondary)

            Button {
                showingCompose = true
            } label: {
                Label("Write First Note", systemImage: "square.and.pencil")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .tint(SectorKitColors.accentPrimary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct CrewThreadDetailView: View {
    let postID: UUID
    @Bindable var crewRoomStore: CrewRoomStore

    @State private var replyText = ""
    @State private var errorMessage: String?
    @State private var reportingTarget: (id: UUID, kind: ReportTargetKind)?

    private var post: CrewPost? {
        crewRoomStore.posts.first(where: { $0.id == postID })
    }

    var body: some View {
        ScrollView {
            if let post, !post.isWithdrawn, !post.isRemovedByModerator {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("\(post.airportCode) · \(post.channel.badgeLabel)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SectorKitColors.accentPrimary)
                            Spacer()
                            Text(post.tag.title)
                                .font(.caption2)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                        }
                        Text(post.title)
                            .font(.title3.bold())
                            .foregroundStyle(SectorKitColors.inkPrimary)
                        Text(post.body)
                            .font(.body)
                            .foregroundStyle(SectorKitColors.inkPrimary)

                        HStack {
                            Text("By \(post.authorCallsign)")
                                .font(.caption)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                            Spacer()
                            if post.authorID != crewRoomStore.currentAuthorID {
                                Button("Report") {
                                    reportingTarget = (post.id, .post)
                                }
                                .font(.caption)
                                Button("Block") {
                                    crewRoomStore.blockAuthor(post.authorID)
                                }
                                .font(.caption)
                                .foregroundStyle(SectorKitColors.routeFlown)
                            }
                        }
                    }
                    .padding(16)
                    .background(SectorKitColors.surfaceCard)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    let visibleReplies = post.replies.filter {
                        !$0.isWithdrawn && !$0.isRemovedByModerator && !crewRoomStore.blockedAuthorIDs.contains($0.authorID)
                    }

                    Text("Replies (\(visibleReplies.count))")
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkPrimary)

                    ForEach(visibleReplies) { reply in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(reply.authorCallsign)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SectorKitColors.inkPrimary)
                                Spacer()
                                Text(reply.createdAt, style: .relative)
                                    .font(.caption2)
                                    .foregroundStyle(SectorKitColors.inkSecondary)
                            }
                            Text(reply.body)
                                .font(.subheadline)
                                .foregroundStyle(SectorKitColors.inkPrimary)
                            if reply.authorID != crewRoomStore.currentAuthorID {
                                HStack(spacing: 14) {
                                    Button("Report") {
                                        reportingTarget = (reply.id, .reply)
                                    }
                                    Button("Block Author") {
                                        crewRoomStore.blockAuthor(reply.authorID)
                                    }
                                    .foregroundStyle(SectorKitColors.routeFlown)
                                }
                                .font(.caption2)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SectorKitColors.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Add Reply")
                            .font(.subheadline.weight(.semibold))
                        TextField("Share helpful crew reply (no manuals or PII)...", text: $replyText, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .lineLimit(2...5)
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(SectorKitColors.routeFlown)
                        }
                        Button("Post Reply") {
                            do {
                                try crewRoomStore.addReply(postID: postID, body: replyText)
                                replyText = ""
                                errorMessage = nil
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(SectorKitColors.accentPrimary)
                    }
                    .padding(14)
                    .background(SectorKitColors.surfaceCard)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(16)
            } else {
                Text("This post is no longer available.")
                    .font(.subheadline)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .padding(24)
            }
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Thread")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Report Content", isPresented: Binding(
            get: { reportingTarget != nil },
            set: { if !$0 { reportingTarget = nil } }
        )) {
            Button("Submit Private Report", role: .destructive) {
                if let target = reportingTarget {
                    crewRoomStore.reportItem(targetID: target.id, kind: target.kind, reason: "Crew report")
                }
                reportingTarget = nil
            }
            Button("Cancel", role: .cancel) {
                reportingTarget = nil
            }
        }
    }
}

private struct ComposeCrewPostSheet: View {
    @Environment(\.dismiss) private var dismiss
    let airportCode: String
    let channel: CrewChannel
    @Bindable var crewRoomStore: CrewRoomStore

    @State private var tag: CrewPostTag = .foodLayover
    @State private var title = ""
    @State private var postBody = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Confidentiality reminder: never post airline SOPs, internal manuals, security codes, or personal PII.", systemImage: "hand.raised.fill")
                        .font(.footnote)
                        .foregroundStyle(SectorKitColors.statusWarn)
                }

                Section("\(airportCode) · \(channel.badgeLabel)") {
                    Picker("Topic", selection: $tag) {
                        ForEach(CrewPostTag.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    TextField("Headline", text: $title)
                    TextField("Details for fellow crew...", text: $postBody, axis: .vertical)
                        .lineLimit(4...8)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(SectorKitColors.routeFlown)
                    }
                }
            }
            .navigationTitle("New Crew Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        do {
                            try crewRoomStore.createPost(
                                airportCode: airportCode,
                                channel: channel,
                                tag: tag,
                                title: title,
                                body: postBody
                            )
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}
