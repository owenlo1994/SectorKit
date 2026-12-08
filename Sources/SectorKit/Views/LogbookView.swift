import SwiftUI

private enum LogbookDisplayMode: String, CaseIterable, Identifiable {
    case list = "List"
    case paperCopy = "Paper-Copy 1:1"
    var id: String { rawValue }
}

struct LogbookView: View {
    @Bindable var logbookStore: LogbookStore
    @Binding var prefillSector: Sector?

    @State private var displayMode: LogbookDisplayMode = .list
    @State private var selectedPageIndex: Int = 0
    @State private var showingEditor = false
    @State private var editingEntry: LogbookEntry?

    private var pages: [LogbookPageTotals] {
        logbookStore.paginatedPages(pageSize: 12)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                Picker("View Mode", selection: $displayMode) {
                    ForEach(LogbookDisplayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 8)

                summaryBanner
            }

            if displayMode == .list {
                listBody
            } else {
                paperCopyBody
            }

            Text("Personal flight log & paper-copy aid — not an authority-certified legal document")
                .font(.caption2)
                .foregroundStyle(SectorKitColors.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(SectorKitColors.surfaceCard)
        }
        .background(SectorKitColors.surfaceCanvas.ignoresSafeArea())
        .navigationTitle("Logbook")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !logbookStore.entries.isEmpty {
                    ShareLink(item: logbookStore.exportCSVFileURL()) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Export CSV")
                }
                Button {
                    editingEntry = prefillSector.map { logbookStore.draftEntry(from: $0) }
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Log flight")
            }
        }
        .onChange(of: prefillSector?.id) { _, newID in
            if newID != nil, let sector = prefillSector {
                editingEntry = logbookStore.draftEntry(from: sector)
                showingEditor = true
                prefillSector = nil
            }
        }
        .sheet(isPresented: $showingEditor) {
            LogbookEntryEditorSheet(initialEntry: editingEntry) { saved in
                logbookStore.upsert(saved)
            }
        }
    }

    private var summaryBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Logged Flights")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                Text("\(logbookStore.entries.count)")
                    .font(.headline)
                    .foregroundStyle(SectorKitColors.inkPrimary)
                    .numericMetric()
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("Total Block")
                    .font(.caption)
                    .foregroundStyle(SectorKitColors.inkSecondary)
                Text(LogbookEntry.formatMinutes(logbookStore.totalBlockMinutes()))
                    .font(.headline)
                    .foregroundStyle(SectorKitColors.accentPrimary)
                    .numericMetric()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(SectorKitColors.surfaceCard)
    }

    private var listBody: some View {
        List {
            if logbookStore.entries.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No Flights Logged Yet")
                        .font(.headline)
                        .foregroundStyle(SectorKitColors.inkPrimary)
                    Text("Tap + to log actual OUT/IN times, role, PIC, and explicit takeoffs & landings, or tap Log Flight from Today.")
                        .font(.subheadline)
                        .foregroundStyle(SectorKitColors.inkSecondary)
                }
                .padding(.vertical, 8)
            } else {
                ForEach(logbookStore.entries) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(entry.departureCode) -> \(entry.arrivalCode) · \(entry.flightNumber)")
                                .font(.headline)
                                .foregroundStyle(SectorKitColors.inkPrimary)
                                .numericMetric()
                            Text("\(entry.date.formatted(date: .abbreviated, time: .omitted)) · \(entry.aircraftType) \(entry.registration) · \(entry.role.shortCode)")
                                .font(.caption)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                            Text("OUT \(entry.outTimeText) · IN \(entry.inTimeText) · T/O \(entry.dayTakeoffs + entry.nightTakeoffs) / Ldg \(entry.dayLandings + entry.nightLandings)")
                                .font(.caption2)
                                .foregroundStyle(SectorKitColors.inkSecondary)
                                .numericMetric()
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            Text(LogbookEntry.formatMinutes(entry.blockMinutes))
                                .font(.subheadline.bold())
                                .foregroundStyle(SectorKitColors.inkPrimary)
                                .numericMetric()
                            Button {
                                logbookStore.toggleCopiedToPaper(id: entry.id)
                            } label: {
                                Label(
                                    entry.copiedToPaper ? "Copied" : "Copy",
                                    systemImage: entry.copiedToPaper ? "checkmark.circle.fill" : "circle"
                                )
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(entry.copiedToPaper ? SectorKitColors.statusSafe : SectorKitColors.inkSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingEntry = entry
                        showingEditor = true
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Delete", role: .destructive) {
                            logbookStore.delete(id: entry.id)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var paperCopyBody: some View {
        let safeIdx = min(max(0, selectedPageIndex), max(0, pages.count - 1))
        let page = pages[safeIdx]

        return VStack(spacing: 0) {
            if pages.count > 1 {
                HStack {
                    Button("Prev") {
                        selectedPageIndex = max(0, safeIdx - 1)
                    }
                    .disabled(safeIdx == 0)
                    Spacer()
                    Text("Page \(safeIdx + 1) of \(pages.count)")
                        .font(.caption.weight(.semibold))
                        .numericMetric()
                    Spacer()
                    Button("Next") {
                        selectedPageIndex = min(pages.count - 1, safeIdx + 1)
                    }
                    .disabled(safeIdx >= pages.count - 1)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }

            ScrollView([.horizontal, .vertical]) {
                VStack(alignment: .leading, spacing: 0) {
                    paperHeaderRow
                    Divider()
                    if page.entries.isEmpty {
                        Text("No entries on this page yet.")
                            .font(.subheadline)
                            .foregroundStyle(SectorKitColors.inkSecondary)
                            .padding(20)
                    } else {
                        ForEach(page.entries) { entry in
                            paperRow(entry)
                            Divider()
                        }
                    }
                }
                .background(SectorKitColors.surfaceCard)
            }

            // Sticky Brought Forward / Page Total / Carried Forward Bar
            VStack(spacing: 6) {
                totalsBarRow(
                    label: "Brought Fwd",
                    block: page.broughtForwardBlock,
                    pic: page.broughtForwardPIC,
                    night: page.broughtForwardNight
                )
                totalsBarRow(
                    label: "Page Total",
                    block: page.pageBlock,
                    pic: page.pagePIC,
                    night: page.pageNight
                )
                totalsBarRow(
                    label: "Carried Fwd",
                    block: page.carriedForwardBlock,
                    pic: page.carriedForwardPIC,
                    night: page.carriedForwardNight,
                    highlight: true
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(SectorKitColors.surfaceSubtle)
        }
    }

    private var paperHeaderRow: some View {
        HStack(spacing: 12) {
            Text("Date").frame(width: 78, alignment: .leading)
            Text("Type").frame(width: 52, alignment: .leading)
            Text("Reg").frame(width: 66, alignment: .leading)
            Text("DEP-ARR").frame(width: 78, alignment: .leading)
            Text("OUT-IN").frame(width: 98, alignment: .leading)
            Text("Block").frame(width: 52, alignment: .trailing)
            Text("PIC").frame(width: 52, alignment: .trailing)
            Text("Night").frame(width: 52, alignment: .trailing)
            Text("T/O-Ldg").frame(width: 64, alignment: .center)
            Text("Copied").frame(width: 52, alignment: .center)
        }
        .font(SectorKitTypography.monoCaption(11))
        .foregroundStyle(SectorKitColors.inkSecondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(SectorKitColors.surfaceSubtle)
    }

    private func paperRow(_ entry: LogbookEntry) -> some View {
        let totalTO = entry.dayTakeoffs + entry.nightTakeoffs
        let totalLdg = entry.dayLandings + entry.nightLandings

        return HStack(spacing: 12) {
            Text(Self.paperDateFmt.string(from: entry.date)).frame(width: 78, alignment: .leading)
            Text(entry.aircraftType.isEmpty ? "—" : entry.aircraftType).frame(width: 52, alignment: .leading)
            Text(entry.registration.isEmpty ? "—" : entry.registration).frame(width: 66, alignment: .leading)
            Text("\(entry.departureCode)-\(entry.arrivalCode)").frame(width: 78, alignment: .leading)
            Text("\(entry.outTimeText)/\(entry.inTimeText)").frame(width: 98, alignment: .leading)
            Text(LogbookEntry.formatMinutes(entry.blockMinutes)).frame(width: 52, alignment: .trailing)
            Text(LogbookEntry.formatMinutes(entry.picMinutes)).frame(width: 52, alignment: .trailing)
            Text(LogbookEntry.formatMinutes(entry.nightMinutes)).frame(width: 52, alignment: .trailing)
            Text("\(totalTO)/\(totalLdg)").frame(width: 64, alignment: .center)
            Button {
                logbookStore.toggleCopiedToPaper(id: entry.id)
            } label: {
                Image(systemName: entry.copiedToPaper ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(entry.copiedToPaper ? SectorKitColors.statusSafe : SectorKitColors.inkSecondary)
            }
            .buttonStyle(.plain)
            .frame(width: 52, alignment: .center)
        }
        .font(SectorKitTypography.monoCaption(11))
        .foregroundStyle(SectorKitColors.inkPrimary)
        .numericMetric()
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func totalsBarRow(label: String, block: Int, pic: Int, night: Int, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.caption.weight(highlight ? .bold : .medium))
                .foregroundStyle(highlight ? SectorKitColors.inkPrimary : SectorKitColors.inkSecondary)
            Spacer()
            Text("BLK \(LogbookEntry.formatMinutes(block))  ·  PIC \(LogbookEntry.formatMinutes(pic))  ·  NGT \(LogbookEntry.formatMinutes(night))")
                .font(SectorKitTypography.monoCaption(11))
                .foregroundStyle(highlight ? SectorKitColors.accentPrimary : SectorKitColors.inkPrimary)
                .numericMetric()
        }
    }

    private static let paperDateFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "ddMMMyy"
        return f
    }()
}

private struct LogbookEntryEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let initialEntry: LogbookEntry?
    let onSave: (LogbookEntry) -> Void

    @State private var date: Date
    @State private var flightNumber: String
    @State private var aircraftType: String
    @State private var registration: String
    @State private var depCode: String
    @State private var arrCode: String
    @State private var outText: String
    @State private var inText: String
    @State private var blockMinutes: Int
    @State private var inSeatMinutes: Int
    @State private var picMinutes: Int
    @State private var nightMinutes: Int
    @State private var role: CrewLogRole
    @State private var picName: String
    @State private var dayTO: Int
    @State private var nightTO: Int
    @State private var dayLdg: Int
    @State private var nightLdg: Int
    @State private var copiedToPaper: Bool
    @State private var remarks: String

    init(initialEntry: LogbookEntry?, onSave: @escaping (LogbookEntry) -> Void) {
        self.initialEntry = initialEntry
        self.onSave = onSave
        _date = State(initialValue: initialEntry?.date ?? Date())
        _flightNumber = State(initialValue: initialEntry?.flightNumber ?? "CX506")
        _aircraftType = State(initialValue: initialEntry?.aircraftType ?? "B77W")
        _registration = State(initialValue: initialEntry?.registration ?? "")
        _depCode = State(initialValue: initialEntry?.departureCode ?? "HKG")
        _arrCode = State(initialValue: initialEntry?.arrivalCode ?? "KIX")
        _outText = State(initialValue: initialEntry?.outTimeText ?? "02:00Z")
        _inText = State(initialValue: initialEntry?.inTimeText ?? "05:30Z")
        _blockMinutes = State(initialValue: initialEntry?.blockMinutes ?? 210)
        _inSeatMinutes = State(initialValue: initialEntry?.inSeatMinutes ?? 210)
        _picMinutes = State(initialValue: initialEntry?.picMinutes ?? 0)
        _nightMinutes = State(initialValue: initialEntry?.nightMinutes ?? 0)
        _role = State(initialValue: initialEntry?.role ?? .sic)
        _picName = State(initialValue: initialEntry?.picName ?? "")
        _dayTO = State(initialValue: initialEntry?.dayTakeoffs ?? 0)
        _nightTO = State(initialValue: initialEntry?.nightTakeoffs ?? 0)
        _dayLdg = State(initialValue: initialEntry?.dayLandings ?? 0)
        _nightLdg = State(initialValue: initialEntry?.nightLandings ?? 0)
        _copiedToPaper = State(initialValue: initialEntry?.copiedToPaper ?? false)
        _remarks = State(initialValue: initialEntry?.remarks ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Flight") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Flight Number", text: $flightNumber).textInputAutocapitalization(.characters)
                    TextField("Departure (IATA/ICAO)", text: $depCode).textInputAutocapitalization(.characters)
                    TextField("Arrival (IATA/ICAO)", text: $arrCode).textInputAutocapitalization(.characters)
                    TextField("Aircraft Type", text: $aircraftType).textInputAutocapitalization(.characters)
                    TextField("Registration", text: $registration).textInputAutocapitalization(.characters)
                }

                Section("Actual Times (Int Minutes)") {
                    TextField("OUT (HH:MMZ)", text: $outText)
                    TextField("IN (HH:MMZ)", text: $inText)
                    Button("Calculate Block from OUT / IN") {
                        if let mins = LogbookEntry.minutesBetween(outHHMM: outText, inHHMM: inText) {
                            blockMinutes = mins
                            inSeatMinutes = mins
                        }
                    }
                    Stepper("Block: \(LogbookEntry.formatMinutes(blockMinutes)) (\(blockMinutes)m)", value: $blockMinutes, in: 0...1440, step: 5)
                    Stepper("In-Seat: \(LogbookEntry.formatMinutes(inSeatMinutes))", value: $inSeatMinutes, in: 0...1440, step: 5)
                    Stepper("PIC: \(LogbookEntry.formatMinutes(picMinutes))", value: $picMinutes, in: 0...1440, step: 5)
                    Stepper("Night: \(LogbookEntry.formatMinutes(nightMinutes))", value: $nightMinutes, in: 0...1440, step: 5)
                }

                Section("Role & Explicit Takeoffs / Landings") {
                    Picker("Role", selection: $role) {
                        ForEach(CrewLogRole.allCases) { r in Text(r.displayTitle).tag(r) }
                    }
                    TextField("PIC Name", text: $picName)
                    Stepper("Day Takeoffs: \(dayTO)", value: $dayTO, in: 0...20)
                    Stepper("Night Takeoffs: \(nightTO)", value: $nightTO, in: 0...20)
                    Stepper("Day Landings: \(dayLdg)", value: $dayLdg, in: 0...20)
                    Stepper("Night Landings: \(nightLdg)", value: $nightLdg, in: 0...20)
                }

                Section("Paper Log Status") {
                    Toggle("Copied to Paper Logbook", isOn: $copiedToPaper)
                    TextField("Remarks", text: $remarks)
                }
            }
            .navigationTitle("Log Flight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let entry = LogbookEntry(
                            id: initialEntry?.id ?? UUID(),
                            date: date,
                            flightNumber: flightNumber,
                            aircraftType: aircraftType,
                            registration: registration,
                            departureCode: depCode,
                            arrivalCode: arrCode,
                            outTimeText: outText,
                            inTimeText: inText,
                            blockMinutes: blockMinutes,
                            inSeatMinutes: inSeatMinutes,
                            picMinutes: picMinutes,
                            nightMinutes: nightMinutes,
                            role: role,
                            picName: picName,
                            dayTakeoffs: dayTO,
                            nightTakeoffs: nightTO,
                            dayLandings: dayLdg,
                            nightLandings: nightLdg,
                            copiedToPaper: copiedToPaper,
                            remarks: remarks,
                            linkedSectorID: initialEntry?.linkedSectorID
                        )
                        onSave(entry)
                        dismiss()
                    }
                }
            }
        }
    }
}
