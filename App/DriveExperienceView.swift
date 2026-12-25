import SwiftUI

struct DriveExperienceView: View {
    let vehicle: Vehicle
    let api: ToggAPI

    @State var kind = ProcessInfo.processInfo.arguments.contains("-experienceCharges")
        ? ExperienceKind.charges : ExperienceKind.journeys
    @State var chartMetric = ExperienceChartMetric.distance
    @State private var showPeriodPicker = false
    @State private var period: String = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-experiencePeriod"), index + 1 < args.count,
           ["Weekly", "Monthly", "Annual"].contains(args[index + 1]) {
            return args[index + 1]
        }
        #endif
        return "Monthly"
    }()
    /// Sunucuya gönderilen dönem çapası: yıllık "2026", aylık "2026-10", haftalık "2026-10-19".
    @State private var anchor: String? = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-experienceAnchor"), index + 1 < args.count {
            return args[index + 1]
        }
        #endif
        return nil
    }()
    @State private var dashboard: ExperienceDashboard?
    @State var selectedSummaryID: String?
    @State var metrics: [ExperienceMetric] = []
    @State var bars: [ExperienceBar] = []
    @State var chargeTypeStats: [ChargeTypeStat] = []
    @State var chargeTypesLoading = false
    @State var chargeTypesIncomplete = false
    @State private var costComparison: ChargeCostComparison?
    @State private var exportFile: ExperienceExportFile?
    @State private var records: [ExperienceRecord] = []
    @State private var offset = 0
    @State private var hasMore = false
    @State private var busy = false
    @State private var summaryBusy = false
    @State private var error: String?
    @State private var summaryError: String?
    @State private var loadedSummary = false
    @State var raw = ""
    @State var rawSummary = ""
    @State var detailTarget: ExperienceDetailTarget?
    @State private var requestGeneration = 0
    @State private var summaryGeneration = 0
    @AppStorage(EnergyPricing.storageKey) var pricePerKWh = EnergyPricing.defaultPricePerKWh

    private let periods: [(String, String)] = [
        ("Weekly", "Haftalık"), ("Monthly", "Aylık"), ("Annual", "Yıllık")
    ]

    var body: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    titleCard
                    priceCard
                    DriveInsightCard(vin: vehicle.vin)

                    if summaryBusy && dashboard == nil {
                        ProgressView().tint(DSColor.accent).padding(24)
                    }
                    if let summaryError {
                        errorBanner(summaryError)
                    }
                    if let dashboard {
                        summaryView(dashboard)
                    }

                    selector

                    if let error {
                        errorBanner(error)
                    }

                    if !metrics.isEmpty {
                        periodMetricsCard
                    }
                    if kind == .charges, let costComparison {
                        costComparisonCard(costComparison)
                    }
                    if !bars.isEmpty {
                        chartCard
                    }
                    if kind == .charges && (!chargeTypeStats.isEmpty || chargeTypesLoading) {
                        chargeTypeCard
                    }

                    if busy && records.isEmpty {
                        ProgressView().tint(DSColor.accent).padding(28)
                    }
                    if records.isEmpty && !busy {
                        Text("Bu dönem için kayıt bulunamadı.")
                            .font(.footnote).foregroundStyle(DSColor.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Color.clear.frame(height: 1).id("records")

                    if !records.isEmpty {
                        HStack {
                            Text("Kayıtlar")
                                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                            Spacer()
                            Text("\(records.count)")
                                .font(ToggTheme.text(.caption, weight: .semibold))
                                .foregroundStyle(DSColor.muted)
                            Button { prepareExport() } label: {
                                Label("Dışa aktar", systemImage: "square.and.arrow.up")
                                    .font(ToggTheme.text(.micro, weight: .semibold))
                                    .foregroundStyle(DSColor.accent)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Yüklenen \(records.count) kaydı CSV dosyası olarak paylaşır")
                        }
                    }

                    ForEach(records) { record in
                        recordCard(record)
                    }

                    if hasMore {
                        Button { Task { await load(reset: false) } } label: {
                            Label("Daha fazla yükle", systemImage: "arrow.down.circle")
                                .font(ToggTheme.text(.body, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.accent))
                        }
                        .buttonStyle(.plain)
                        .disabled(busy)
                    }

                    technicalResponse

                    Text("Veriler Togg Drive Experience servisinden alınır. Topluluk karşılaştırması, maliyet ve konum alanları yalnız sunucu değer döndürdüğünde gösterilir; eksik değerler tahmin edilmez.")
                        .font(.caption2).foregroundStyle(DSColor.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(20)
            }
            .refreshable {
                await loadSummary()
                await load(reset: true)
            }
            #if DEBUG
            .onChange(of: records.count) { _, count in
                guard count > 0 else { return }
                if ProcessInfo.processInfo.arguments.contains("-scrollDriveRecords") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        proxy.scrollTo("records", anchor: .top)
                    }
                }
                if ProcessInfo.processInfo.arguments.contains("-openDriveDetail"),
                   let first = records.first(where: { $0.detailID != nil }),
                   let detailID = first.detailID {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        detailTarget = ExperienceDetailTarget(kind: first.kind, detailID: detailID)
                    }
                }
            }
            #endif
            }
        }
        .navigationTitle("Sürüş & Şarj")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        await loadSummary()
                        await load(reset: true)
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(busy || summaryBusy)
                .accessibilityLabel("Analizi yenile")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    prepareReport()
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Raporu paylaş")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    toggleDriveActivity()
                } label: {
                    Image(systemName: DriveLiveActivityController.isActive ? "stop.circle" : "car.circle")
                }
                .accessibilityLabel(DriveLiveActivityController.isActive ? "Canlı sürüşü durdur" : "Canlı sürüşü göster")
            }
        }
        .task {
            guard !loadedSummary else { return }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-openDriveCharges") {
                kind = .charges
            }
            #endif
            await loadSummary()
            await load(reset: true)
        }
        .sheet(item: $detailTarget) { target in
            ExperienceDetailSheet(api: api, vin: vehicle.vin, target: target,
                                  pricePerKWh: pricePerKWh)
        }
        .sheet(isPresented: $showPeriodPicker) {
            PeriodPickerSheet(period: period, initialAnchor: anchor) { selected in
                anchor = selected
                Task { await load(reset: true) }
            }
        }
        .sheet(item: $exportFile) { file in
            ShareSheet(items: [file.url])
        }
    }

    // MARK: - Seçim

    private var selector: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(ExperienceKind.allCases, id: \.rawValue) { item in
                    Button {
                        guard kind != item else { return }
                        kind = item
                        chartMetric = item == .charges ? .energy : .distance
                        Task { await load(reset: true) }
                    } label: {
                        Text(item.title)
                            .font(ToggTheme.text(.body, weight: .bold))
                            .foregroundStyle(kind == item ? .black : .white)
                            .frame(maxWidth: .infinity).frame(height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(kind == item ? DSColor.accent : DSColor.surfaceVariant)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                ForEach(periods, id: \.0) { item in
                    Button {
                        guard period != item.0 else { return }
                        period = item.0
                        anchor = nil
                        Task { await load(reset: true) }
                    } label: {
                        Text(item.1)
                            .font(ToggTheme.text(.caption, weight: .semibold))
                            .foregroundStyle(period == item.0 ? .black : .white)
                            .frame(maxWidth: .infinity).frame(height: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(period == item.0 ? DSColor.accent : DSColor.surfaceVariant)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                Button { movePeriod(-1) } label: {
                    Label("Önceki", systemImage: "chevron.left")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Önceki dönem")

                Button { showPeriodPicker = true } label: {
                    HStack(spacing: 4) {
                        Text(anchorLabel)
                            .font(ToggTheme.text(.caption, weight: .bold))
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Image(systemName: "calendar")
                            .font(ToggTheme.text(.micro, weight: .semibold))
                    }
                    .foregroundStyle(DSColor.accent)
                    .frame(minWidth: 92)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dönem seç: \(anchorLabel)")

                Button { movePeriod(1) } label: {
                    Label("Sonraki", systemImage: "chevron.right")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 32)
                        .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .disabled(!canMoveForward)
                .opacity(canMoveForward ? 1 : 0.35)
                .accessibilityLabel("Sonraki dönem")
            }
        }
    }

    // MARK: - Dönem gezinme

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    private func anchorDate(from anchor: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = period == "Annual" ? "yyyy" : (period == "Weekly" ? "yyyy-MM-dd" : "yyyy-MM")
        return formatter.date(from: anchor)
    }

    /// Cari ayın gerçek şarj harcamasını panodaki bütçe kartı için önbelleğe alır.
    /// Yalnız aylık görünümde ve bu ay için çalışır; geçmiş aylar bütçeye sayılmaz.
    /// Şarj türü dağılımı için dönemin tüm sayfalarını (en fazla 10 sayfa)
    /// tarar. İlk sayfa zaten yüklü olduğundan yeniden istenmez.
    @MainActor
    private func loadChargeTypeStats(firstPage: Data, nextOffset: Int,
                                     hasMore: Bool, token: Int) async {
        chargeTypesLoading = true
        defer { if token == requestGeneration { chargeTypesLoading = false } }

        var pages = [firstPage]
        var cursor = nextOffset
        var more = hasMore
        var extraRequests = 0

        while more && extraRequests < 9 {
            guard token == requestGeneration else { return }
            do {
                let data = try await api.driveExperience(
                    vin: vehicle.vin, kind: ExperienceKind.charges.rawValue,
                    period: period, offset: cursor, anchor: anchor
                )
                guard token == requestGeneration else { return }
                guard let page = ExperienceFormat.period(from: data, kind: .charges,
                                                         offset: cursor, pricePerKWh: pricePerKWh),
                      page.receivedCount > 0 else {
                    more = false
                    break
                }
                pages.append(data)
                cursor = page.nextOffset
                more = page.hasMore
                extraRequests += 1
            } catch {
                more = false
            }
        }

        guard token == requestGeneration else { return }
        chargeTypeStats = ExperienceFormat.chargeTypeStats(from: pages, pricePerKWh: pricePerKWh)
        chargeTypesIncomplete = more
        #if DEBUG
        if diagnosticsEnabled {
            let summary = chargeTypeStats.map { "\($0.type)|\($0.sessions)|\($0.costTRY)" }.joined(separator: " ; ")
            print("[TYPES] incomplete=\(more) \(summary)")
        }
        #endif
    }

    /// Bugünkü sürüşü Dynamic Island ve kilit ekranında açar ya da kapatır.
    private func toggleDriveActivity() {
        if DriveLiveActivityController.isActive {
            DriveLiveActivityController.end()
        } else if !DriveLiveActivityController.start(vehicleName: vehicle.title, vin: vehicle.vin) {
            self.error = "Bugün için sürüş verisi yok ya da canlı etkinlikler kapalı."
        }
    }

    /// Seyahatname görselini (PNG) üretir ve paylaşım sayfasını açar.
    private func prepareReport() {
        let days = DrivingStatsStore(vin: vehicle.vin).dailySummaries()
        guard !days.isEmpty else {
            self.error = "Paylaşılacak sürüş verisi yok."
            return
        }
        guard let url = DriveReportImage.writePNG(days: days) else {
            self.error = "Rapor görseli oluşturulamadı."
            return
        }
        exportFile = ExperienceExportFile(url: url)
    }

    /// Yüklenen kayıtları CSV dosyasına yazar ve paylaşım sayfasını açar.
    /// Henüz yüklenmemiş sayfalar dışa aktarılmaz; dosya adı dönemi taşır.
    private func prepareExport() {
        let csv = ExperienceExport.csv(records: records)
        guard let data = csv.data(using: .utf8) else {
            self.error = "Dışa aktarma dosyası oluşturulamadı."
            return
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(ExperienceExport.filename(kind: kind, anchor: anchor))
        do {
            try data.write(to: url, options: .atomic)
            exportFile = ExperienceExportFile(url: url)
        } catch {
            self.error = "Dışa aktarma dosyası yazılamadı: \(error.localizedDescription)"
        }
    }

    private func recordChargingSpendIfCurrentMonth(_ data: Data) {
        guard kind == .charges, period == "Monthly" else { return }
        let month = ChargingSpendStore.monthString()
        guard anchor == nil || anchor == month else { return }
        guard let spend = ExperienceFormat.chargeSpend(from: data) else { return }
        let store = ChargingSpendStore(vin: vehicle.vin)
        store.record(amountTRY: spend, month: month)
        NotificationCenter.default.post(name: .chargingBudgetDidChange, object: nil)
        #if DEBUG
        if diagnosticsEnabled {
            print("[BUDGET] month=\(month) spend=\(spend) limit=\(store.monthlyLimit()) cached=\(store.snapshot()?.amountTRY ?? -1)")
        }
        #endif
        ChargingBudgetNotifier.notifyIfNeeded(budget: store.budget(), vin: vehicle.vin, store: store)
    }

    private func anchorString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = period == "Annual" ? "yyyy" : (period == "Weekly" ? "yyyy-MM-dd" : "yyyy-MM")
        return formatter.string(from: date)
    }

    private func shifted(_ date: Date, by steps: Int) -> Date? {
        switch period {
        case "Annual": return utcCalendar.date(byAdding: .year, value: steps, to: date)
        case "Weekly": return utcCalendar.date(byAdding: .day, value: steps * 7, to: date)
        default: return utcCalendar.date(byAdding: .month, value: steps, to: date)
        }
    }

    private var canMoveForward: Bool {
        let base = anchor.flatMap(anchorDate(from:)) ?? Date()
        guard let next = shifted(base, by: 1) else { return false }
        return next <= Date()
    }

    private func movePeriod(_ steps: Int) {
        let base = anchor.flatMap(anchorDate(from:)) ?? Date()
        guard let next = shifted(base, by: steps) else { return }
        guard steps < 0 || next <= Date() else { return }
        anchor = anchorString(for: next)
        Task { await load(reset: true) }
    }

    var anchorLabel: String {
        guard let anchor else {
            switch period {
            case "Annual": return "Bu yıl"
            case "Weekly": return "Bu hafta"
            default: return "Bu ay"
            }
        }
        switch period {
        case "Annual":
            return anchor
        case "Weekly":
            guard let start = anchorDate(from: anchor),
                  let end = utcCalendar.date(byAdding: .day, value: 6, to: start) else { return anchor }
            let day = DateFormatter()
            day.locale = Locale(identifier: "tr_TR")
            day.timeZone = TimeZone(secondsFromGMT: 0)
            day.dateFormat = "d MMM"
            let year = utcCalendar.component(.year, from: end)
            return "\(day.string(from: start)) – \(day.string(from: end)) \(year)"
        default:
            let parts = anchor.split(separator: "-")
            guard parts.count == 2, let month = Int(parts[1]), (1...12).contains(month) else { return anchor }
            let names = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                         "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
            return "\(names[month - 1]) \(parts[0])"
        }
    }

    #if DEBUG
    /// Yalnız `-experienceCharges` ile açılan tanılama oturumunda günlük üretir.
    private var diagnosticsEnabled: Bool {
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-experienceCharges") || args.contains("-experienceDiagnostics")
    }

    /// Sunucunun şarj yanıtında hangi maliyet alanlarını döndürdüğünü görünür kılar.
    /// Yalnız hata ayıklamada ve `-experienceCharges` ile açılan ekranda çalışır.
    private func logChargeFields(_ data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("[CHARGES] yanıt JSON olarak çözülemedi")
            return
        }
        let summary = root["summary"] as? [String: Any] ?? root
        let charges = root["charges"] as? [[String: Any]] ?? []
        for key in ["period_km", "period_energy"] {
            if let items = root[key] as? [[String: Any]], let first = items.first {
                print("[CHARGES] \(key) anahtarlar=\(first.keys.sorted().joined(separator: ","))")
                print("[CHARGES] \(key) ilk=\(first)")
            }
        }
        print("[CHARGES] kayıt sayısı=\(charges.count)")
        print("[CHARGES] summary anahtarları=\(summary.keys.sorted().joined(separator: ","))")
        print("[CHARGES] summary maliyet alanları=\(costFields(summary))")
        for (index, charge) in charges.prefix(3).enumerated() {
            print("[CHARGES] #\(index) anahtarlar=\(charge.keys.sorted().joined(separator: ","))")
            print("[CHARGES] #\(index) maliyet=\(costFields(charge))")
        }
        if let page = ExperienceFormat.period(from: data, kind: .charges, offset: 0, pricePerKWh: pricePerKWh) {
            let summaryLine = page.metrics.map { "\($0.label)=\($0.value)" }.joined(separator: " | ")
            print("[CHARGES] ekranda=\(summaryLine)")
            if let first = page.records.first {
                let line = first.metrics.map { "\($0.label)=\($0.value)" }.joined(separator: " | ")
                print("[CHARGES] ilk kayıt=\(line)")
            }
        }
    }

    private func costFields(_ dictionary: [String: Any]) -> String {
        let fields = dictionary.filter {
            let key = $0.key.lowercased()
            return key.contains("cost") || key.contains("price") || key.contains("amount")
        }
        return fields.isEmpty ? "yok" : fields.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: " | ")
    }
    #endif

    /// Fiyat değişince yeniden istek atmadan son yanıttan maliyet satırlarını günceller.
    func recomputeMetricsFromLastResponse() {
        guard error == nil, !raw.isEmpty,
              let page = ExperienceFormat.period(from: Data(raw.utf8), kind: kind, offset: 0,
                                                 pricePerKWh: pricePerKWh) else { return }
        metrics = page.metrics
        bars = page.bars
        if kind == .charges {
            costComparison = ExperienceFormat.chargeCostComparison(from: Data(raw.utf8),
                                                                  pricePerKWh: pricePerKWh)
        }
    }

    @MainActor
    private func loadSummary() async {
        summaryGeneration += 1
        let token = summaryGeneration
        summaryBusy = true
        summaryError = nil
        defer { if token == summaryGeneration { summaryBusy = false } }
        do {
            let data = try await api.driveExperience(vin: vehicle.vin, kind: "summary")
            guard token == summaryGeneration else { return }
            rawSummary = String(decoding: data, as: UTF8.self)
            guard let parsed = ExperienceFormat.dashboard(from: data) else {
                summaryError = "Analiz özeti beklenen biçimde değil."
                return
            }
            dashboard = parsed
            loadedSummary = true
            if selectedSummaryID == nil || !parsed.sections.contains(where: { $0.id == selectedSummaryID }) {
                selectedSummaryID = parsed.sections.first?.id
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-driveSummaryAllTime"),
               parsed.sections.contains(where: { $0.id == "all_time" }) {
                selectedSummaryID = "all_time"
            }
            #endif
        } catch {
            guard token == summaryGeneration else { return }
            summaryError = error.localizedDescription
        }
    }

    @MainActor
    private func load(reset: Bool) async {
        requestGeneration += 1
        let token = requestGeneration
        #if DEBUG
        if diagnosticsEnabled {
            print("[CHARGES] istek kind=\(kind.rawValue) anchor=\(anchor ?? "nil") period=\(period) offset=\(offset)")
        }
        #endif
        busy = true
        error = nil
        if reset {
            offset = 0
            records = []
            metrics = []
            bars = []
            hasMore = false
            chargeTypeStats = []
            chargeTypesIncomplete = false
            costComparison = nil
        }
        defer { if token == requestGeneration { busy = false } }
        do {
            let data = try await api.driveExperience(
                vin: vehicle.vin, kind: kind.rawValue, period: period, offset: offset, anchor: anchor
            )
            guard token == requestGeneration else { return }
            raw = String(decoding: data, as: UTF8.self)
            #if DEBUG
            if diagnosticsEnabled { logChargeFields(data) }
            #endif
            guard let page = ExperienceFormat.period(from: data, kind: kind, offset: offset,
                                                     pricePerKWh: pricePerKWh) else {
                throw AppError.message("Analiz yanıtı beklenen biçimde değil.")
            }
            recordChargingSpendIfCurrentMonth(data)
            if kind == .charges {
                costComparison = ExperienceFormat.chargeCostComparison(from: data,
                                                                      pricePerKWh: pricePerKWh)
                #if DEBUG
                if diagnosticsEnabled, let costComparison {
                    print("[COMPARE] actual=\(costComparison.actualTRY) estimate=\(costComparison.estimatedTRY) diff=\(costComparison.differenceTRY)")
                }
                #endif
            }
            metrics = page.metrics
            bars = page.bars
            if reset {
                records = page.records
            } else {
                let existing = Set(records.map(\.id))
                records += page.records.filter { !existing.contains($0.id) }
            }
            offset = max(page.nextOffset, offset)
            hasMore = page.hasMore && page.receivedCount > 0
            if kind == .charges, reset {
                let firstPage = data
                Task {
                    await loadChargeTypeStats(firstPage: firstPage, nextOffset: page.nextOffset,
                                             hasMore: page.hasMore, token: token)
                }
            }
        } catch {
            guard token == requestGeneration else { return }
            self.error = error.localizedDescription
            if reset { hasMore = false }
        }
    }
}
