import SwiftUI

enum FlightToolKind: String, CaseIterable, Identifiable, Hashable {
    // Default 9 Pinned
    case crosswind
    case curfew
    case timezone
    case weatherDecode
    case distance
    case fuelUnits
    case ilsPapi
    case gsFpm
    case turnRadius
    // Core 4 in Categories
    case coldWeatherAltimetry
    case holdingPattern
    case densityAltitude
    case hotTimer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .crosswind: return "Crosswind"
        case .curfew: return "Curfew"
        case .timezone: return "Timezone"
        case .weatherDecode: return "Weather Decode"
        case .distance: return "Distance"
        case .fuelUnits: return "Fuel Units"
        case .ilsPapi: return "ILS / PAPI"
        case .gsFpm: return "GS & FPM"
        case .turnRadius: return "Turn Radius"
        case .coldWeatherAltimetry: return "Cold Weather"
        case .holdingPattern: return "Holding Entry"
        case .densityAltitude: return "Density Alt"
        case .hotTimer: return "HOT Timer"
        }
    }

    var shortSubtitle: String {
        switch self {
        case .crosswind: return "HW / XW + WCA"
        case .curfew: return "ETA Margin"
        case .timezone: return "Z / Local + DST"
        case .weatherDecode: return "METAR / SNOWTAM"
        case .distance: return "Conv + T/S/D"
        case .fuelUnits: return "kg / lb / L / SG"
        case .ilsPapi: return "3° + Eye Offset"
        case .gsFpm: return "FPM + TOD / VPA"
        case .turnRadius: return "Rate 1 + Bank"
        case .coldWeatherAltimetry: return "ICAO Doc 8168"
        case .holdingPattern: return "70° + ±5° Flex"
        case .densityAltitude: return "PA / ISA / DA"
        case .hotTimer: return "Custom Countdown"
        }
    }

    var systemImage: String {
        switch self {
        case .crosswind: return "wind"
        case .curfew: return "moon.zzz"
        case .timezone: return "clock.arrow.2.circlepath"
        case .weatherDecode: return "cloud.sun.rain"
        case .distance: return "ruler"
        case .fuelUnits: return "fuelpump"
        case .ilsPapi: return "scope"
        case .gsFpm: return "arrow.down.right"
        case .turnRadius: return "arrow.uturn.right"
        case .coldWeatherAltimetry: return "thermometer.snowflake"
        case .holdingPattern: return "arrow.triangle.2.circlepath"
        case .densityAltitude: return "mountain.2"
        case .hotTimer: return "timer"
        }
    }

    static let pinned: [FlightToolKind] = [
        .crosswind, .curfew, .timezone,
        .weatherDecode, .distance, .fuelUnits,
        .ilsPapi, .gsFpm, .turnRadius
    ]
}

enum ToolCategoryGroup: String, CaseIterable, Identifiable {
    case windPerformance = "Wind & Performance"
    case verticalApproach = "Vertical & Approach"
    case navigationHolding = "Navigation & Holding"
    case weatherAltimetry = "Weather & Altimetry"
    case unitsTimers = "Units & Duty Timers"

    var id: String { rawValue }

    var tools: [FlightToolKind] {
        switch self {
        case .windPerformance: return [.crosswind, .turnRadius]
        case .verticalApproach: return [.ilsPapi, .gsFpm]
        case .navigationHolding: return [.holdingPattern, .distance]
        case .weatherAltimetry: return [.weatherDecode, .coldWeatherAltimetry, .densityAltitude]
        case .unitsTimers: return [.fuelUnits, .timezone, .curfew, .hotTimer]
        }
    }
}

struct ToolsView: View {
    let activeSector: Sector?
    @Bindable var weatherService: WeatherService

    @State private var searchText = ""
    @State private var prefillFromSector = true
    @State private var expandedCategories: Set<ToolCategoryGroup> = [.weatherAltimetry, .navigationHolding, .unitsTimers]

