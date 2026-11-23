import SwiftUI

extension DashboardView {
    // MARK: - Sekmeler

    /// "Araç": durum → öncelik → eylem. İlk ekranda en fazla beş blok;
    /// geri kalan her şey "Tüm kontroller" derinliğinde (aşamalı açıklama).
    var vehicleTab: some View {
        VStack(spacing: blockSpacing) {
            bleSecurityBanner
            statusHero
            prioritiesSection
            quickActions
            lastCommandCard
            controlsSection
        }
    }

    /// Yoğunluk tercihi: eski "düzen" seçimi (Klasik/Sportif/Teknik) gevşek,
    /// "Sade" sıkı ritme eşlenir. Düzen sırası artık dinamik (öncelik motoru).
    var compactDensity: Bool {
        (DashboardLayoutStyle(rawValue: layoutName) ?? .classic) == .minimal
    }

    var blockSpacing: CGFloat {
        compactDensity ? DSSpace.xs : DSSpace.md
    }

    // MARK: - Durum şeridi

    var telemetryAgeSeconds: TimeInterval? {
        ble.telemetry.map { Date().timeIntervalSince($0.receivedAt) }
    }

    /// 45 sn üstü gerçekten bayat; 15–45 sn normal dönem arasıdır
    /// (imzalı telemetri ~30 sn aralıklı gelir).
    var heroStatus: DSStatus {
        guard let age = telemetryAgeSeconds else { return .waiting }
        if age < 45 { return .fresh }
        if age < 300 { return .waiting }
        return .stale
    }

    /// Etkin durum: canlı imzalı telemetri → diskteki son bilinen → bilinmiyor.
    var effectiveLocked: Bool? { ble.telemetry?.isLocked ?? stateSnapshot?.isLocked }
    var effectiveTrunkAjar: Bool? {
        ble.telemetry.map { $0.trunkAjar == 1 } ?? stateSnapshot?.isTrunkAjar
    }
    var effectivePowerState: Int? { ble.telemetry?.powerState ?? stateSnapshot?.powerState }

    var lockValueText: String {
        switch effectiveLocked {
        case true: return "Kilitli"
        case false: return "Kilit açık"
        default: return "Kilit bilinmiyor"
        }
    }

    var heroFooter: String {
        if ble.state.isReady {
            return "Komut onayı uygulandı anlamına gelmez; sonuç imzalı telemetriden doğrulanır."
        }
        if let snapshot = stateSnapshot {
            let age = LastSeenSummary.relative(snapshot.observedAt, Date())
            return "Kilit/bagaj yalnız BLE oturumunda okunur. Gösterilen değer \(age) alınan imzalı telemetriden."
        }
        return "Komutlar için dijital anahtar ve taze imzalı durum gerekir."
    }

    /// Bağlantı hazırlanırken düğme metni: kullanıcı "bağlan"a basmadan önce
    /// ne olduğunu görsün (ön bağlantı açılışta kendiliğinden başlar).
    var connectionPhaseText: String? {
        guard !ble.state.isReady else { return nil }
        switch model.link.phase {
        case .searching: return "Araç aranıyor…"
        case .connecting: return "Araçla bağlanıyor…"
        case .authenticating: return "Anahtar doğrulanıyor…"
        case .pairingWait: return "Araç ekranından eşleştirme bekleniyor"
        default: return nil
        }
    }

    /// Düğmeyi pasifleştirmeyen engel metni: kullanıcı yine de deneyebilir.
    var connectionBlockerText: String? {
        guard !ble.state.isReady else { return nil }
        switch model.link.phase {
        case .radioOff: return "Bluetooth kapalı; Ayarlar'dan açın."
        case .repairRequired: return "Araç eşleşmesi yenilenmeli."
        default: return nil
        }
    }

    /// Komut düğmeleri yalnız READY + taze imzalı telemetride etkin.
    var commandsReady: Bool {
        guard ble.state.isReady, let telemetry = ble.telemetry else { return false }
        let age = Date().timeIntervalSince(telemetry.receivedAt)
        guard age >= 0 && age < BLECommandPolicy.telemetryFreshness else { return false }
        if let until = proximity.commandCooldownUntil, Date() < until { return false }
        return true
    }

    var auxiliaryValueText: String {
        guard let aux = telemetry?.auxiliaryBatteryPercent else { return "—" }
        return AuxiliaryBatteryPolicy.percentText(aux) ?? "—"
    }

