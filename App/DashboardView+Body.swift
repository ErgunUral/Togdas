import SwiftUI

extension DashboardView {
    // MARK: - Sekmeler

    /// "Araç": durum → öncelik → eylem. İlk ekranda en fazla beş blok;
    /// geri kalan her şey "Tüm kontroller" derinliğinde (aşamalı açıklama).
    var vehicleTab: some View {
        VStack(spacing: blockSpacing) {
            bleSecurityBanner
            // Kokpit paneli: üst şerit (durum) + büyük gösterge + araç görseli
            VStack(spacing: DSSpace.md) {
                statusHero
                vehiclePhotoCard
                VehicleSpeedCard(speedKPH: vm.telemetry?.currentSpeedKPH, updatedAt: vm.updatedAt)
                TripOverviewCard(currentTrip: vm.extras?.currentTrip, lastChargeTrip: vm.extras?.lastChargeTrip)
                // Cam verisi API'de yoksa kart "veri yok" uyarısıyla kalıcı olarak
                // görünmesin (TOQ-003); veri gelince aynı kart gösterilir.
                if let positions = vm.extras?.windowPositions, !positions.isEmpty {
                    WindowPositionsCard(positions: positions)
                }
            }
            quickActions
            prioritiesSection
            dailySummarySection
            climateCardBlock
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

    var vehiclePhotoCard: some View {
        VehiclePhotoCard(
            image: vehiclePhoto,
            appearanceImage: vehicleRenderImage,
            appearanceCaption: vehicleColorOverride.map(VehicleAppearance.displayName) ?? vehicleAppearance?.caption,
            plate: vehicle.plate,
            isBusy: vehiclePhotoBusy,
            onPick: handleVehiclePhotoPick,
            onRemove: removeVehiclePhoto,
            gauges: [
                MiniGaugeItem(title: "Batarya",
                              valueText: battery.map { "%\($0)" } ?? "—",
                              progress: battery.map { Double($0) / 100.0 },
                              tint: batteryColor,
                              subtitle: range.map { "\($0) km" }),
                MiniGaugeItem(title: "12 V",
                              valueText: auxiliaryValueText,
                              progress: auxiliaryPercent.map { $0 / 100.0 },
                              tint: auxiliaryTint,
                              subtitle: auxiliaryReadingTime)
            ],
            vin: vehicle.vin
        )
        .task(id: vehicle.vin) {
            loadVehiclePhoto()
            loadVehicleAppearance()
        }
    }

    /// Günlük özet (iOS 26+ ve Apple Intelligence destekli cihazda); diğerlerinde yer kaplamaz.
    @ViewBuilder
    var dailySummarySection: some View {
        if #available(iOS 26.0, *) {
            DailySummaryCard(entries: BLEDiagnosticStore.load().map {
                DailySummaryInput.Entry(date: $0.timestamp, message: $0.message)
            })
        }
    }

    var lockEffectCard: some View {
        LockEffectCard(
            locked: ble.telemetry?.isLocked,
            trunkOpen: ble.telemetry.map { $0.trunkAjar == 1 },
            vin: vehicle.vin,
            markable: vehiclePhoto.map { ($0, .photo) } ?? vehicleRenderImage.map { ($0, .render) }
        )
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
    var effectiveLocked: Bool? { ble.telemetry?.isLocked ?? vm.stateSnapshot?.isLocked }
    var effectiveTrunkAjar: Bool? {
        ble.telemetry.map { $0.trunkAjar == 1 } ?? vm.stateSnapshot?.isTrunkAjar
    }
    var effectivePowerState: Int? { ble.telemetry?.powerState ?? vm.stateSnapshot?.powerState }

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
        if let snapshot = vm.stateSnapshot {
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

    /// 12 V değeri: en son kayıtlı ölçüm (değer ve zamanı aynı kaynaktan gelir);
    /// kayıt yoksa canlı telemetri. Canlı ve geçmiş değer ayrı kaynaklardan
    /// gelip birbiriyle uyuşmuyordu (değer 75, zaman 1 saat önce gibi).
    var auxiliaryPercent: Double? {
        if let latest = storedAuxiliaryHistory.latest { return Double(latest.percent) }
        return vm.telemetry?.auxiliaryBatteryPercent
    }

    /// Son 12 V ölçümünün saati ("17:20"); kayıt yoksa nil.
    var auxiliaryReadingTime: String? {
        storedAuxiliaryHistory.latest.map { $0.recordedAt.formatted(date: .omitted, time: .shortened) }
    }

    var auxiliaryValueText: String {
        guard let aux = auxiliaryPercent else { return "—" }
        return AuxiliaryBatteryPolicy.percentText(aux) ?? "—"
    }

    var auxiliaryTint: Color {
        guard let assessment = AuxiliaryBatteryPolicy.assess(auxiliaryPercent) else {
            return auxiliaryPercent == nil ? DSColor.muted : DSColor.positive
        }
        return assessment.severity == .critical ? DSColor.negative : DSColor.warning
    }

    var statusHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: vm.updatedAt)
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
                HeroMetric(label: "İnternet", value: dataRemainingText,
                           icon: "antenna.radiowaves.left.and.right"),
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
            primaryIconOnly: ble.state.isReady,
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
            ble: ble.telemetry?.receivedAt, cloud: vm.updatedAt).map {
                "\($0.relativeText) · \($0.sourceText)"
            }
        inputs.telemetryAge = telemetryAgeSeconds
        if let receipt = ble.lastCommandReceipt, receipt.phase == .failed {
            inputs.commandUnverifiedDetail = receipt.detail
                ?? receipt.failureReason?.explanation
        }
        inputs.auxiliaryPercent = auxiliaryPercent
        let live = model.chargingLive
        inputs.chargingActive = live?.charging == true
        if let target = model.chargingTarget {
            inputs.chargingTargetRemaining = ChargingTargetPolicy.remaining(
                target: target, percent: vm.telemetry?.batteryPercent).map { Int($0.rounded()) }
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
            vm.tab = .energy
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
                    Text(showAllControls ? "Gizle" : "Cam, otomasyon, konum, Bluetooth")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: showAllControls ? "chevron.up" : "chevron.down")
                        .font(ToggTheme.text(.caption, weight: .bold))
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
            deferredLockRow
            PremiumControlsSection(onWindowCommand: requestWindowCommand, enabled: commandsReady)
                .id("windows.section")
            automationStatusRow
            lastSeenCard
            VehicleLocationCard(location: vehicleLocation, vehicleName: vehicle.title)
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
            onApplyTemperature: { Task { await climate.applyTemperature() } },
            lastTemperature: climateSettings.lastTargetTemperature(vin: vehicle.vin),
            reportedTemperature: climate.reportedTemperature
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
            DrivingLogCard(vin: vehicle.vin, refreshToken: vm.updatedAt)
            energyDetails
        }
    }

    /// Enerji durum şeridi: şarj hâli, batarya, hedef ve hedefe kalan.
    /// Hiçbir komut göndermez; değer yoksa "—" / "Kapalı" der.
    var energyHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: vm.updatedAt)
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
            footer: "Enerji (kWh/kW) telemetrisi gelmiyor; yüzdeler bulut veya imzalı telemetriden. Uygulama şarjı durdurmaz."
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
                target: target, percent: vm.telemetry?.batteryPercent) else { return "—" }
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
                        .font(ToggTheme.text(.caption, weight: .bold))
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
                    .font(ToggTheme.text(.lead)).foregroundStyle(DSColor.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Seyahatname")
                        .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                    Text("Yolculuk, şarj ve karşılaştırma kayıtları")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(DSColor.muted)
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
            VehicleAPIDetailsCard(extras: vm.extras)
            healthTab
            MaintenanceCard(vin: vehicle.vin, odometer: vm.telemetry?.odometerKM)
            drivingStatsCard
            careDetails
        }
    }

    /// Bakım durum şeridi: tek bakışta "bir şey var mı". Uyarı yoksa
    /// "Araç sağlıklı" der; veri yoksa susmaz, "Sağlık verisi yok" der.
    var careHero: some View {
        let summary = LastSeenSummary.make(ble: ble.telemetry?.receivedAt, cloud: vm.updatedAt)
        return StatusHero(
            eyebrow: "BAKIM",
            title: healthHeadline,
            subtitle: summary.map { "\($0.relativeText) · \($0.sourceText)" } ?? "Henüz veri alınmadı",
            status: careStatus,
            metrics: [
                HeroMetric(label: "12 V", value: auxiliaryPercent.map { "%\(Int($0.rounded()))" } ?? "—",
                           icon: "battery.75percent", tint: careAuxiliaryTint),
                HeroMetric(label: "Lastik", value: lowestTirePSI.map { "\(Int($0.rounded())) PSI" } ?? "—",
                           icon: "circle.dashed", tint: careTireTint),
                HeroMetric(label: "İç sıcaklık", value: vm.telemetry?.insideTemperatureC.map { String(format: "%.1f °C", $0) } ?? "—",
                           icon: "thermometer.medium")
            ],
            footer: "12 V ve lastik değerleri imzalı telemetriden gelir; eksik değer \"—\" kalır, 0'a çevrilmez."
        )
        .dsAppear(index: 0, reduceMotion: reduceMotion)
    }

    var lowestTirePSI: Double? {
        (vm.telemetry?.tires ?? []).compactMap(\.pressurePSI).min()
    }

    var healthHeadline: String {
        if vm.telemetry?.brakeWarning == true { return "Fren uyarısı var" }
        if vm.telemetry?.engineWarning == true { return "Motor uyarısı var" }
        if let aux = auxiliaryPercent, aux < 40 { return "12 V akü zayıf" }
        if let low = lowestTirePSI, low < TirePressurePolicy.default.lowThresholdPSI {
            return "Lastik basıncı düşük"
        }
        guard vm.telemetry != nil else { return "Sağlık verisi yok" }
        // Uyarı yokluğu "sağlıklı" demek için yeterli değil: lastik gelmiyorsa söyle.
        guard lowestTirePSI != nil else { return "Lastik verisi yok" }
        return "Araç sağlıklı"
    }

    var careStatus: DSStatus {
        if vm.telemetry?.brakeWarning == true || vm.telemetry?.engineWarning == true { return .critical }
        if let aux = auxiliaryPercent, aux < 40 { return .critical }
        if let low = lowestTirePSI, low < TirePressurePolicy.default.criticalThresholdPSI { return .critical }
        return heroStatus
    }

    var careAuxiliaryTint: Color {
        guard let aux = auxiliaryPercent else { return DSColor.muted }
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
                        .font(ToggTheme.text(.caption, weight: .bold))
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
            auxiliaryBattery: auxiliaryPercent,
            auxiliaryTrend: auxiliaryTrend,
            auxiliaryMonth: storedAuxiliaryHistory.numericValues(count: 30, today: Date()),
            tires: vm.telemetry?.tires ?? [],
            insideTemperature: vm.telemetry?.insideTemperatureC,
            brakeWarning: vm.telemetry?.brakeWarning,
            engineWarning: vm.telemetry?.engineWarning,
            driveMode: vm.telemetry?.driveModeText,
            chargingState: chargingLabel,
            updatedAt: vm.updatedAt
        )
    }
}