    private var filteredTools: [FlightToolKind] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return FlightToolKind.allCases.filter {
            $0.title.lowercased().contains(q) || $0.shortSubtitle.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let sector = activeSector {
                    prefillChip(sector)
                }

                if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    searchResultsSection
                } else {
                    pinnedGridSection
                    categoriesSection
                }

                Text("Situational awareness & cross-check only")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 6)
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Tools")
        .searchable(text: $searchText, prompt: "Search tools")
        .navigationDestination(for: FlightToolKind.self) { tool in
            toolDetailView(for: tool)
        }
    }

    private func prefillChip(_ sector: Sector) -> some View {
        HStack(spacing: 10) {
            Image(systemName: prefillFromSector ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(prefillFromSector ? SectorKitColors.accentPrimary : SectorKitColors.inkSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("Active Sector Prefill: \(sector.routeLabel)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SectorKitColors.inkPrimary)
                Text(prefillFromSector ? "Using \(sector.arrivalCode) runway, timezone & weather where available" : "Tap to enable automatic sector defaults")
                    .font(.caption2)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }
            Spacer()
        }
        .padding(12)
        .background(SectorKitColors.surfaceSubtle)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            prefillFromSector.toggle()
        }
    }

    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Matching Tools")
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            if filteredTools.isEmpty {
                Text("No matching tool found.")
                    .font(.subheadline)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            } else {
                ForEach(filteredTools) { tool in
                    NavigationLink(value: tool) {
                        toolRow(tool)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var pinnedGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pinned Tools")
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            let columns = [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ]

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(FlightToolKind.pinned) { tool in
                    NavigationLink(value: tool) {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: tool.systemImage)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(SectorKitColors.accentPrimary)
                            Spacer(minLength: 0)
                            Text(tool.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SectorKitColors.inkPrimary)
                                .lineLimit(1)
                            Text(tool.shortSubtitle)
                                .font(.caption2)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                        .padding(12)
                        .background(SectorKitColors.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All Categories")
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            ForEach(ToolCategoryGroup.allCases) { group in
                DisclosureGroup(
                    isExpanded: Binding(
                        get: { expandedCategories.contains(group) },
                        set: { expanded in
                            if expanded { expandedCategories.insert(group) }
                            else { expandedCategories.remove(group) }
                        }
                    )
                ) {
                    VStack(spacing: 8) {
                        ForEach(group.tools) { tool in
                            NavigationLink(value: tool) {
                                toolRow(tool)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 8)
                } label: {
                    Text(group.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                }
                .padding(14)
                .background(SectorKitColors.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func toolRow(_ tool: FlightToolKind) -> some View {
        HStack(spacing: 12) {
            Image(systemName: tool.systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(SectorKitColors.accentPrimary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(tool.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SectorKitColors.inkPrimary)
                Text(tool.shortSubtitle)
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(SectorKitColors.inkSecondary)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(SectorKitColors.surfaceSubtle.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private func toolDetailView(for tool: FlightToolKind) -> some View {
        let sector = prefillFromSector ? activeSector : nil
        let arrAirport = sector?.arrivalAirport
        let arrICAO = arrAirport?.icao ?? "VHHH"
        let liveWX = weatherService.pilotWeatherByICAO[arrICAO]

        switch tool {
        case .crosswind:
            CrosswindToolView(
                defaultRunway: Double(arrAirport?.primaryRunwayHeading ?? 70),
                defaultWindDir: Double(liveWX?.decodedMETAR.windDirectionDeg ?? 110),
                defaultWindSpd: Double(liveWX?.decodedMETAR.windSpeedKt ?? 18)
            )
        case .curfew:
            CurfewToolView(
                defaultTimeZoneID: arrAirport?.timeZoneID ?? "Asia/Tokyo",
                defaultETA: sector?.sta ?? Date().addingTimeInterval(3 * 3600)
            )
        case .timezone:
            TimezoneToolView(defaultCode: arrAirport?.iata ?? "KIX")
        case .weatherDecode:
            WeatherDecodeToolView(defaultRaw: liveWX?.rawMETAR ?? "METAR VHHH 080200Z 07018G28KT 5000 -RA SCT018 BKN030 22/19 Q1011")
        case .distance:
            DistanceToolView()
        case .fuelUnits:
            FuelUnitsToolView()
        case .ilsPapi:
            ILSPAPIToolView()
        case .gsFpm:
            GSFPMToolView()
        case .turnRadius:
            TurnRadiusToolView()
        case .coldWeatherAltimetry:
            ColdWeatherToolView(
                defaultElevationFt: Double(arrAirport?.elevationFeet ?? 100),
                defaultTempC: Double(liveWX?.decodedMETAR.temperatureC ?? -20)
            )
        case .holdingPattern:
            HoldingPatternToolView()
        case .densityAltitude:
            DensityAltitudeToolView(
                defaultElevationFt: Double(arrAirport?.elevationFeet ?? 141),
                defaultTempC: Double(liveWX?.decodedMETAR.temperatureC ?? 25)
            )
        case .hotTimer:
            HOTCountdownToolView()
        }
    }
}

// MARK: - 1. Crosswind & Exact WCA

private struct CrosswindToolView: View {
    @State private var windDir: Double
    @State private var windSpd: Double
    @State private var runwayHdg: Double
    @State private var tasKt: Double = 145

    init(defaultRunway: Double, defaultWindDir: Double, defaultWindSpd: Double) {
        _runwayHdg = State(initialValue: defaultRunway)
        _windDir = State(initialValue: defaultWindDir)
        _windSpd = State(initialValue: defaultWindSpd)
    }

    var body: some View {
        let result = AviationMath.crosswind(
            windDirectionDeg: windDir,
            windSpeedKt: windSpd,
            runwayHeadingDeg: runwayHdg,
            tasKt: tasKt
        )
        Form {
            Section("Inputs") {
                LabeledNumberField(title: "Wind Direction (°)", value: $windDir)
                LabeledNumberField(title: "Wind Speed (kt)", value: $windSpd)
                LabeledNumberField(title: "Runway Heading (°)", value: $runwayHdg)
                LabeledNumberField(title: "TAS for WCA (kt)", value: $tasKt)
            }
            Section("Components") {
                MetricRow(
                    title: result.isTailwind ? "Tailwind" : "Headwind",
                    value: String(format: "%.1f kt", abs(result.headwindKt)),
                    tint: result.isTailwind ? SectorKitColors.statusWarn : SectorKitColors.statusSafe
                )
                MetricRow(
                    title: "Crosswind (\(result.crosswindKt >= 0 ? "from Right" : "from Left"))",
                    value: String(format: "%.1f kt", result.absCrosswindKt)
                )
                if let wca = result.wcaDegrees {
                    MetricRow(
                        title: "Exact WCA",
                        value: String(format: "%+.1f°", wca)
                    )
                }
            }
        }
        .navigationTitle("Crosswind & WCA")
    }
}

// MARK: - 2. Curfew

private struct CurfewToolView: View {
    @State private var eta: Date
    @State private var curfewHour: Int = 23
    @State private var curfewMinute: Int = 0
    @State private var tzID: String

    init(defaultTimeZoneID: String, defaultETA: Date) {
        _tzID = State(initialValue: defaultTimeZoneID)
        _eta = State(initialValue: defaultETA)
    }

    var body: some View {
        let tz = TimeZone(identifier: tzID) ?? .current
        let res = AviationMath.curfewMargin(
            estimatedArrival: eta,
            curfewLocalHour: curfewHour,
            curfewLocalMinute: curfewMinute,
            airportTimeZone: tz
        )

        Form {
            Section("Airport & Curfew Window") {
                TextField("IANA TimeZone", text: $tzID)
                DatePicker("Estimated Arrival", selection: $eta)
                Stepper("Curfew Hour: \(String(format: "%02d", curfewHour))", value: $curfewHour, in: 0...23)
                Stepper("Curfew Minute: \(String(format: "%02d", curfewMinute))", value: $curfewMinute, in: 0...55, step: 5)
            }
            Section("Margin") {
                MetricRow(
                    title: res.isBreached ? "Status (Breached)" : "Margin",
                    value: res.statusText,
                    tint: res.isBreached ? SectorKitColors.routeFlown : SectorKitColors.statusSafe
                )
            }
        }
        .navigationTitle("Curfew Margin")
    }
}

// MARK: - 3. Timezone

private struct TimezoneToolView: View {
    @State private var airportCode: String
    @State private var referenceDate = Date()

    init(defaultCode: String) {
        _airportCode = State(initialValue: defaultCode)
    }

    var body: some View {
        let airport = AirportDatabase.lookup(airportCode)
        let tzID = airport?.timeZoneID ?? "UTC"
        let conv = AviationMath.convertTimezone(date: referenceDate, timeZoneID: tzID)

        Form {
            Section("Station & Date (DST-Aware)") {
                TextField("IATA or ICAO (e.g. LHR, KIX)", text: $airportCode)
                    .textInputAutocapitalization(.characters)
                DatePicker("Date / Time", selection: $referenceDate)
            }
            if let airport {
                Section("Resolved Airport") {
                    MetricRow(title: "Station", value: "\(airport.iata) / \(airport.icao)")
                    MetricRow(title: "City", value: airport.city)
                }
            }
            if let conv {
                Section("Converted Time") {
                    MetricRow(title: "IANA Timezone", value: conv.ianaIdentifier)
                    MetricRow(title: "Offset", value: "\(conv.utcOffsetFormatted)\(conv.isDST ? " (DST)" : "")")
                    MetricRow(title: "Zulu (UTC)", value: conv.zuluText)
                    MetricRow(title: "Local", value: conv.localText)
                }
            }
        }
        .navigationTitle("Timezone")
    }
}

// MARK: - 4. Weather Decode

private struct WeatherDecodeToolView: View {
    @State private var rawInput: String

    init(defaultRaw: String) {
        _rawInput = State(initialValue: defaultRaw)
    }

    var body: some View {
        let decoded = METARParser.decode(rawInput)

        Form {
            Section("Raw METAR / TAF / SNOWTAM") {
                TextField("Paste METAR, TAF, or SNOWTAM...", text: $rawInput, axis: .vertical)
                    .font(SectorKitTypography.monoCaption(13))
                    .lineLimit(3...6)
                    .textInputAutocapitalization(.characters)
            }
            Section("Decoded Summary") {
                MetricRow(title: "Station", value: decoded.stationICAO)
                MetricRow(
                    title: "Category",
                    value: decoded.flightCategory.rawValue,
                    tint: decoded.isElevatedWorkload ? SectorKitColors.statusWarn : SectorKitColors.statusSafe
                )
                MetricRow(title: "Workload Cue", value: decoded.workloadCue)
                MetricRow(title: "Wind", value: decoded.windSummary)
                MetricRow(title: "Visibility", value: decoded.visibilitySummary)
                MetricRow(title: "Clouds", value: decoded.cloudsSummary)
                if let t = decoded.temperatureC, let d = decoded.dewpointC {
                    MetricRow(title: "Temp / Dew", value: "\(t)°C / \(d)°C")
                }
                MetricRow(title: "Altimeter / QNH", value: decoded.qnhSummary)
                if !decoded.weatherPhenomena.isEmpty {
                    MetricRow(title: "Phenomena", value: decoded.weatherPhenomena.joined(separator: ", "))
                }
            }
        }
        .navigationTitle("Weather Decode")
    }
}

// MARK: - 5. Distance & T/S/D

private struct DistanceToolView: View {
    @State private var value: Double = 100
    @State private var fromUnit: AviationMath.DistanceUnit = .nm
    @State private var toUnit: AviationMath.DistanceUnit = .km
    @State private var tsdDistNM: Double = 420
    @State private var tsdGSKt: Double = 450

    var body: some View {
        let converted = AviationMath.convertDistance(value, from: fromUnit, to: toUnit)
        let eteMin = AviationMath.timeMinutes(distanceNM: tsdDistNM, groundSpeedKt: tsdGSKt)

        Form {
            Section("Unit Conversion") {
                LabeledNumberField(title: "Value", value: $value)
                Picker("From", selection: $fromUnit) {
                    ForEach(AviationMath.DistanceUnit.allCases) { u in Text(u.displayLabel).tag(u) }
                }
                Picker("To", selection: $toUnit) {
                    ForEach(AviationMath.DistanceUnit.allCases) { u in Text(u.displayLabel).tag(u) }
                }
                MetricRow(title: "Result", value: String(format: "%.2f %@", converted, toUnit.displayLabel))
            }
            Section("Time / Speed / Distance") {
                LabeledNumberField(title: "Distance (NM)", value: $tsdDistNM)
                LabeledNumberField(title: "Ground Speed (kt)", value: $tsdGSKt)
                if let eteMin {
                    MetricRow(title: "Enroute Time", value: LogbookEntry.formatMinutes(Int(round(eteMin))))
                }
            }
        }
        .navigationTitle("Distance & T/S/D")
    }
}

// MARK: - 6. Fuel Units

private struct FuelUnitsToolView: View {
    @State private var amount: Double = 10000
    @State private var fromUnit: AviationMath.FuelUnit = .kg
    @State private var toUnit: AviationMath.FuelUnit = .liters
    @State private var specificGravity: Double = 0.80

    var body: some View {
        let result = AviationMath.convertFuel(amount, from: fromUnit, to: toUnit, specificGravity: specificGravity)

        Form {
            Section("Fuel Inputs") {
                LabeledNumberField(title: "Amount", value: $amount)
                Picker("From", selection: $fromUnit) {
                    ForEach(AviationMath.FuelUnit.allCases) { u in Text(u.displayLabel).tag(u) }
                }
                Picker("To", selection: $toUnit) {
                    ForEach(AviationMath.FuelUnit.allCases) { u in Text(u.displayLabel).tag(u) }
                }
                LabeledNumberField(title: "Specific Gravity (SG)", value: $specificGravity)
            }
            Section("Converted Fuel") {
                MetricRow(title: "Result", value: String(format: "%.1f %@", result, toUnit.displayLabel))
            }
        }
        .navigationTitle("Fuel Units")
    }
}

// MARK: - 7. ILS / PAPI Profile (Canvas)

private struct ILSPAPIToolView: View {
    @State private var distanceNM: Double = 4.0
    @State private var glideslopeDeg: Double = 3.0
    @State private var groundSpeedKt: Double = 140.0
    @State private var eyeToGSOffsetFt: Double = 24.0

    var body: some View {
        let profile = AviationMath.ilsPAPIProfile(
            distanceNM: distanceNM,
            glideslopeDeg: glideslopeDeg,
            groundSpeedKt: groundSpeedKt,
            eyeToGSOffsetFt: eyeToGSOffsetFt
        )

        Form {
            Section("Profile Diagram") {
                Canvas { ctx, size in
                    let pad: CGFloat = 18
                    let rwyY = size.height - pad
                    let rwyStartX = pad
                    let rwyEndX = size.width - pad

                    var ground = Path()
                    ground.move(to: CGPoint(x: rwyStartX, y: rwyY))
                    ground.addLine(to: CGPoint(x: rwyEndX, y: rwyY))
                    ctx.stroke(ground, with: .color(.secondary), lineWidth: 2)

                    let topY = pad + 14
                    var gsPath = Path()
                    gsPath.move(to: CGPoint(x: rwyStartX, y: rwyY))
                    gsPath.addLine(to: CGPoint(x: rwyEndX, y: topY))
                    ctx.stroke(gsPath, with: .color(.blue), style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))

                    let acX = rwyStartX + (rwyEndX - rwyStartX) * 0.65
                    let acY = rwyY - (rwyY - topY) * 0.65
                    let dot = CGRect(x: acX - 5, y: acY - 5, width: 10, height: 10)
                    ctx.fill(Path(ellipseIn: dot), with: .color(.orange))
                }
                .frame(height: 130)
            }

            Section("Approach Parameters") {
                LabeledNumberField(title: "Distance to Thr (NM)", value: $distanceNM)
                LabeledNumberField(title: "Glideslope (°)", value: $glideslopeDeg)
                LabeledNumberField(title: "Ground Speed (kt)", value: $groundSpeedKt)
                LabeledNumberField(title: "Eye-to-GS Offset (ft)", value: $eyeToGSOffsetFt)
            }

            Section("Calculated Profile") {
                MetricRow(title: "GS Height Above Thr", value: String(format: "%.0f ft", profile.ilsGlideslopeHeightFt))
                MetricRow(title: "Eye Height (Widebody)", value: String(format: "%.0f ft", profile.eyeHeightAboveThresholdFt))
                MetricRow(title: "Target Vertical Speed", value: String(format: "-%.0f fpm", profile.requiredFPM))
            }
        }
        .navigationTitle("ILS / PAPI")
    }
}

// MARK: - 8. GS & FPM + TOD / VPA

private struct GSFPMToolView: View {
    @State private var groundSpeedKt: Double = 440
    @State private var vpaDeg: Double = 3.0
    @State private var altToLoseFt: Double = 30000

    var body: some View {
        let fpm = AviationMath.requiredFPM(groundSpeedKt: groundSpeedKt, vpaDeg: vpaDeg)
        let todNM = AviationMath.todDistanceNM(altitudeToLoseFt: altToLoseFt, vpaDeg: vpaDeg)

        Form {
            Section("Descent Inputs") {
                LabeledNumberField(title: "Ground Speed (kt)", value: $groundSpeedKt)
                LabeledNumberField(title: "Descent Angle (°)", value: $vpaDeg)
                LabeledNumberField(title: "Altitude to Lose (ft)", value: $altToLoseFt)
            }
            Section("Vertical Guidance") {
                MetricRow(title: "Required Descent Rate", value: String(format: "%.0f fpm", fpm))
                MetricRow(title: "Exact TOD Distance", value: String(format: "%.1f NM", todNM))
                MetricRow(title: "3:1 Rule Estimate", value: String(format: "%.1f NM", altToLoseFt / 1000.0 * 3.0))
            }
        }
        .navigationTitle("GS & FPM / TOD")
    }
}

// MARK: - 9. Turn Radius & Rate 1 Bank

private struct TurnRadiusToolView: View {
    @State private var tasKt: Double = 250
    @State private var useCustomBank = false
    @State private var customBank: Double = 25

    var body: some View {
        let res = AviationMath.turnPerformance(tasKt: tasKt, customBankDeg: useCustomBank ? customBank : nil)

        Form {
            Section("Turn Inputs") {
                LabeledNumberField(title: "TAS (kt)", value: $tasKt)
                Toggle("Override Bank Angle", isOn: $useCustomBank)
                if useCustomBank {
                    LabeledNumberField(title: "Bank Angle (°)", value: $customBank)
                }
            }
            Section("Rate 1 & Radius") {
                MetricRow(title: "Rate 1 Bank Required", value: String(format: "%.1f°", res.rate1BankDeg))
                MetricRow(title: "Turn Radius", value: String(format: "%.2f NM", res.turnRadiusNM))
                MetricRow(title: "Turn Rate", value: String(format: "%.2f°/s", res.turnRateDegPerSec))
                if let warn = res.warningText {
                    Text(warn)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(res.exceeds30Deg ? SectorKitColors.routeFlown : SectorKitColors.statusWarn)
                }
            }
        }
        .navigationTitle("Turn Radius")
    }
}

// MARK: - 10. Cold Weather Altimetry

private struct ColdWeatherToolView: View {
    @State private var indicatedAltFt: Double = 3000
    @State private var aerodromeElevFt: Double
    @State private var aerodromeTempC: Double

    init(defaultElevationFt: Double, defaultTempC: Double) {
        _aerodromeElevFt = State(initialValue: defaultElevationFt)
        _aerodromeTempC = State(initialValue: defaultTempC)
    }

    var body: some View {
        let res = AviationMath.coldWeatherCorrection(
            indicatedAltitudeFt: indicatedAltFt,
            aerodromeElevationFt: aerodromeElevFt,
            aerodromeTempC: aerodromeTempC
        )

        Form {
            Section("ICAO Doc 8168 Inputs") {
                LabeledNumberField(title: "Published / Indicated Alt (ft)", value: $indicatedAltFt)
                LabeledNumberField(title: "Aerodrome Elevation (ft)", value: $aerodromeElevFt)
                LabeledNumberField(title: "Aerodrome Temp (°C)", value: $aerodromeTempC)
            }
            Section("Correction Output") {
                MetricRow(title: "Add Correction", value: String(format: "+%.0f ft", res.correctionFt))
                MetricRow(title: "Corrected Altitude", value: String(format: "%.0f ft", res.correctedAltitudeFt))
                MetricRow(title: "ISA Deviation", value: String(format: "%+.1f°C", res.deltaTempFromISAC))
            }
        }
        .navigationTitle("Cold Weather Altimetry")
    }
}

// MARK: - 11. Holding Pattern Entry (Canvas)

private struct HoldingPatternToolView: View {
    @State private var inboundCourse: Double = 360
    @State private var heading: Double = 135
    @State private var turnDir: AviationMath.HoldingTurnDirection = .right

    var body: some View {
        let res = AviationMath.holdingEntry(
            inboundCourseDeg: inboundCourse,
            aircraftHeadingDeg: heading,
            turnDirection: turnDir
        )

        Form {
            Section("Entry Sector Visualization") {
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let radius = min(size.width, size.height) * 0.40

                    ctx.stroke(
                        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                        with: .color(.secondary.opacity(0.4)),
                        lineWidth: 1.5
                    )

                    let hdgRad = (heading - 90.0) * .pi / 180.0
                    let acEnd = CGPoint(x: center.x + cos(hdgRad) * radius * 0.85, y: center.y + sin(hdgRad) * radius * 0.85)
                    var acPath = Path()
                    acPath.move(to: center)
                    acPath.addLine(to: acEnd)
                    ctx.stroke(acPath, with: .color(.orange), lineWidth: 3)

                    let inRad = (inboundCourse - 90.0) * .pi / 180.0
                    let inStart = CGPoint(x: center.x - cos(inRad) * radius, y: center.y - sin(inRad) * radius)
                    var inPath = Path()
                    inPath.move(to: inStart)
                    inPath.addLine(to: center)
                    ctx.stroke(inPath, with: .color(.blue), lineWidth: 3)
                }
                .frame(height: 150)
            }

            Section("Hold Parameters") {
                LabeledNumberField(title: "Inbound Course (°)", value: $inboundCourse)
                LabeledNumberField(title: "Aircraft Heading (°)", value: $heading)
                Picker("Turns", selection: $turnDir) {
                    ForEach(AviationMath.HoldingTurnDirection.allCases) { d in
                        Text(d.displayLabel).tag(d)
                    }
                }
            }

            Section("Recommended Entry") {
                MetricRow(title: "Primary Entry", value: res.primaryEntry.rawValue, tint: SectorKitColors.accentPrimary)
                if let flex = res.alternateFlexEntry {
                    MetricRow(title: "±5° Flex Option", value: flex.rawValue, tint: SectorKitColors.statusWarn)
                }
                MetricRow(title: "Outbound Track", value: String(format: "%03.0f°", res.outboundCourseDeg))
            }
        }
        .navigationTitle("Holding Entry")
    }
}

// MARK: - 12. Density Altitude

private struct DensityAltitudeToolView: View {
    @State private var elevationFt: Double
    @State private var qnhHPa: Double = 1013.25
    @State private var oatC: Double

    init(defaultElevationFt: Double, defaultTempC: Double) {
        _elevationFt = State(initialValue: defaultElevationFt)
        _oatC = State(initialValue: defaultTempC)
    }

    var body: some View {
        let res = AviationMath.densityAltitude(fieldElevationFt: elevationFt, qnhHPa: qnhHPa, oatC: oatC)

        Form {
            Section("Aerodrome Conditions") {
                LabeledNumberField(title: "Field Elevation (ft)", value: $elevationFt)
                LabeledNumberField(title: "QNH (hPa)", value: $qnhHPa)
                LabeledNumberField(title: "OAT (°C)", value: $oatC)
            }
            Section("Altitude Output") {
                MetricRow(title: "Pressure Altitude", value: String(format: "%.0f ft", res.pressureAltitudeFt))
                MetricRow(title: "ISA Deviation", value: String(format: "%+.1f°C", res.isaDeviationC))
                MetricRow(title: "Density Altitude", value: String(format: "%.0f ft", res.densityAltitudeFt))
            }
        }
        .navigationTitle("Density Altitude")
    }
}

// MARK: - 13. HOT Countdown Timer (Pure Timer — Zero Lookup Tables)

private struct HOTCountdownToolView: View {
    @State private var holdoverMinutes: Int = 25
    @State private var startDate: Date?

    var body: some View {
        Form {
            Section("Custom Holdover Duration") {
                Stepper("Duration: \(holdoverMinutes) min", value: $holdoverMinutes, in: 1...240)
                Text("Enter exact minutes from your operator's approved de-icing/anti-icing fluid table.")
                    .font(.footnote)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }

            Section("Countdown") {
                if let start = startDate {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let expiry = start.addingTimeInterval(TimeInterval(holdoverMinutes * 60))
                        let remaining = Int(expiry.timeIntervalSince(context.date))
                        let clamped = max(0, remaining)
                        let mins = clamped / 60
                        let secs = clamped % 60
                        VStack(alignment: .leading, spacing: 8) {
                            Text(remaining <= 0 ? "HOLDOVER EXPIRED" : String(format: "%02d:%02d remaining", mins, secs))
                                .font(.title2.bold())
                                .foregroundStyle(remaining <= 0 ? SectorKitColors.routeFlown : (remaining <= 300 ? SectorKitColors.statusWarn : SectorKitColors.statusSafe))
                                .numericMetric()
                            Text("Started \(start.formatted(date: .omitted, time: .standard))")
                                .font(.caption)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                                .numericMetric()
                        }
                    }
                    Button("Reset Timer", role: .destructive) {
                        startDate = nil
                    }
                } else {
                    Button("Start Holdover Timer") {
                        startDate = Date()
                    }
                    .font(.headline)
                }
            }
        }
        .navigationTitle("HOT Countdown Timer")
    }
}

// MARK: - Reusable Input & Output Rows

private struct LabeledNumberField: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
            Spacer()
            TextField(title, value: $value, format: .number)
                .keyboardType(.numbersAndPunctuation)
                .multilineTextAlignment(.trailing)
                .frame(width: 110)
                .numericMetric()
        }
    }
}

private struct MetricRow: View {
    let title: String
    let value: String
    var tint: Color = SectorKitColors.inkPrimary

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(SectorKitColors.inkSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .numericMetric()
        }
    }
}