    var auxiliaryTint: Color {
        guard let assessment = AuxiliaryBatteryPolicy.assess(telemetry?.auxiliaryBatteryPercent) else {
            return telemetry?.auxiliaryBatteryPercent == nil ? ToggTheme.muted : ToggTheme.green
        }
        return assessment.severity == .critical ? ToggTheme.red : ToggTheme.orange
    }

    var statusHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: updatedAt)
        return StatusHero(
            eyebrow: vehicleBadge.uppercased(),
            title: lockValueText,
            subtitle: summary.map { "\($0.relativeText) · \($0.sourceText)" } ?? "Henüz araç verisi alınmadı",
            status: energyStatus,
            metrics: [
                HeroMetric(label: "Batarya", value: battery.map { "%\($0)" } ?? "—",
                           icon: "battery.75", tint: batteryColor),
                HeroMetric(label: "Menzil", value: range.map { "\($0) km" } ?? "—",
                           icon: "road.lanes"),
                HeroMetric(label: "12 V", value: auxiliaryValueText,
                           icon: "bolt.batteryblock", tint: auxiliaryTint)
            ],
            footer: [heroFooter, connectionBlockerText].compactMap { $0 }.joined(separator: " "),
            primaryTitle: ble.state.isReady
                ? "Veriyi yenile"
                : (connectionPhaseText ?? "Araç servisine bağlan"),
            primaryIcon: ble.state.isReady
                ? "arrow.clockwise"
                : (connectionPhaseText == nil ? "antenna.radiowaves.left.and.right" : "hourglass"),
            primaryDisabled: connectionPhaseText != nil,
            primaryAction: {
                if ble.state.isReady {
                    Task { await refresh() }
                } else {
                    toggleConnection()
                }
            }
        )
        .dsAppear(index: 0, reduceMotion: reduceMotion)
    }

    // MARK: - Öncelikler ("şimdi ne önemli")

    var priorityInputs: DashboardPriorities.Inputs {
        var inputs = DashboardPriorities.Inputs()
        inputs.linkReady = ble.state.isReady
        inputs.lastSeenText = LastSeenSummary.make(
            ble: ble.telemetry?.receivedAt, cloud: updatedAt).map {
                "\($0.relativeText) · \($0.sourceText)"
            }
        inputs.telemetryAge = telemetryAgeSeconds
        if let receipt = ble.lastCommandReceipt, receipt.phase == .failed {
            inputs.commandUnverifiedDetail = receipt.detail
                ?? receipt.failureReason?.explanation
        }
        inputs.auxiliaryPercent = telemetry?.auxiliaryBatteryPercent
        let live = model.chargingLive
        inputs.chargingActive = live?.charging == true
        if let target = model.chargingTarget {
            inputs.chargingTargetRemaining = ChargingTargetPolicy.remaining(
                target: target, percent: telemetry?.batteryPercent).map { Int($0.rounded()) }
            if let live, live.charging {
                inputs.chargingEtaText = liveRemainingText(live: live, now: Date())
            }
        }
        inputs.openDoorCount = ble.telemetry?.openDoorCount ?? 0
        inputs.trunkAjar = ble.telemetry?.trunkAjar == 1
        inputs.powerState = ble.telemetry?.powerState
        inputs.weakSignal = ble.rssi.map { $0 <= BleReconnectPolicy.weakSignalThreshold } ?? false
        return inputs
    }

    @ViewBuilder
    var prioritiesSection: some View {
        let items = DashboardPriorities.make(priorityInputs)
        if items.isEmpty {
            EmptyState(icon: "checkmark.circle",
                       title: "Şimdi acil bir şey yok",
                       message: "Bağlantı, 12 V ve son komut durumu normal görünüyor. Ayrıntılar \"Tüm kontroller\" altında.")
        } else {
            VStack(alignment: .leading, spacing: DSSpace.xs) {
                SectionHeader(title: "Şimdi önemli", subtitle: "En fazla üç başlık")
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    PriorityCard(
                        title: item.title,
                        detail: item.detail,
                        icon: priorityIcon(item.kind),
                        severity: prioritySeverity(item.severity),
                        actionTitle: item.actionTitle,
                        action: { handlePriority(item.kind) }
                    )
                    .dsAppear(index: index, reduceMotion: reduceMotion)
                }
            }
        }
    }

    func priorityIcon(_ kind: DashboardPriorities.Kind) -> String {
        switch kind {
        case .connectionLost: return "wifi.slash"
        case .auxiliaryCritical: return "bolt.batteryblock"
        case .lockUnverified: return "questionmark.circle"
        case .doorOpen: return "door.left.hand.open"
        case .telemetryStale: return "clock.badge.exclamationmark"
        case .weakSignal: return "antenna.radiowaves.left.and.right"
        case .chargingTarget: return "bolt.car"
        case .readyToDrive: return "steeringwheel"
        }
    }

    func prioritySeverity(_ severity: DashboardPriorities.Severity) -> DSStatus {
        switch severity {
        case .critical: return .critical
        case .warning: return .unverified
        case .info: return .waiting
        }
    }

    func handlePriority(_ kind: DashboardPriorities.Kind) {
        switch kind {
        case .connectionLost:
            if !ble.state.isReady { toggleConnection() }
        case .lockUnverified:
            showCommands = true
        case .chargingTarget:
            tab = .energy
        case .readyToDrive:
            showQuickStart = true
        default:
            break
        }
    }

    // MARK: - Son komut

    @ViewBuilder
    var lastCommandCard: some View {
        if let receipt = ble.lastCommandReceipt {
            VStack(alignment: .leading, spacing: DSSpace.xs) {
                SectionHeader(title: "Son komut",
                              subtitle: TurkishFormat.date(receipt.updatedAt, format: "HH:mm"))
                VStack(spacing: DSSpace.xs) {
                    DataRow(label: receipt.action,
                            value: receipt.phase == .verified ? "Doğrulandı"
                                 : (receipt.phase == .failed ? "Doğrulanamadı" : "Bekliyor"),
                            detail: receipt.note
                                ?? receipt.detail
                                ?? receipt.failureReason?.explanation,
                            tint: receipt.phase == .verified ? DSColor.positive
                                 : (receipt.phase == .failed ? DSColor.warning : DSColor.muted))
                    if receipt.phase == .failed {
                        Text(receipt.failureReason?.explanation
                             ?? "Araç gerekçe bildirmiyor.")
                            .font(ToggTheme.text(.micro))
                            .foregroundStyle(DSColor.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(DSSpace.md)
                .dsCard()
            }
        }
    }

    // MARK: - Tüm kontroller (aşamalı açıklama)

    var controlsSection: some View {
        VStack(spacing: DSSpace.sm) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showAllControls.toggle()
                }
            } label: {
                HStack(spacing: DSSpace.xs) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(DSColor.accent)
                    Text("Tüm kontroller")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(showAllControls ? "Gizle" : "Klima, cam, yakınlık, güvenlik")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: showAllControls ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DSColor.muted)
                }
                .padding(DSSpace.sm)
                .dsCard()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("vehicle.allControls")

            if showAllControls {
                controlsContent
            }
        }
    }

    var controlsContent: some View {
        VStack(spacing: DSSpace.md) {
            climateCardBlock
            deferredLockRow
            PremiumControlsSection(onWindowCommand: requestWindowCommand, enabled: commandsReady)
                .id("windows.section")
            proximityCard
            geofenceCard
            lastSeenCard
            bleCard
        }
    }

    var climateCardBlock: some View {
        ClimateCard(
            isOn: climate.displayOn,
            known: climate.statusFresh,
            temperature: $climate.targetTemperature,
            busy: climate.isBusy,
            note: climate.note,
            onToggle: { Task { await climate.toggle() } },
            onApplyTemperature: { Task { await climate.applyTemperature() } }
        )
    }

    /// "Enerji": şarj + hedef + geçmiş + 12 V maliyeti. Kart sırası sabittir
    /// (canlı oturum her zaman üstte).
    var energyTab: some View {
        VStack(spacing: blockSpacing) {
            energyHero
            liveChargingCard
            chargingTargetCard
            ChargingBudgetCard(vin: vehicle.vin)
            energyDetails
        }
    }

    /// Enerji durum şeridi: şarj hâli, batarya, hedef ve hedefe kalan.
    /// Hiçbir komut göndermez; değer yoksa "—" / "Kapalı" der.
    var energyHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: updatedAt)
        return StatusHero(
            eyebrow: "ENERJİ",
            title: chargingHeroTitle,
            subtitle: summary.map { "\($0.relativeText) · \($0.sourceText)" } ?? "Henüz veri alınmadı",
            status: heroStatus,
            statusDetail: heroStatus.text,
            metrics: [
                HeroMetric(label: "Batarya", value: battery.map { "%\($0)" } ?? "—",
                           icon: "battery.75", tint: batteryColor),
                HeroMetric(label: "Hedef", value: model.chargingTarget.map { "%\($0)" } ?? "Kapalı",
                           icon: "target"),
                HeroMetric(label: "Kalan", value: remainingToTargetText,
                           icon: "flag.checkered")
            ],
            footer: "Enerji (kWh/kW) telemetrisi gelmiyor; yüzdeler bulut veya imzalı telemetriden. Uygulama şarjı durdurmaz.",
            primaryTitle: "Veriyi yenile",
            primaryIcon: "arrow.clockwise",
            primaryAction: { Task { await refresh() } }
        )
        .dsAppear(index: 0, reduceMotion: reduceMotion)
    }

    var chargingHeroTitle: String {
        if model.chargingLive?.charging == true { return "Şarj sürüyor" }
        let label = chargingLabel
        guard label != "—" else { return "Şarj durumu bilinmiyor" }
        return label
    }

    /// Şarj durumu: canlı oturum → şarj sürüyor/yok; veri yoksa "Bekleniyor".
    var energyStatus: DSStatus {
        if model.chargingLive?.charging == true { return .charging }
        if chargingLabel == "—" { return .waiting }
        return .idle
    }

    var remainingToTargetText: String {
        guard let target = model.chargingTarget,
              let remaining = ChargingTargetPolicy.remaining(
                target: target, percent: telemetry?.batteryPercent) else { return "—" }
        return "%\(Int(remaining.rounded()))"
    }

    /// Geçmiş, hesaplama ve istasyonlar ilk ekranı doldurmasın: aşamalı açılır.
    var energyDetails: some View {
        VStack(spacing: DSSpace.sm) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showEnergyDetails.toggle()
                }
            } label: {
                HStack(spacing: DSSpace.xs) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(DSColor.accent)
                    Text("Geçmiş ve araçlar")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer(minLength: DSSpace.xs)
                    Text(showEnergyDetails ? "Gizle" : "Geçmiş, hesaplama, istasyonlar")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: showEnergyDetails ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DSColor.muted)
                }
                .padding(DSSpace.sm)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .dsCard()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("energy.details")

            if showEnergyDetails {
                VStack(spacing: DSSpace.md) {
                    chargingHistoryCard
                    chargingCalculator
                    seyahatnameLink
                    trugoStations
                }
            }
        }
    }

    var seyahatnameLink: some View {
        Button { showExperience = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "chart.bar.xaxis")
                    .font(ToggTheme.text(.lead)).foregroundStyle(ToggTheme.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Seyahatname")
                        .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                    Text("Yolculuk, şarj ve karşılaştırma kayıtları")
                        .font(ToggTheme.text(.micro)).foregroundStyle(ToggTheme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(ToggTheme.muted)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .dsCard()
        }
        .buttonStyle(.plain)
    }

    /// "Bakım": sağlık + servis + sürüş istatistikleri + tanı.
    var careTab: some View {
        VStack(spacing: blockSpacing) {
            careHero
            healthTab
            MaintenanceCard(vin: vehicle.vin, odometer: telemetry?.odometerKM)
            drivingStatsCard
            careDetails
        }
    }

    /// Bakım durum şeridi: tek bakışta "bir şey var mı". Uyarı yoksa
    /// "Araç sağlıklı" der; veri yoksa susmaz, "Sağlık verisi yok" der.
    var careHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: updatedAt)
        return StatusHero(
            eyebrow: "BAKIM",
            title: healthHeadline,
            subtitle: summary.map { "\($0.relativeText) · \($0.sourceText)" } ?? "Henüz veri alınmadı",
            status: careStatus,
            metrics: [
                HeroMetric(label: "12 V", value: telemetry?.auxiliaryBatteryPercent.map { "%\(Int($0.rounded()))" } ?? "—",
                           icon: "car.battery", tint: careAuxiliaryTint),
                HeroMetric(label: "Lastik", value: lowestTirePSI.map { "\(Int($0.rounded())) PSI" } ?? "—",
                           icon: "circle.dashed", tint: careTireTint),
                HeroMetric(label: "İç sıcaklık", value: telemetry?.insideTemperatureC.map { String(format: "%.1f °C", $0) } ?? "—",
                           icon: "thermometer.medium")
            ],
            footer: "12 V ve lastik değerleri imzalı telemetriden gelir; eksik değer \"—\" kalır, 0'a çevrilmez.",
            primaryTitle: "Veriyi yenile",
            primaryIcon: "arrow.clockwise",
            primaryAction: { Task { await refresh() } }
        )
        .dsAppear(index: 0, reduceMotion: reduceMotion)
    }

    var lowestTirePSI: Double? {
        (telemetry?.tires ?? []).compactMap(\.pressurePSI).min()
    }

    var healthHeadline: String {
        if telemetry?.brakeWarning == true { return "Fren uyarısı var" }
        if telemetry?.engineWarning == true { return "Motor uyarısı var" }
        if let aux = telemetry?.auxiliaryBatteryPercent, aux < 40 { return "12 V akü zayıf" }
        if let low = lowestTirePSI, low < TirePressurePolicy.default.lowThresholdPSI {
            return "Lastik basıncı düşük"
        }
        guard telemetry != nil else { return "Sağlık verisi yok" }
        // Uyarı yokluğu "sağlıklı" demek için yeterli değil: lastik gelmiyorsa söyle.
        guard lowestTirePSI != nil else { return "Lastik verisi yok" }
        return "Araç sağlıklı"
    }

    var careStatus: DSStatus {
        if telemetry?.brakeWarning == true || telemetry?.engineWarning == true { return .critical }
        if let aux = telemetry?.auxiliaryBatteryPercent, aux < 40 { return .critical }
        if let low = lowestTirePSI, low < TirePressurePolicy.default.criticalThresholdPSI { return .critical }
        return heroStatus
    }

    var careAuxiliaryTint: Color {
        guard let aux = telemetry?.auxiliaryBatteryPercent else { return DSColor.muted }
        if aux >= 60 { return DSColor.positive }
        if aux >= 40 { return DSColor.warning }
        return DSColor.negative
    }

    var careTireTint: Color {
        guard let low = lowestTirePSI else { return DSColor.muted }
        if low < TirePressurePolicy.default.criticalThresholdPSI { return DSColor.negative }
        if low < TirePressurePolicy.default.lowThresholdPSI { return DSColor.warning }
        return DSColor.positive
    }

    /// Tanı ve bağlantı ayrıntısı ilk ekranı doldurmasın.
    var careDetails: some View {
        VStack(spacing: DSSpace.sm) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showCareDiagnostics.toggle()
                }
            } label: {
                HStack(spacing: DSSpace.xs) {
                    Image(systemName: "waveform.path.ecg").foregroundStyle(DSColor.accent)
                    Text("Tanı ve bağlantı")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer(minLength: DSSpace.xs)
                    Text(showCareDiagnostics ? "Gizle" : "BLE tanısı, olaylar")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: showCareDiagnostics ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DSColor.muted)
                }
                .padding(DSSpace.sm)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .dsCard()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("care.diagnostics")

            if showCareDiagnostics {
                technicalOverview
            }
        }
    }

    var accountTab: some View {
        NavigationStack {
            AccountCenterView(api: model.api)
        }
    }

    var healthTab: some View {
        VehicleHealthCard(
            auxiliaryBattery: telemetry?.auxiliaryBatteryPercent,
            auxiliaryTrend: auxiliaryTrend,
            tires: telemetry?.tires ?? [],
            insideTemperature: telemetry?.insideTemperatureC,
            brakeWarning: telemetry?.brakeWarning,
            engineWarning: telemetry?.engineWarning,
            driveMode: telemetry?.driveModeText,
            chargingState: chargingLabel,
            updatedAt: updatedAt
        )
    }
}
import SwiftUI