extension DashboardView {

    @ViewBuilder
    var bodySheets: some View {
        bodyCore
            .confirmationDialog(
                "Yakınlık otomasyonu açılsın mı?",
                isPresented: $showProximityConfirmation,
                titleVisibility: .visible
            ) {
                Button("Etkinleştir", role: .destructive) { _ = setProximityEnabled(true) }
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
                        telemetryFresh: vm.updatedAt.map { Date().timeIntervalSince($0) < 300 }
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
    }

    @ViewBuilder
    var bodyCore: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        dashboardHeader

                    switch vm.tab {
                    case .vehicle: vehicleTab
                    case .energy: energyTab
                    case .care: careTab
                    case .assistant: assistantTab
                    case .account: accountTab
                    }

                    if let facingError = vm.facingError {
                        ErrorBanner(
                            error: facingError,
                            onRetry: { Task { await refresh() } },
                            onDismiss: { self.vm.facingError = nil }
                        )
                    } else if let error {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(DSColor.negative)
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
                        vm.tab = value
                    }
                    if ProcessInfo.processInfo.arguments.contains("-openChargingTab") {
                        vm.tab = .energy
                        showEnergyDetails = true
                    }
                    if ProcessInfo.processInfo.arguments.contains("-openCommands") {
                        showCommands = true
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
        .onReceive(ble.$state) { state in
            print("[BLE] state -> \(state.description)")
            handleBLEState(state)
        }
        .onReceive(ble.$telemetry) { telemetry in
            // Taze imzalı durum, bekleyen yaklaşmayı karara bağlar.
            // @Published yayını atamadan önce gelir; komut kapısı
            // `ble.telemetry`'yi okuduğundan değerlendirme atamadan sonraya
            // (bir sonraki ana döngü turuna) ertelenir.
            guard telemetry != nil else { return }
            DispatchQueue.main.async {
                proximity.evaluatePendingApproach()
            }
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
        .onReceive(ble.$telemetry) { telemetry in
            // Kilit efekti: imzalı araç durumundaki gerçek değişiklik (kaynak
            // fark etmez: pano, yakınlık, saat, kart anahtar, aracın kendisi).
            guard let telemetry else { return }
            LockEffectTrigger.shared.observe(locked: telemetry.isLocked, at: telemetry.receivedAt)
            // Bagaj: 1 = açık, 0 = kapalı; diğer değerler bilinmiyor sayılır.
            let trunk: Bool? = telemetry.trunkAjar == 1 ? true : (telemetry.trunkAjar == 0 ? false : nil)
            LockEffectTrigger.shared.observe(trunkOpen: trunk, at: telemetry.receivedAt)
        }
        .onReceive(ble.$lastEvent) { event in
            guard proximity.enabled,
                  let outcome = ProximityCommandNotice.outcome(forEvent: event) else { return }
            proximity.status = event
            handleAutomaticCommandOutcome(outcome)
        }
        .onReceive(ble.$lockConfirmationCount) { count in
            guard let previous = vm.lastLockSoundCount else {
                vm.lastLockSoundCount = count
                return
            }
            guard count > previous else { return }
            vm.lastLockSoundCount = count
            // Kilit efektinde korna sesi açıksa çift bip yerine efektin tek kornası çalar.
            if !UserDefaults.standard.bool(forKey: StorageKeys.lockEffectHornSound) {
                LockConfirmationSound.playDoubleBeep()
            }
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
            vm.stateSnapshot = VehicleStateSnapshotStore.load(vin: vehicle.vin)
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
    }
}
}
