import SwiftUI
import UniformTypeIdentifiers

struct TodayView: View {
    let role: UserRole
    @Bindable var sectorStore: SectorStore
    @Bindable var weatherService: WeatherService
    @Bindable var crewRoomStore: CrewRoomStore
    let homeTimeZoneID: String
    let onLogFlight: (Sector?) -> Void
    let onOpenTools: () -> Void
    let onOpenCrewRoom: (String) -> Void

    @State private var showingEditor = false
    @State private var editingSector: Sector?
    @State private var showingSectorList = false
    @State private var showingICSImporter = false
    @State private var showingFamilyExport = false
    @State private var safariItem: SafariLinkItem?
    @State private var previewAirportIsArr = true
    @State private var importBanner: String?

    private var activeSector: Sector? { sectorStore.activeSector }

    private var homeTimeZone: TimeZone {
        TimeZone(identifier: homeTimeZoneID) ?? .current
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerRow

                if let banner = importBanner {
                    Text(banner)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(SectorKitColors.statusSafe)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SectorKitColors.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                if let sector = activeSector {
                    activeSectorCard(sector)
                    weatherCard(sector)
                    crewRoomPreviewCard(sector)
                    quickActionsRow(sector)
                } else {
                    emptyRosterCard
                    dutyClocksCard
                }
            }
            .padding(16)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Today")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showingICSImporter = true
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
                .accessibilityLabel("Import .ics roster")

                Button {
                    editingSector = nil
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add sector")
            }
        }
        .task(id: activeSector?.id) {
            if let sector = activeSector {
                await weatherService.refreshForSector(sector)
            }
        }
        .refreshable {
            if let sector = activeSector {
                await weatherService.refreshForSector(sector)
            }
        }
        .sheet(isPresented: $showingEditor) {
            SectorEditorSheet(existing: editingSector) { saved in
                sectorStore.upsert(saved)
            }
        }
        .sheet(isPresented: $showingSectorList) {
            SectorSwitcherSheet(sectorStore: sectorStore) { selected in
                editingSector = selected
                showingSectorList = false
                showingEditor = true
            }
        }
        .sheet(isPresented: $showingFamilyExport) {
            FamilyExportSheet(sectors: sectorStore.sectors, homeTimeZone: homeTimeZone)
        }
        .sheet(item: $safariItem) { item in
            SafariView(url: item.url)
        }
        .fileImporter(
            isPresented: $showingICSImporter,
            allowedContentTypes: [.calendarEvent, UTType(filenameExtension: "ics") ?? .plainText, .plainText],
            allowsMultipleSelection: false
        ) { result in
            handleICSImport(result)
        }
    }

    private var headerRow: some View {
        HStack {
            Label(role.displayTitle, systemImage: role.systemImage)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(SectorKitColors.surfaceSubtle)
                .foregroundStyle(SectorKitColors.inkPrimary)
                .clipShape(Capsule())

            Spacer()

            TimelineView(.periodic(from: .now, by: 30)) { context in
                HStack(spacing: 8) {
                    Text(Self.utcShortFormatter.string(from: context.date))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                    Text("·")
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(Self.localShortFormatter.string(from: context.date))
                        .font(.caption)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                        .numericMetric()
                }
            }
        }
    }

    private func activeSectorCard(_ sector: Sector) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sector.routeLabel)
                        .font(.title2.bold())
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                    Text("\(sector.flightNumber) · \(AirportDatabase.plainCityName(for: sector.arrivalCode))")
                        .font(.subheadline)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                }

                Spacer()

                if !sector.aircraftType.isEmpty {
                    Text(sector.registration.isEmpty ? sector.aircraftType : "\(sector.aircraftType) · \(sector.registration)")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(SectorKitColors.surfaceSubtle)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .clipShape(Capsule())
                }
            }

            if let report = sector.reportTime {
                HStack(spacing: 6) {
                    Image(systemName: "clock.badge.checkmark")
                        .foregroundStyle(SectorKitColors.accentPrimary)
                    Text("Report \(formatTime(report, tz: sector.departureAirport?.timeZone ?? .current)) (\(formatZulu(report)))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(SectorKitColors.statusWarn)
                    Text("Report time missing — tap Edit to add sign-on")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(SectorKitColors.statusWarn)
                }
            }

            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("STD (\(sector.departureCode))")
                        .font(.caption)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(formatTime(sector.std, tz: sector.departureAirport?.timeZone ?? .current))
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("STA (\(sector.arrivalCode))")
                        .font(.caption)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(formatTime(sector.sta, tz: sector.arrivalAirport?.timeZone ?? .current))
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Block")
                        .font(.caption)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(LogbookEntry.formatMinutes(sector.scheduledBlockMinutes))
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }
            }

            Divider()

            HStack(spacing: 12) {
                Button {
                    editingSector = sector
                    showingEditor = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.bordered)

                if sectorStore.sectors.count > 1 {
                    Button {
                        showingSectorList = true
                    } label: {
                        Label("All (\(sectorStore.sectors.count))", systemImage: "list.bullet")
                            .font(.subheadline.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                Button {
                    showingFamilyExport = true
                } label: {
                    Label("Share to Family", systemImage: "person.2")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(SectorKitColors.accentPrimary)
            }
        }
        .padding(16)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func weatherCard(_ sector: Sector) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(role.showsAWCJargon ? "Flight Weather & Windy" : "Packing Weather")
                    .font(.headline)
                    .foregroundStyle(SectorKitColors.inkPrimary)

                Spacer()

                if weatherService.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button {
                        Task { await weatherService.refreshForSector(sector) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline)
                    }
                }
            }

            if role.showsAWCJargon {
                pilotWeatherContent(sector)
            } else {
                cabinWeatherContent(sector)
            }

            if let err = weatherService.lastError {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }
        }
        .padding(16)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func pilotWeatherContent(_ sector: Sector) -> some View {
        let depICAO = AirportDatabase.icaoCode(for: sector.departureCode)
        let arrICAO = AirportDatabase.icaoCode(for: sector.arrivalCode)

        pilotStationBlock(code: sector.departureCode, icao: depICAO, weather: weatherService.pilotWeatherByICAO[depICAO])
        Divider()
        pilotStationBlock(code: sector.arrivalCode, icao: arrICAO, weather: weatherService.pilotWeatherByICAO[arrICAO])

        if let arrAirport = sector.arrivalAirport ?? sector.departureAirport {
            HStack(spacing: 10) {
                Button {
                    safariItem = SafariLinkItem(url: WindyLinks.radarURL(for: arrAirport))
                } label: {
                    Label("Radar in Windy", systemImage: "cloud.rain")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    safariItem = SafariLinkItem(url: WindyLinks.webcamsURL(for: arrAirport))
                } label: {
                    Label("Webcams in Windy", systemImage: "video")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 2)
        }
    }

    @ViewBuilder
    private func pilotStationBlock(code: String, icao: String, weather: PilotAirportWeather?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(code) (\(icao))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SectorKitColors.inkPrimary)
                Spacer()
                if let w = weather {
                    Text(w.decodedMETAR.flightCategory.rawValue)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(w.decodedMETAR.isElevatedWorkload ? SectorKitColors.statusWarn.opacity(0.18) : SectorKitColors.statusSafe.opacity(0.18))
                        .foregroundStyle(w.decodedMETAR.isElevatedWorkload ? SectorKitColors.statusWarn : SectorKitColors.statusSafe)
                        .clipShape(Capsule())
                }
            }

            if let w = weather {
                Text("AWC: \(w.decodedMETAR.workloadCue)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(w.decodedMETAR.isElevatedWorkload ? SectorKitColors.statusWarn : SectorKitColors.statusSafe)

                HStack(spacing: 12) {
                    Text(w.decodedMETAR.windSummary)
                    Text("Vis \(w.decodedMETAR.visibilitySummary)")
                    if let t = w.decodedMETAR.temperatureC {
                        Text("\(t)°C")
                    }
                    Text(w.decodedMETAR.qnhSummary)
                }
                .font(.caption)
                .foregroundStyle(SectorKitColors.inkSecondary)
                .numericMetric()

                DisclosureGroup("Raw METAR / TAF") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(w.rawMETAR)
                            .font(SectorKitTypography.monoCaption(11))
                            .foregroundStyle(SectorKitColors.inkPrimary)
                            .textSelection(.enabled)
                        Text(w.rawTAF)
                            .font(SectorKitTypography.monoCaption(11))
                            .foregroundStyle(SectorKitColors.inkSecondary)
                            .textSelection(.enabled)
                    }
                    .padding(.top, 4)
                }
                .font(.caption.weight(.medium))
            } else {
                Text("Pull to refresh live AWC METAR & TAF.")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }
        }
    }

    @ViewBuilder
    private func cabinWeatherContent(_ sector: Sector) -> some View {
        let depWX = weatherService.cabinWeatherByCode[sector.departureCode]
        let arrWX = weatherService.cabinWeatherByCode[sector.arrivalCode]

        HStack(alignment: .top, spacing: 12) {
            cabinCityColumn(title: "\(sector.departureCode) · Report", weather: depWX, slot: depWX?.primarySlot)
            Divider()
            cabinCityColumn(title: "\(sector.arrivalCode) · Arrival", weather: arrWX, slot: arrWX?.primarySlot)
        }

        if let evening = arrWX?.secondarySlot {
            HStack(spacing: 8) {
                Image(systemName: evening.symbolName)
                    .symbolRenderingMode(.multicolor)
                Text("Layover Evening: \(evening.tempC)°C · \(evening.rainPercent)% rain · \(evening.packingCue)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .numericMetric()
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SectorKitColors.surfaceSubtle)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    @ViewBuilder
    private func cabinCityColumn(title: String, weather: CabinCityWeather?, slot: CabinHourlySlot?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(SectorKitColors.inkSecondary)

            if let slot {
                HStack(spacing: 8) {
                    Image(systemName: slot.symbolName)
                        .symbolRenderingMode(.multicolor)
                        .font(.title3)
                    Text("\(slot.tempC)°C")
                        .font(.title3.bold())
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }
                Text("Feels \(slot.feelsLikeC)° · \(slot.rainPercent)% rain")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                    .numericMetric()
                Text(slot.packingCue)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(SectorKitColors.surfaceSubtle)
                    .foregroundStyle(SectorKitColors.accentPrimary)
                    .clipShape(Capsule())
            } else {
                Text(weather?.cityName ?? "Tap refresh for forecast")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func crewRoomPreviewCard(_ sector: Sector) -> some View {
        let selectedCode = previewAirportIsArr ? sector.arrivalCode : sector.departureCode
        let channel = CrewChannel.defaultChannel(for: role)
        let previewPosts = crewRoomStore.latestPreviewPosts(airportCode: selectedCode, channel: channel, limit: 2)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Crew Room · \(selectedCode)")
                    .font(.headline)
                    .foregroundStyle(SectorKitColors.inkPrimary)
                Spacer()
                Picker("Airport", selection: $previewAirportIsArr) {
                    Text("ARR \(sector.arrivalCode)").tag(true)
                    Text("DEP \(sector.departureCode)").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }

            if previewPosts.isEmpty {
                Text("No \(channel.title.lowercased()) notes for \(selectedCode) yet.")
                    .font(.subheadline)
                    .foregroundStyle(SectorKitColors.inkSecondary)
            } else {
                ForEach(previewPosts) { post in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(post.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SectorKitColors.inkPrimary)
                        Text(post.body)
                            .font(.caption)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, 2)
                }
            }

            Button {
                onOpenCrewRoom(selectedCode)
            } label: {
                Label("Open \(selectedCode) Crew Room", systemImage: "bubble.left.and.bubble.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func quickActionsRow(_ sector: Sector) -> some View {
        if role == .pilot {
            HStack(spacing: 12) {
                Button {
                    onLogFlight(sector)
                } label: {
                    Label("Log Flight", systemImage: "book.closed")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(SectorKitColors.accentPrimary)

                Button {
                    onOpenTools()
                } label: {
                    Label("Tools", systemImage: "wrench.and.screwdriver")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
            }
        } else {
            HStack(spacing: 12) {
                Button {
                    showingICSImporter = true
                } label: {
                    Label("Import .ics", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)

                Button {
                    showingFamilyExport = true
                } label: {
                    Label("Family Export", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(SectorKitColors.accentPrimary)
            }
        }
    }

    private var emptyRosterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Start Your Duty Roster")
                .font(.headline)
                .foregroundStyle(SectorKitColors.inkPrimary)

            Text(role.showsAWCJargon
                 ? "Add a flight sector, import a roster .ics file, or load a sample 3-sector roster to unlock live AWC weather, Tools prefill, Family Export, and 1-tap Logbook drafts."
                 : "Add a flight sector, import a roster .ics file, or load a sample 3-sector roster to unlock city packing weather and Family Roster Export.")
                .font(.subheadline)
                .foregroundStyle(SectorKitColors.inkSecondary)

            HStack(spacing: 10) {
                Button {
                    editingSector = nil
                    showingEditor = true
                } label: {
                    Label("Add Sector", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(SectorKitColors.accentPrimary)

                Button {
                    showingICSImporter = true
                } label: {
                    Label("Import .ics", systemImage: "doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Button {
                let count = sectorStore.loadSampleRoster()
                importBanner = "Loaded \(count) sample sectors."
            } label: {
                Label("Load Sample Crew Roster (HKG-KIX-HKG)", systemImage: "sparkles")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .background(SectorKitColors.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var dutyClocksCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("UTC (Z)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(Self.utcFullFormatter.string(from: context.date))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Local")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SectorKitColors.inkSecondary)
                    Text(Self.localFullFormatter.string(from: context.date))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(SectorKitColors.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func handleICSImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            if let text = try? String(contentsOf: url, encoding: .utf8) {
                let count = sectorStore.importICS(text, skipNonOperating: true)
                importBanner = "Imported \(count) operating sector(s) from \(url.lastPathComponent)."
            } else {
                importBanner = "Could not read selected .ics file."
            }
        case .failure:
            importBanner = "Roster import canceled."
        }
    }

    private func formatTime(_ date: Date, tz: TimeZone) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = tz
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func formatZulu(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "HH:mm'Z'"
        return f.string(from: date)
    }

    private static let utcShortFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "HH:mm 'Z'"
        return f
    }()

    private static let localShortFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "HH:mm 'Local'"
        return f
    }()

    private static let utcFullFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "HH:mm:ss 'Z'"
        return f
    }()

    private static let localFullFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}

// MARK: - Sector Editor Sheet

private struct SectorEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: Sector?
    let onSave: (Sector) -> Void

    @State private var flightNumber: String
    @State private var departureCode: String
    @State private var arrivalCode: String
    @State private var dutyType: DutyType
    @State private var hasReportTime: Bool
    @State private var reportTime: Date
    @State private var std: Date
    @State private var sta: Date
    @State private var aircraftType: String
    @State private var registration: String

    init(existing: Sector?, onSave: @escaping (Sector) -> Void) {
        self.existing = existing
        self.onSave = onSave
        let now = Date()
        let defaultSTD = existing?.std ?? now.addingTimeInterval(6 * 3600)
        _flightNumber = State(initialValue: existing?.flightNumber ?? "CX506")
        _departureCode = State(initialValue: existing?.departureCode ?? "HKG")
        _arrivalCode = State(initialValue: existing?.arrivalCode ?? "KIX")
        _dutyType = State(initialValue: existing?.dutyType ?? .flight)
        _hasReportTime = State(initialValue: existing?.reportTime != nil)
        _reportTime = State(initialValue: existing?.reportTime ?? defaultSTD.addingTimeInterval(-75 * 60))
        _std = State(initialValue: defaultSTD)
        _sta = State(initialValue: existing?.sta ?? defaultSTD.addingTimeInterval(3.5 * 3600))
        _aircraftType = State(initialValue: existing?.aircraftType ?? "B77W")
        _registration = State(initialValue: existing?.registration ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Flight & Route") {
                    TextField("Flight Number (e.g. CX506)", text: $flightNumber)
                        .textInputAutocapitalization(.characters)
                    TextField("Departure IATA/ICAO (e.g. HKG)", text: $departureCode)
                        .textInputAutocapitalization(.characters)
                    TextField("Arrival IATA/ICAO (e.g. KIX)", text: $arrivalCode)
                        .textInputAutocapitalization(.characters)
                    Picker("Duty Type", selection: $dutyType) {
                        ForEach(DutyType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                }

                Section("Schedule") {
                    Toggle("Explicit Report / Sign-On Time", isOn: $hasReportTime)
                    if hasReportTime {
                        DatePicker("Report Time", selection: $reportTime)
                    }
                    DatePicker("STD (Departure)", selection: $std)
                    DatePicker("STA (Arrival)", selection: $sta)
                }

                Section("Aircraft (Optional)") {
                    TextField("Aircraft Type (e.g. B77W)", text: $aircraftType)
                        .textInputAutocapitalization(.characters)
                    TextField("Registration (e.g. B-KPY)", text: $registration)
                        .textInputAutocapitalization(.characters)
                }
            }
            .navigationTitle(existing == nil ? "New Sector" : "Edit Sector")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let safeSTA = sta >= std ? sta : std.addingTimeInterval(3600)
                        let saved = Sector(
                            id: existing?.id ?? UUID(),
                            serviceDate: std,
                            flightNumber: flightNumber.isEmpty ? "FLT" : flightNumber,
                            departureCode: departureCode.isEmpty ? "HKG" : departureCode,
                            arrivalCode: arrivalCode.isEmpty ? "KIX" : arrivalCode,
                            dutyType: dutyType,
                            reportTime: hasReportTime ? reportTime : nil,
                            std: std,
                            sta: safeSTA,
                            aircraftType: aircraftType,
                            registration: registration,
                            source: existing?.source ?? .manual,
                            sourceExternalID: existing?.sourceExternalID,
                            isManuallyEdited: existing != nil ? true : false
                        )
                        onSave(saved)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Sector Switcher Sheet

private struct SectorSwitcherSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var sectorStore: SectorStore
    let onEdit: (Sector) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(sectorStore.sectors) { sector in
                    Button {
                        sectorStore.selectedSectorID = sector.id
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(sector.flightNumber) · \(sector.routeLabel)")
                                    .font(.headline)
                                    .foregroundStyle(SectorKitColors.inkPrimary)
                                Text(sector.std.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(SectorKitColors.inkSecondary)
                                    .numericMetric()
                            }
                            Spacer()
                            if sectorStore.activeSector?.id == sector.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(SectorKitColors.accentPrimary)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Delete", role: .destructive) {
                            sectorStore.delete(id: sector.id)
                        }
                        Button("Edit") {
                            onEdit(sector)
                        }
                        .tint(SectorKitColors.accentPrimary)
                    }
                }
            }
            .navigationTitle("Roster Sectors")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Family Export Sheet

private struct FamilyExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let sectors: [Sector]
    let homeTimeZone: TimeZone

    private var summary: String {
        FamilyRosterExporter.familySummaryText(sectors: sectors, homeTimeZone: homeTimeZone)
    }

    private var icsFileURL: URL {
        let content = FamilyRosterExporter.familyICS(sectors: sectors, homeTimeZone: homeTimeZone)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SectorKit_Family_Roster.ics")
        try? content.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Plain City Names · Home Local Time (\(homeTimeZone.identifier))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SectorKitColors.inkSecondary)

                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                        .numericMetric()
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SectorKitColors.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    ShareLink(item: icsFileURL) {
                        Label("Share Family Calendar (.ics)", systemImage: "calendar.badge.plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(SectorKitColors.accentPrimary)

                    ShareLink(item: summary) {
                        Label("Share Plain Text Summary", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(16)
            }
            .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
            .navigationTitle("Family Roster Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
