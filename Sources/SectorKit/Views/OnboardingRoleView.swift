import SwiftUI

struct OnboardingRoleView: View {
    @Binding var selectedRole: UserRole
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("SectorKit: Crew Roster")
                        .font(.largeTitle.bold())
                        .foregroundStyle(SectorKitColors.inkPrimary)

                    Text("Little tools for long duty days.")
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                }
                .padding(.top, 20)

                Text("Choose your crew role")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(SectorKitColors.inkPrimary)

                VStack(spacing: 14) {
                    ForEach(UserRole.allCases) { role in
                        RoleSelectionCard(
                            role: role,
                            isSelected: selectedRole == role
                        ) {
                            selectedRole = role
                        }
                    }
                }

                Button(action: onContinue) {
                    Text("Continue as \(selectedRole.displayTitle)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .foregroundStyle(Color.white)
                        .background(SectorKitColors.accentPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)

                Text("You can switch between Pilot and Cabin Crew anytime in Settings.")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .padding(20)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
    }
}

private struct RoleSelectionCard: View {
    let role: UserRole
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: role.systemImage)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(isSelected ? SectorKitColors.accentPrimary : SectorKitColors.inkSecondary)
                    .frame(width: 36, height: 36)
                    .background(SectorKitColors.surfaceSubtle)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(role.displayTitle)
                            .font(.headline)
                            .foregroundStyle(SectorKitColors.inkPrimary)
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isSelected ? SectorKitColors.accentPrimary : SectorKitColors.inkSecondary)
                    }

                    Text(role.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SectorKitColors.surfaceCard)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? SectorKitColors.accentPrimary : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
