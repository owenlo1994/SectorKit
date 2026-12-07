import SwiftUI

struct RootShellView: View {
    @Binding var role: UserRole
    @State private var selectedTab: AppTab = .today

    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(role.visibleTabs) { tab in
                NavigationStack {
                    tabContent(for: tab)
                }
                .tabItem {
                    Label(tab.title, systemImage: tab.systemImage)
                }
                .tag(tab)
            }
        }
        .tint(SectorKitColors.accentPrimary)
        .onChange(of: role) { _, newRole in
            selectedTab = UserRole.sanitizedTab(selectedTab, for: newRole)
        }
    }

    @ViewBuilder
    private func tabContent(for tab: AppTab) -> some View {
        switch tab {
        case .today:
            TodayShellView(role: role)
        case .crewRoom:
            CrewRoomShellView(role: role)
        case .tools:
            ToolsShellView()
        case .logbook:
            LogbookShellView()
        case .settings:
            SettingsShellView(role: $role)
        }
    }
}

private struct TodayShellView: View {
    let role: UserRole

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label(role.displayTitle, systemImage: role.systemImage)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(SectorKitColors.surfaceSubtle)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .clipShape(Capsule())

                    Spacer()

                    Text("Sprint 0 Shell")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SectorKitColors.inkSecondary)
                }

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Duty Clocks")
                                .font(.headline)
                                .foregroundStyle(SectorKitColors.inkPrimary)

                            HStack(spacing: 16) {
                                ClockColumn(
                                    label: "UTC (Z)",
                                    value: Self.utcFormatter.string(from: context.date)
                                )
                                Divider()
                                ClockColumn(
                                    label: "Local",
                                    value: Self.localFormatter.string(from: context.date)
                                )
                            }
                        }
                    }
                }

                SurfaceCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No Active Sector")
                            .font(.headline)
                            .foregroundStyle(SectorKitColors.inkPrimary)

                        Text(role.showsAWCJargon
                             ? "Connect your roster or add a manual flight sector to unlock weather briefings, AWC METAR/TAF cues, and destination Crew Room updates."
                             : "Connect your roster or add a manual flight sector to unlock clean hourly weather, packing guidance, and destination Crew Room updates.")
                            .font(.subheadline)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                    }
                }
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Today")
    }

    private static let utcFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "HH:mm:ss 'Z'"
        return formatter
    }()

    private static let localFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()
}

private struct ClockColumn: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(SectorKitColors.inkSecondary)

            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(SectorKitColors.inkPrimary)
                .numericMetric()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CrewRoomShellView: View {
    let role: UserRole

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(role.crewChannelLabel)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(SectorKitColors.surfaceSubtle)
                                .foregroundStyle(SectorKitColors.accentPrimary)
                                .clipShape(Capsule())
                            Spacer()
                        }

                        Text("Airport Crew Room")
                            .font(.headline)
                            .foregroundStyle(SectorKitColors.inkPrimary)

                        Text("No crew posts yet. Real airport-tagged threads and replies will appear here after CloudKit sync is enabled.")
                            .font(.subheadline)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                    }
                }

                ModeratorContactCard()
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Crew Room")
    }
}

private struct ToolsShellView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Offline Flight Tools")
                            .font(.headline)
                            .foregroundStyle(SectorKitColors.inkPrimary)

                        Text("Validated calculators (Crosswind, Curfew, Timezone, Weather Decode, Distance, Fuel Units, ILS / PAPI, GS & FPM, Turn Radius, and core flight math) are scheduled for Sprint 4.")
                            .font(.subheadline)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                    }
                }

                Text("Situational awareness & cross-check only")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Tools")
    }
}

private struct LogbookShellView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Personal Paper-Copy Logbook")
                            .font(.headline)
                            .foregroundStyle(SectorKitColors.inkPrimary)

                        Text("1:1 paper-logbook layout with Page Total, Brought Forward / Carried Forward, and CSV/PDF backup is scheduled for Sprint 4.")
                            .font(.subheadline)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                    }
                }

                Text("Personal flight log & paper-copy aid — not an authority-certified legal document")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Logbook")
    }
}

private struct SettingsShellView: View {
    @Binding var role: UserRole

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        Form {
            Section("Crew Mode") {
                Picker("Active Role", selection: $role) {
                    ForEach(UserRole.allCases) { item in
                        Label(item.displayTitle, systemImage: item.systemImage)
                            .tag(item)
                    }
                }
                .pickerStyle(.segmented)

                Text(role.subtitle)
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }

            Section("Moderation & Support") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Owen Lo (Developer / Lead Moderator)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                    Text("owenlo1994@gmail.com")
                        .font(.footnote)
                        .foregroundStyle(SectorKitColors.accentPrimary)
                }
                .padding(.vertical, 2)
            }

            Section("About SectorKit") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("\(appVersion) (\(buildNumber))")
                        .foregroundStyle(SectorKitColors.inkSecondary)
                        .numericMetric()
                }
            }
        }
        .navigationTitle("Settings")
    }
}

private struct ModeratorContactCard: View {
    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("Moderation Contact")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SectorKitColors.inkPrimary)

                Text("Owen Lo (Developer / Lead Moderator)")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)

                Text("owenlo1994@gmail.com")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.accentPrimary)
            }
        }
    }
}

private struct SurfaceCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SectorKitColors.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
