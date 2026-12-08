import SwiftUI

struct SettingsView: View {
    @Binding var role: UserRole
    @Binding var homeTimeZoneID: String
    @Bindable var crewRoomStore: CrewRoomStore

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    private var commonTimeZones: [(label: String, id: String)] {
        [
            ("Hong Kong (HKT)", "Asia/Hong_Kong"),
            ("Tokyo (JST)", "Asia/Tokyo"),
            ("Singapore (SGT)", "Asia/Singapore"),
            ("London (GMT/BST)", "Europe/London"),
            ("Dubai (GST)", "Asia/Dubai"),
            ("New York (EST/EDT)", "America/New_York"),
            ("Los Angeles (PST/PDT)", "America/Los_Angeles"),
            ("Sydney (AEST/AEDT)", "Australia/Sydney"),
            ("UTC", "UTC")
        ]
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

            Section("Home Base (Family Export)") {
                Picker("Home Time Zone", selection: $homeTimeZoneID) {
                    ForEach(commonTimeZones, id: \.id) { tz in
                        Text(tz.label).tag(tz.id)
                    }
                }
            }

            Section("Crew Room Safety") {
                if crewRoomStore.blockedAuthorIDs.isEmpty {
                    Text("No blocked authors.")
                        .font(.subheadline)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                } else {
                    ForEach(Array(crewRoomStore.blockedAuthorIDs).sorted(), id: \.self) { author in
                        HStack {
                            Text(author)
                                .font(.subheadline)
                            Spacer()
                            Button("Unblock") {
                                crewRoomStore.unblockAuthor(author)
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }
                }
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
