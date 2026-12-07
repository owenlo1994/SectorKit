import SwiftUI
import UIKit

struct AdaptiveHexPair: Equatable, Sendable {
    let light: String
    let dark: String
}

enum SectorKitColorHex {
    static let surfaceCanvas = AdaptiveHexPair(light: "#F6F7F9", dark: "#0E1116")
    static let surfaceCard = AdaptiveHexPair(light: "#FFFFFF", dark: "#171C24")
    static let surfaceSubtle = AdaptiveHexPair(light: "#ECEFF4", dark: "#202733")
    static let inkPrimary = AdaptiveHexPair(light: "#111827", dark: "#F3F4F6")
    static let inkSecondary = AdaptiveHexPair(light: "#5B6475", dark: "#9AA4B5")
    static let accentPrimary = AdaptiveHexPair(light: "#0F62FE", dark: "#4D9BFF")
    static let routeFlown = AdaptiveHexPair(light: "#E5484D", dark: "#FF6369")
    static let routeUpcoming = AdaptiveHexPair(light: "#E5A000", dark: "#FFB82E")
    static let statusWarn = AdaptiveHexPair(light: "#D97706", dark: "#FBBF24")
    static let statusSafe = AdaptiveHexPair(light: "#0D9488", dark: "#2DD4BF")
}

enum SectorKitColors {
    static let surfaceCanvas = adaptiveColor(SectorKitColorHex.surfaceCanvas)
    static let surfaceCard = adaptiveColor(SectorKitColorHex.surfaceCard)
    static let surfaceSubtle = adaptiveColor(SectorKitColorHex.surfaceSubtle)
    static let inkPrimary = adaptiveColor(SectorKitColorHex.inkPrimary)
    static let inkSecondary = adaptiveColor(SectorKitColorHex.inkSecondary)
    static let accentPrimary = adaptiveColor(SectorKitColorHex.accentPrimary)
    static let routeFlown = adaptiveColor(SectorKitColorHex.routeFlown)
    static let routeUpcoming = adaptiveColor(SectorKitColorHex.routeUpcoming)
    static let statusWarn = adaptiveColor(SectorKitColorHex.statusWarn)
    static let statusSafe = adaptiveColor(SectorKitColorHex.statusSafe)

    private static func adaptiveColor(_ pair: AdaptiveHexPair) -> Color {
        Color(
            UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? pair.dark : pair.light
                return UIColor(hex: hex)
            }
        )
    }
}

enum PackingWidgetGradients {
    static let clearMild = ("#164E87", "#2974B8")
    static let rain = ("#2B3A4E", "#475A72")
    static let coldSnow = ("#1E324A", "#385575")
    static let earlyNight = ("#0F172A", "#1E293B")
    static let offDay = ("#1F2937", "#334155")
}

enum SectorKitTypography {
    static func monoBody(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }

    static func monoCaption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

struct NumericMetricModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.monospacedDigit()
    }
}

extension View {
    func numericMetric() -> some View {
        modifier(NumericMetricModifier())
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