extension DashboardView {

    var body: some View {
        ZStack {
            ToggTheme.background.ignoresSafeArea()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        dashboardHeader

                    switch tab {
                    case .vehicle: vehicleTab
                    case .energy: energyTab
                    case .care: careTab
                    case .account: accountTab
                    }

                    if let facingError {
                        ErrorBanner(
                            error: facingError,
                            onRetry: { Task { await refresh() } },
                            onDismiss: { self.facingError = nil }
                        )
                    } else if let error {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(ToggTheme.pink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .onAppear {
                    wireProximityCallbacks()
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-scrollChargingCalculator") {
                        showEnergyDetails = true
                        scheduleScrollChargingCalculator(proxy: proxy)
                    }
                            if let arg = ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix("-openTab=") }),
                       let value = DashboardTab(rawValue: String(arg.dropFirst("-openTab=".count))) {
                        tab = value
                    }
                    if ProcessInfo.processInfo.arguments.contains("-scrollCamControls") {
                        showAllControls = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            withAnimation(reduceMotion ? nil : .default) {
                                proxy.scrollTo("windows.section", anchor: .top)
                            }
                        }
                    }
                    if ProcessInfo.processInfo.arguments.contains("-scrollQuickActions") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            withAnimation { proxy.scrollTo("quickActions", anchor: .top) }
                        }
                    }
                    #endif
                }
            }
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .toolbar(.hidden, for: .navigationBar)
        .task { if !usesUITestFixture { await liveLoop() } }
        .task { if !usesUITestFixture { await climateLoop() } }
        .task { if !usesUITestFixture { await prefetchCertificate() } }
        .task {
            loadProximitySettings()
            loadCertificateProvenance()
        }
        .task {
            restoreDeferredLockTicketIfNeeded()
            showLastKnownCloudTelemetryIfNeeded()
        }
        .onAppear {
            // Saatten gelen otomasyon anahtarı panodaki geçiş mantığına
            // delegasyon: dönen değer kalibrasyon geçerliyse true.
            // DashboardView bir struct: kopya aynı @State deposunu paylaşır,
            // bu nedenle kapanış doğrudan metodu çağırabilir.
            model.proximityToggleHandler = { enabled in
                setProximityEnabled(enabled)
            }
        }
        }
        .onReceive(ble.$state) { state in
            print("[BLE] state -> \(state.description)")
            handleBLEState(state)
        }
        .onReceive(ble.$rssi) { value in
            guard let value else { return }
            proximity.rssiSamples.append(value)
            if proximity.rssiSamples.count > 5 {
                proximity.rssiSamples.removeFirst(proximity.rssiSamples.count - 5)
            }
            feedProximityCalibrationSuggestion(value)
            processProximityRSSI(value)
            processDeferredLockTicket(value)
        }
        .onReceive(ble.$lastEvent) { event in
            guard proximity.enabled,
                  let outcome = ProximityCommandNotice.outcome(forEvent: event) else { return }
            proximity.status = event
            handleAutomaticCommandOutcome(outcome)
        }
        .onReceive(ble.$lockConfirmationCount) { count in
            guard let previous = lastLockSoundCount else {
                lastLockSoundCount = count
                return
            }
            guard count > previous else { return }
            lastLockSoundCount = count
            LockConfirmationSound.playDoubleBeep()
            // Kilit/kilit açma komutu imzalı telemetriyle doğrulandıysa widget
            // kaydına yazılır; klima/bagaj gibi diğer komutlar etiket
            // filtresiyle dışarıda kalır.
            VehicleCommandStatusStore.markVerified(true, ifLabelMatches: { label in
                label.lowercased().contains("kilit")
            })
            if proximity.awaitingLockConfirmation {
                proximity.awaitingLockConfirmation = false
                proximity.pendingAutoLockTask?.cancel()
                proximity.pendingAutoLockTask = nil
                startProximityAutoOffTimer()
            }
        }
        .onReceive(ble.$telemetry) { telemetry in
            guard let telemetry else { return }
            VehicleStateSnapshotStore.save(telemetry, vin: vehicle.vin)
            stateSnapshot = VehicleStateSnapshotStore.load(vin: vehicle.vin)
        }
        .onReceive(ble.$lastCommandReceipt) { receipt in
            guard let receipt else { return }
            // Komutun imzalı telemetri sonucu widget + saat kaydına yazılır.
            // Bağlantı komuttan hemen sonra kopsa bile saat "doğrulanamadı"
            // görür; sessiz kaybolma yok. Yön eşleşmesi: "Kilidi aç" →
            // "Kilit açma"; "Kilitle"/cam akışı → "Kilitleme".
            let action = receipt.action.lowercased()
            let matchesLock: (String) -> Bool = { label in
                let l = label.lowercased()
                if action.contains("kilidi aç") { return l.contains("kilit aç") }
                if action.contains("kilit") { return l.contains("kilit") && !l.contains("aç") }
                return false
            }
            switch receipt.phase {
            case .verified:
                // Yayın, depo değişikliğini dinleyen tek noktadan yapılır.
                VehicleCommandStatusStore.markVerified(
                    true, ifLabelMatches: matchesLock, note: receipt.note
                )
            case .failed:
                VehicleCommandStatusStore.markVerified(false, ifLabelMatches: matchesLock)
            default:
                break
            }
        }
        .onAppear {
            // Palet göçü: eski değer (togg/ocean/graphite) seçicide karşılık
            // bulamaz; kurumsala yazılır ki VoiceOver doğru seçiliyi bildirsin.
            if !ToggThemeStyle.selectable.contains(where: { $0.rawValue == themeName }) {
                themeName = ToggThemeStyle.corporate.rawValue
            }
            stateSnapshot = VehicleStateSnapshotStore.load(vin: vehicle.vin)
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-seedStateSnapshot"),
               stateSnapshot == nil {
                let seeded = BleTelemetry(locked: 1, doors: [0, 0, 0, 0], trunkAjar: 0,
                                          powerState: 3, counter: 1,
                                          receivedAt: Date().addingTimeInterval(-7_200))
                VehicleStateSnapshotStore.save(seeded, vin: vehicle.vin)
                stateSnapshot = VehicleStateSnapshotStore.load(vin: vehicle.vin)
            }
            #endif
            // İlk açılış tanıtımı: bir kez; UI testlerinde atlanır.
            let args = ProcessInfo.processInfo.arguments
            if !onboardingSeen,
               !args.contains("-uiTestFixture"),
               !args.contains("-uiTestSignedOut"),
               !args.contains("-skipOnboarding") {
                showOnboarding = true
            }
        }
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-openDriveExperience") {
                showExperience = true
            }
            if ProcessInfo.processInfo.arguments.contains("-openChargingTab")
                || ProcessInfo.processInfo.arguments.contains("-scrollChargingCalculator") {
                tab = .energy
                // Hesaplayıcı artık "Geçmiş ve araçlar" derinliğinde: test için aç.
                showEnergyDetails = true
            }
            if ProcessInfo.processInfo.arguments.contains("-openCommands") {
                showCommands = true
            }
            if ProcessInfo.processInfo.arguments.contains("-autoDigitalKey"), ble.state.isDisconnected {
                keepBLEConnected = true
                model.link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
                model.link.start()
            }
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-voiceMicTest") {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    let result = await voice.runMicrophoneDiagnostic()
                    print("[Voice] mikrofon tanı: \(result)")
                }
            }
            if arguments.contains("-voiceRecorderTest") {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    let result = await voice.runRecorderTest()
                    print("[Voice] kayıt testi sonucu: \(result)")
                }
            }
            if let index = arguments.firstIndex(of: "-voiceDemo"), arguments.indices.contains(index + 1) {
                let text = arguments[index + 1]
                showVoice = true
                Task { @MainActor in
                    let parsed = VoiceCommandParser().parseDetailed(text)
                    if parsed.command.isAction {
                        for _ in 0..<36 {
                            if ble.state.isReady,
                               let state = ble.telemetry,
                               Date().timeIntervalSince(state.receivedAt) < 10 {
                                break
                            }
                            try? await Task.sleep(nanoseconds: 500_000_000)
                        }
                    } else {
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                    }
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    voice.submit(text)
                }
            }
        }
        #endif
        .onChange(of: climate.targetTemperature) { value in
            climateSettings.setTarget(value, vin: vehicle.vin)
        }
        .onChange(of: vehicle.vin) { _ in
            // Araç değişince klima durumu eski araçtan taşınmaz: eski
            // aracın <90 sn "taze" durumuyla yeni araca komut gitmesin.
            // Hedef yeni aracın kaydından yüklenir; komut gönderilmez.
            climate.isOn = false
            climate.isKnown = false
            climate.statusAt = nil
            climate.pending = nil
            climate.note = nil
            climate.loadTarget()
            Task { await climate.refresh() }
        }
        .onChange(of: proximity.profile) { profile in
            proximitySettings.setProfileRaw(profile.rawValue, vin: vehicle.vin)
            if !proximity.enabled, let calibration = proximityCalibration, calibration.isValid {
                proximity.gate = ProximityGate(calibration: calibration, profile: profile)
                proximity.guard_ = ProximityCycleGuard()
                proximity.latencyMeter = ProximityLatencyMeter()
                proximity.lastLatency = nil
            }
        }
        .onChange(of: proximity.autoOffMinutes) { value in
            proximitySettings.setAutoOffMinutes(value, vin: vehicle.vin)
        }
        .onChange(of: proximity.autoOffCustomText) { value in
            if let minutes = Int(value), (1...1440).contains(minutes) {
                proximitySettings.setAutoOffCustomMinutes(minutes, vin: vehicle.vin)
            }
        }
        .onChange(of: commandsReady) { ready in
            if ready { finishReadyNotice(success: true) }
        }
        .onChange(of: ble.telemetry?.openDoorCount) { count in
            // Kapı açıldıysa açma grace'i biter; uzaklaşınca normal kilitleme çalışır.
            if (count ?? 0) > 0 { proximity.lastAutoUnlockAt = nil }
        }
        .onChange(of: model.link.phase) { phase in
            switch phase {
            case .stopped, .radioOff, .repairRequired:
                finishReadyNotice(success: false)
            default:
                break
            }
        }
        .onChange(of: telemetry?.batteryPercent) { value in
            guard !chargeStartInitialized, let value, value.isFinite else { return }
            chargeStartInitialized = true
            let start = min(100, max(0, value.rounded()))
            chargeStartPercent = start
            if chargeTargetPercent < start { chargeTargetPercent = start }
        }
        .onChange(of: chargeStartPercent) { value in
            if value > chargeTargetPercent { chargeTargetPercent = value }
        }
        .onChange(of: chargeTargetPercent) { value in
            updateChargeStartPercentIfNeeded(value)
        }
        .refreshable { await refresh() }
        .alert(item: $alert) { item in
            switch item {
            case .notice(let text):
                return Alert(
                    title: Text("Henüz bağlı değil"),
                    message: Text(text),
                    dismissButton: .default(Text("Tamam"))
                )
            case .confirm(let command):
                return Alert(
                    title: Text("Komut gönderilsin mi?"),
                    message: Text(command.detail),
                    primaryButton: .destructive(Text("Gönder")) { approve(command) },
                    secondaryButton: .cancel(Text("Vazgeç")) { voiceSourcedConfirm = false }
                )
            }
        }
        .confirmationDialog(
            "Yakınlık otomasyonu açılsın mı?",
            isPresented: $showProximityConfirmation,
            titleVisibility: .visible
        ) {
            Button("Etkinleştir", role: .destructive) { setProximityEnabled(true) }
            Button("Vazgeç", role: .cancel) { }
        } message: {
            Text("Uygulama ekrandayken yeni yaklaşma algılanırsa kilit açılır. Uzaklaşınca, tüm kapılar kapalı ve araç beklemedeyse kilitleme komutu gönderilir; kilit onaylanınca camlar da kapatılmaya çalışılır. Cam konumu telemetride yok, bu yüzden sonuç doğrulanamaz. Arka planda araç komutu gönderilmez.")
        }
        .sheet(isPresented: $showVoice) {
            VoiceSheet(voice: voice) { text in
                handleVoiceUtterance(text)
            }
        }
        .sheet(isPresented: $showBLESetupGuide) {
            BLESetupGuideSheet(ble: ble)
        }
        .sheet(isPresented: $showKeyDiscovery) {
            KeyDiscoveryView(ble: ble, vin: vehicle.vin)
        }
        .sheet(isPresented: $showProximityGuide) {
            ProximityCalibrationSheet(
                vin: vehicle.vin,
                currentRSSI: ble.rssi,
                rssiAge: ble.rssiUpdatedAt.map { Date().timeIntervalSince($0) },
                bleReady: ble.state.isReady,
                nearSample: proximity.nearSample,
                farSample: proximity.farSample,
                calibrationValid: proximityCalibration?.isValid == true,
                profile: proximity.profile,
                onCaptureNear: { captureProximitySample(isNear: true) },
                onCaptureFar: { captureProximitySample(isNear: false) },
                onReset: resetProximityCalibration
            )
        }
        .sheet(isPresented: $showScenarioGuide, onDismiss: { scenarioGuideSection = nil }) {
            ScenarioGuideSheet(
                initialSection: scenarioGuideSection,
                live: ScenarioLiveStatus(
                    bleReady: ble.state.isReady,
                    automationEnabled: proximity.enabled,
                    calibrationValid: proximityCalibration?.isValid,
                    telemetryFresh: updatedAt.map { Date().timeIntervalSince($0) < 300 }
                )
            )
        }
        .sheet(isPresented: $showOnboarding) {
            FirstRunSheet()
                .onDisappear { onboardingSeen = true }
        }
        .sheet(isPresented: $showDesignPreview) {
            DesignPreviewView()
        }
        .sheet(isPresented: $showQuickStart) {
            QuickStartView()
                .environmentObject(ble)
        }
        .sheet(isPresented: $showCommands) {
            NavigationStack {
                CommandView(vehicle: vehicle, api: model.api, linkStatus: model.linkStatus)
                    .environmentObject(ble)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Kapat") { showCommands = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showDiscovery) {
            NavigationStack {
                DiscoveryView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Kapat") { showDiscovery = false }
                        }
                    }
            }
        }
        .navigationDestination(isPresented: $showDetail) {
            VehicleDetail(vehicle: vehicle, api: model.api)
        }
        .navigationDestination(isPresented: $showService) {
            ServiceView(vehicle: vehicle, api: model.api)
        }
        .navigationDestination(isPresented: $showExperience) {
            DriveExperienceView(vehicle: vehicle, api: model.api)
        }
        .navigationDestination(isPresented: $showStations) {
            ChargingStationsView()
        }
    }
}
