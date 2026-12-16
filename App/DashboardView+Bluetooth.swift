import SwiftUI

extension DashboardView {

    // MARK: - Bluetooth

    /// "Son görülme": araçla en son iletişim (BLE veya bulut, en yeni
    /// kanal). Hiç iletişim yoksa düz metin; asla 0 dakika önce yazılmaz.
    var lastSeenCard: some View {
        let summary = LastSeenSummary.make(
            ble: ble.telemetry?.receivedAt,
            cloud: vm.updatedAt)
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill(DSColor.accent.opacity(0.18)).frame(width: 34, height: 34)
                Image(systemName: "eye")
                    .foregroundStyle(DSColor.accent)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Son görülme")
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                if let summary {
                    Text("\(summary.relativeText) · \(summary.sourceText)")
                        .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                } else {
                    Text("Araç henüz görülmedi")
                        .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                }
            }
            Spacer()
        }
        .padding(16)
        .dsCard()
        .id("lastSeenCard")
        .accessibilityElement(children: .combine)
    }

    var bleCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(bleStatusColor.opacity(0.2)).frame(width: 38, height: 38)
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(ToggTheme.text(.headline)).foregroundStyle(bleStatusColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bluetooth Dijital Anahtar")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text(bleStateTitle)
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(ble.state.isReady && !model.silentRecovery ? DSColor.positive : DSColor.muted)
                }
                Spacer()
                Circle().fill(bleStatusColor).frame(width: 9, height: 9)
            }

            if !model.silentRecovery {
                if let summary = ble.failureSummary, ble.state.isFailed {
                    Label(summary, systemImage: "exclamationmark.triangle.fill")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.warning)
                        .lineLimit(2)
                } else if !ble.lastEvent.isEmpty {
                    Text(ble.lastEvent)
                        .font(.caption2).foregroundStyle(DSColor.muted).lineLimit(2)
                }
            }

            if !ble.state.isReady, !model.linkStatus.isEmpty, model.linkStatus != ble.state.description {
                Text(model.linkStatus)
                    .font(.caption2).foregroundStyle(DSColor.muted).lineLimit(2)
            }

            Button { showBLESetupGuide = true } label: {
                Label("Kurulumu adım adım dinle", systemImage: "speaker.wave.2.fill")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.accent)
            }
            .buttonStyle(.plain)
            // 44 pt dokunma hedefi düğmenin kendisinde (erişilebilirlik denetimi).
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())

            if let rssi = ble.rssi {
                Text("Bağlantı sinyali: \(rssi) dBm")
                    .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            }

            if ble.needsRepair {
                VStack(alignment: .leading, spacing: 6) {
                    Label(PairingRecovery.title, systemImage: "exclamationmark.triangle.fill")
                        .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(DSColor.warning)
                    Text(PairingRecovery.summary)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(PairingRecovery.steps.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step)")
                            .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button {
                        model.link.retryAfterRepair()
                    } label: {
                        Label("Adımları tamamladım, yeniden dene", systemImage: "arrow.clockwise")
                            .font(ToggTheme.text(.caption, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DSColor.warning)
                    .padding(.top, 4)
                    .accessibilityHint("iPhone ve araç tarafında eşleşmeyi yenilediysen bağlantıyı tekrar dener")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.warning.opacity(0.12)))
                .accessibilityElement(children: .contain)
            }

            if let telemetry = ble.telemetry {
                HStack(spacing: 10) {
                    statusPill(icon: telemetry.isLocked == false ? "lock.open.fill" : "lock.fill",
                               text: telemetry.lockText,
                               color: lockStatusColor(telemetry))
                    statusPill(icon: "car.side.rear.open",
                               text: telemetry.trunkAjar == 1 ? "Bagaj açık" : "Bagaj kapalı",
                               color: DSColor.accent)
                }

                if telemetry.hasDoorReadings {
                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { index in
                            doorTile(index: index, open: telemetry.isDoorOpen(index) ?? false)
                        }
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "power.circle.fill")
                        .font(ToggTheme.text(.body)).foregroundStyle(powerStateColor(telemetry))
                    Text("Güç durumu")
                        .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(DSColor.muted)
                    Spacer()
                    Text(telemetry.powerStateText)
                        .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(powerStateColor(telemetry))
                }
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
                .accessibilityElement(children: .combine)
            }

            HStack(spacing: 10) {
                Button { toggleConnection() } label: {
                    Label(connectTitle,
                          systemImage: ble.state.isDisconnected || ble.state.isFailed
                            ? "antenna.radiowaves.left.and.right" : "xmark.circle")
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.accent))
                }
                .buttonStyle(.plain)

                Button { Task { await authenticateBLE() } } label: {
                    HStack(spacing: 6) {
                        if authBusy {
                            ProgressView().tint(.white).scaleEffect(0.7)
                        } else {
                            Image(systemName: "key.fill")
                        }
                        Text(ble.state.isReady ? "Anahtar hazır" : "Sertifikayı sun")
                    }
                    .font(ToggTheme.text(.caption, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .disabled(!(ble.state.isCertificate || ble.state.isChallenge) || authBusy)
            }

            if let line = digitalKeyStatusLine {
                Label(line, systemImage: "checkmark.seal")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(line)
            }

            if !ble.state.isReady {
                Button { showRepairConfirm = true } label: {
                    Label("Dijital anahtarı yeniden eşleştir", systemImage: "arrow.triangle.2.circlepath")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())

                Button { showKeyDiscovery = true } label: {
                    Label("Cihaz ortamında aday seç", systemImage: "list.bullet.rectangle")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .disabled(authBusy)
                .confirmationDialog("Dijital anahtarı yeniden eşleştir?",
                                    isPresented: $showRepairConfirm,
                                    titleVisibility: .visible) {
                    Button("Eşleştir") { Task { await authenticateBLE(overwriteOwner: true) } }
                    Button("Vazgeç", role: .cancel) {}
                } message: {
                    Text("Araç sahipliği bu telefona taşınır ve araç anahtarı yeniden alınır. Araçta dijital anahtar eşleştirmesi açık olmalı.")
                }
            }

            if !ble.phonePublicKeyHex.isEmpty || !ble.carPublicKeyHex.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    if !ble.phonePublicKeyHex.isEmpty {
                        Text("Telefon anahtarı: \(ble.phonePublicKeyHex.prefix(16))…")
                    }
                    if !ble.carPublicKeyHex.isEmpty {
                        Text("Araç anahtarı: \(ble.carPublicKeyHex.prefix(16))…")
                    }
                }
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(DSColor.muted)
            }

            Button { showCommands = true } label: {
                HStack {
                    Text("Ayrıntılı komutlar ve kanallar")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(ToggTheme.text(.caption))
                }
                .foregroundStyle(DSColor.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .dsCard()
    }

    var proximityCard: some View {
        let calibration = proximityCalibration
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Yakınlıkla Kapı Kilidi", systemImage: "dot.radiowaves.left.and.right")
                    .font(ToggTheme.text(.lead, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    scenarioGuideSection = .proximity
                    showScenarioGuide = true
                } label: {
                    Image(systemName: "book")
                        .font(ToggTheme.text(.lead))
                        .foregroundStyle(DSColor.accent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Yakınlık senaryoları")
                .accessibilityIdentifier("proximity.scenarios")
                Button {
                    showProximityGuide = true
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(ToggTheme.text(.lead))
                        .foregroundStyle(DSColor.accent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Yakınlık kalibrasyon rehberi")
                .accessibilityIdentifier("proximity.calibration")
                Toggle("", isOn: Binding(
                    get: { proximity.enabled },
                    set: { enabled in
                        if enabled {
                            guard calibration?.isValid == true else {
                                proximity.status = "Önce yakın ve uzak RSSI ölçümü yapın."
                                return
                            }
                            showProximityConfirmation = true
                        } else {
                            setProximityEnabled(false)
                        }
                    }
                ))
                .labelsHidden()
                .tint(DSColor.accent)
                .disabled(!proximity.enabled && calibration?.isValid != true)
            }

            Text(proximity.status)
                .font(ToggTheme.text(.caption, weight: .medium))
                .foregroundStyle(proximity.enabled ? DSColor.accent : DSColor.muted)

            if proximity.enabled {
                Menu {
                    ForEach(ProximityPause.options, id: \.seconds) { option in
                        Button(option.label) { proximity.pause(for: option.seconds) }
                    }
                    if proximity.isPaused {
                        Button("Duraklatmayı kaldır") { proximity.resumePause() }
                    }
                } label: {
                    if let until = proximity.pausedUntil, proximity.isPaused {
                        Label("Duraklatıldı · \(ProximityPause.remainingText(until: until, now: Date()))", systemImage: "pause.circle.fill")
                    } else {
                        Label("Geçici duraklat", systemImage: "pause.circle")
                    }
                }
                .font(ToggTheme.text(.caption, weight: .medium))
                .accessibilityIdentifier("proximity.pause")
            }

            if proximity.enabled || calibration?.isValid == true {
                Toggle(isOn: Binding(get: { proximity.restrictToHome }, set: { proximity.restrictToHome = $0 })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Yalnızca ev bölgesinde çalış")
                            .font(ToggTheme.text(.caption, weight: .medium))
                        Text("Konum izni ve ev konumu gerektirir; dışarıdayken otomasyon karar vermez.")
                            .font(ToggTheme.text(.caption))
                            .foregroundStyle(DSColor.muted)
                    }
                }
                .tint(DSColor.accent)
                .accessibilityIdentifier("proximity.restrictHome")
            }

            let recentEvents = proximity.recentEvents(8)
            if !recentEvents.isEmpty {
                DisclosureGroup("Son yakınlık olayları") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(recentEvents) { event in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(event.at, format: .dateTime.hour().minute())
                                    .font(ToggTheme.text(.caption))
                                    .foregroundStyle(DSColor.muted)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(event.kind.title)
                                        .font(ToggTheme.text(.caption, weight: .medium))
                                    Text(event.detail)
                                        .font(ToggTheme.text(.caption))
                                        .foregroundStyle(DSColor.muted)
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                .font(ToggTheme.text(.caption, weight: .medium))
                .accessibilityIdentifier("proximity.events")
            }

            if !proximity.enabled, calibration?.isValid != true {
                Label("Kalibrasyon geçersiz: yakın ve uzak ölçüm farkı en az 14 dB olmalı. Yakın ve uzak ölçüm yapın.",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let savedAt = proximity.calibrationSavedAt,
               ProximityCalibrationAge.needsRefresh(savedAt) {
                Label(ProximityCalibrationAge.message(
                    days: ProximityCalibrationAge.daysSince(savedAt)),
                      systemImage: "clock.arrow.circlepath")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                Button { captureProximitySample(isNear: true) } label: {
                    Label("Yakında ölç", systemImage: "figure.walk")
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.accent))
                }
                .buttonStyle(.plain)
                .disabled(proximity.enabled || !ble.state.isReady || ble.rssi == nil)

                Button { captureProximitySample(isNear: false) } label: {
                    Label("Uzakta ölç", systemImage: "figure.walk.departure")
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .disabled(proximity.enabled || !ble.state.isReady || ble.rssi == nil)
            }

            Picker("Tepki profili", selection: $proximity.profile) {
                ForEach(ProximityProfile.allCases) { profile in
                    Text(profile.title).tag(profile)
                }
            }
            .pickerStyle(.menu)
            .disabled(proximity.enabled)
            .tint(DSColor.accent)
            Text(proximity.profile.explanation)
                .font(ToggTheme.text(.micro))
                .foregroundStyle(proximity.profile == .fast || proximity.profile == .aggressive
                                 ? DSColor.warning : DSColor.muted)

            Toggle("Kilit doğrulandıktan sonra otomasyonu kapat", isOn: Binding(
                get: { proximity.autoOffEnabled },
                set: { setProximityAutoOffEnabled($0) }
            ))
            .font(ToggTheme.text(.caption, weight: .medium))
            .tint(DSColor.accent)

            if proximity.autoOffEnabled {
                Picker("Kapatma süresi", selection: $proximity.autoOffMinutes) {
                    Text("5 dakika").tag(5)
                    Text("15 dakika").tag(15)
                    Text("30 dakika").tag(30)
                    Text("45 dakika").tag(45)
                    Text("1 saat").tag(60)
                    Text("Özel").tag(0)
                }
                .pickerStyle(.menu)
                .tint(DSColor.accent)

                if proximity.autoOffMinutes == 0 {
                    HStack {
                        Text("Özel süre (dakika)")
                            .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        TextField("30", text: $proximity.autoOffCustomText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 72)
                    }
                }

                if !proximity.autoOffStatus.isEmpty {
                    Text(proximity.autoOffStatus)
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                }
                Text("Sayaç ilk doğrulanmış otomatik kilitten sonra başlar. Süre dolunca araca komut gönderilmez; iOS uygulamayı arka planda askıya alırsa kapanma gecikebilir.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let near = proximity.nearSample, let far = proximity.farSample {
                Text("Yakın: \(near) dBm · Uzak: \(far) dBm")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(DSColor.muted)
                if let calibration, calibration.isValid,
                   let nearThreshold = calibration.nearThreshold(margin: proximity.profile.thresholdMargin),
                   let farThreshold = calibration.farThreshold(margin: proximity.profile.thresholdMargin) {
                    Text("Açma eşiği ≥ \(nearThreshold) dBm · Kilitleme eşiği ≤ \(farThreshold) dBm")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                } else {
                    Text("Ölçümler arasında en az 14 dB fark olmalı; aynı telefon konumuyla yeniden ölçün.")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.warning)
                }
            } else {
                Text("Önce araç yanında, sonra araçtan birkaç metre uzakta ölçüm alın.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }

            let backgroundLog = ProximityDetectionMonitor.transitionsLog(for: vehicle.vin)
            if !backgroundLog.isEmpty {
                Text("Son geçişler (arka plan; yalnızca algılama)")
                    .font(ToggTheme.text(.micro, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
                ForEach(backgroundLog.suffix(4).reversed()) { entry in
                    Text("\(entry.at.formatted(date: .omitted, time: .shortened)) · \(entry.approached ? "Yaklaşma" : "Uzaklaşma") · \(entry.rssi) dBm")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(DSColor.muted)
                }
            }

            Text("Kilit komutları yalnızca uygulama ekrandayken ve araç bağlantısı ile güncel araç durumu hazırken gönderilir. Arka planda yalnızca algılama yapılır: geçişler günlüğe yazılır, bildirim düşer, araca komut gönderilmez.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text("Tepki profilleri iOS RSSI örnekleme hızına göre uyarlanmıştır; Android filtresinin birebir kopyası değildir.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .dsCard()
    }

    var geofenceCard: some View {
        let readiness = model.geofence.readiness
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Geofence (Ev/iş)", systemImage: "location.circle")
                    .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Text(geofenceStatusBadge)
                    .font(ToggTheme.text(.micro, weight: .bold))
                    .foregroundStyle(model.geofence.enabled ? DSColor.positive : DSColor.muted)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill((model.geofence.enabled ? DSColor.positive : DSColor.muted).opacity(0.15)))
            }

            Toggle("Geofence aktif", isOn: Binding(
                get: { model.geofence.enabled },
                set: { newValue in
                    if !model.geofence.setEnabled(newValue), newValue {
                        vm.geofenceNotice = readiness.message
                    } else {
                        vm.geofenceNotice = nil
                    }
                }
            ))
            .tint(DSColor.accent)
            .disabled(!readiness.canEnable && !model.geofence.enabled)
            .accessibilityHint(readiness.canEnable ? "Bölgeye girince açma, çıkınca kilitleme" : readiness.message)

            HStack(spacing: 8) {
                Button(model.geofence.homeCoordinate == nil ? "Ev konumunu ayarla" : "Ev konumunu güncelle") {
                    model.geofence.setHomeToCurrentLocation()
                }
                .font(ToggTheme.text(.caption, weight: .semibold)).buttonStyle(.bordered)

                if model.geofence.homeCoordinate != nil {
                    Button("Konumu sil") { model.geofence.clearHomeLocation() }
                        .font(ToggTheme.text(.caption)).buttonStyle(.bordered).tint(DSColor.negative)
                }
            }

            HStack {
                Text("Bölge yarıçapı").font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                Slider(
                    value: Binding(
                        get: { model.geofence.radiusMeters },
                        set: { model.geofence.setRadius($0) }
                    ),
                    in: GeofencePolicy.minimumRadiusMeters...GeofencePolicy.maximumRadiusMeters,
                    step: 10
                )
                .tint(DSColor.accent)
                Text("\(Int(model.geofence.radiusMeters)) m")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
            }

            if let coord = model.geofence.homeCoordinate {
                Text("Ev: \(coord.latitude, specifier: "%.5f"), \(coord.longitude, specifier: "%.5f")")
                    .font(.system(size: 10, design: .monospaced)).foregroundStyle(DSColor.muted)
            }

            if let error = model.geofence.lastError {
                Text(error).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.negative)
            } else if let notice = vm.geofenceNotice ?? (!readiness.canEnable ? readiness.message : nil) {
                Text(notice).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(readiness.message).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            }

            Text("Konum yalnızca cihazda kullanılır. Arka planda komut gönderilmez; bölgeye girince/çıkınca uygulama uyanır ve komut READY + taze telemetri koşuluna tabidir.")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18).dsCard()
    }

    var geofenceStatusBadge: String {
        if model.geofence.enabled {
            return model.geofence.isMonitoring ? "İZLENİYOR" : "BEKLİYOR"
        }
        return "KAPALI"
    }

    func consumptionText(_ stats: DrivingStats) -> String {
        guard stats.daysWithData > 0 else { return "—" }
        let value = TurkishFormat.decimal(stats.consumptionKWhPer100km, digits: 1)
        return stats.consumptionIsMeasured ? "\(value) kWh/100 km" : "\(value) kWh/100 km (varsayılan)"
    }

    func monthTitle(_ month: String) -> String {
        let parts = month.split(separator: "-")
        guard parts.count == 2, let monthNumber = Int(parts[1]), (1...12).contains(monthNumber) else { return month }
        let names = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                     "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        return "\(names[monthNumber - 1]) \(parts[0])"
    }

    var priceText: String {
        EnergyPricing(pricePerKWh: chargePricePerKWh).priceText
    }

    var drivingStatsCard: some View {
        let stats = drivingStats.monthlyStats(pricePerKWh: chargePricePerKWh)
        let weekKm = drivingStats.last7DaysKm()
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Sürüş İstatistikleri", systemImage: "chart.bar.fill")
                    .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Text(monthTitle(stats.month)).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Int(stats.km.rounded())) km")
                        .font(ToggTheme.text(.title, weight: .bold)).foregroundStyle(DSColor.accent)
                    Text("Bu ay · \(stats.daysWithData) gün veri")
                        .font(.caption).foregroundStyle(DSColor.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(TurkishFormat.decimal(stats.estimatedCostTRY, digits: 0)) ₺")
                        .font(ToggTheme.text(.title, weight: .bold)).foregroundStyle(DSColor.warning)
                    Text("\(TurkishFormat.decimal(stats.estimatedKWh, digits: 1)) kWh \(stats.consumptionIsMeasured ? "" : "tahmini")")
                        .font(.caption).foregroundStyle(DSColor.muted)
                }
            }
            Divider().overlay(DSColor.muted.opacity(0.2))
            HStack {
                Text("Son 7 gün").font(.caption).foregroundStyle(DSColor.muted)
                Spacer()
                Text(stats.daysWithData > 0 ? "\(Int(weekKm.rounded())) km" : "—")
                    .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
            }
            HStack {
                Text("Tüketim").font(.caption).foregroundStyle(DSColor.muted)
                Spacer()
                Text(consumptionText(stats))
                    .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
            }
            Text(stats.daysWithData > 1
                 ? (stats.consumptionIsMeasured
                    ? "Tüketim batarya yüzdesi farkından ölçülür (88,5 kWh batarya). Maliyet \(priceText) varsayımıyla, kayıp yok."
                    : "Tüketim için yeterli batarya ölçümü yok; 17 kWh/100 km varsayılanı kullanılıyor. Maliyet \(priceText) varsayımıyla, kayıp yok.")
                 : "Yeterli veri yok. Birkaç günlük odometer ve batarya okumasından sonra km, tüketim ve maliyet hesaplanır.")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
        }
        .padding(18).dsCard()
    }

    var technicalOverview: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label("Canlı BLE Tanısı", systemImage: "waveform.path.ecg")
                    .font(ToggTheme.text(.caption, weight: .bold))
                    .foregroundStyle(DSColor.accent)
                Spacer()
                Text(ble.state.description)
                    .font(ToggTheme.text(.micro, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
            }
            HStack(spacing: 12) {
                technicalMetric("RSSI", ble.rssi.map { "\($0) dBm" } ?? "—")
                technicalMetric("Kanallar", "\(ble.channels.count)")
                technicalMetric("Kayıt", "\(ble.diagnosticEvents.count)")
                technicalMetric("Kilit", ble.lockConfirmationCount > 0 ? "Doğrulandı ✓" : "Bekliyor")
            }
            proximityLatencyReportRow
            if let telemetry = ble.telemetry {
                Text("İmzalı telemetri · \(telemetry.receivedAt.formatted(date: .omitted, time: .standard))")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }
            if !ble.diagnosticEvents.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Son olaylar").font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
                    ForEach(Array(ble.diagnosticEvents.suffix(5).reversed())) { event in
                        HStack(spacing: 6) {
                            Text(event.timestamp.formatted(date: .omitted, time: .standard))
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(DSColor.muted)
                            Text(event.message)
                                .font(ToggTheme.text(.micro, weight: .medium))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6).fill(DSColor.surfaceVariant))
                    }
                }
            }
            if let carProofVerified = ble.telemetry?.isLocked {
                HStack(spacing: 8) {
                    Image(systemName: carProofVerified ? "checkmark.seal.fill" : "seal")
                        .foregroundStyle(carProofVerified ? DSColor.positive : DSColor.warning)
                    Text(carProofVerified ? "Araç kanıtı doğrulandı" : "Araç kanıtı bekleniyor")
                        .font(ToggTheme.text(.micro, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(14)
        .dsCard()
    }

    func technicalMetric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
            Text(value).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Yaklaşma karar gecikmesi tek satır raporu (Android .57 latency paritesi).
    /// Eksik ölçü "—" gösterilir, asla 0 yazılmaz; pencere iddia değil profil
    /// matematiğidir (gerekli örnek × RSSI aralığı).
    var proximityLatencyReportText: String {
        guard let last = proximity.lastLatency else {
            return "Yaklaşma kararı · — · örnek — · pencere ≤ \(TurkishFormat.decimal(ProximityLatencyMeter.Reading.expectedInterval(for: proximity.profile), digits: 2)) sn"
        }
        let latency = last.cycleLatencyMs.map { "\(TurkishFormat.integer(Double($0))) ms" } ?? "—"
        return "Yaklaşma kararı · \(latency) · \(last.samples) örnek · pencere ≤ \(TurkishFormat.decimal(ProximityLatencyMeter.Reading.expectedInterval(for: proximity.profile), digits: 2)) sn · \(last.at.formatted(date: .omitted, time: .shortened))"
    }

    @ViewBuilder
    var proximityLatencyReportRow: some View {
        Text(proximityLatencyReportText)
            .font(.system(size: 9, design: .monospaced))
            .foregroundStyle(DSColor.muted)
    }

    @ViewBuilder
    var bleSecurityBanner: some View {
        if ble.state.isReady,
           let state = ble.telemetry,
           Date().timeIntervalSince(state.receivedAt) < 15,
           let warning = state.securityWarning {
            VStack(alignment: .leading, spacing: 5) {
                Label("Araç güvenlik uyarısı", systemImage: "exclamationmark.triangle.fill")
                    .font(ToggTheme.text(.body, weight: .bold))
                    .foregroundStyle(DSColor.negative)
                Text(warning)
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Uyarı güncel, imzalı BLE araç durumuna dayanıyor.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.negative.opacity(0.14)))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(DSColor.negative.opacity(0.35), lineWidth: 1))
        }
    }

    var bleStatusColor: Color {
        if ble.state.isReady && model.silentRecovery { return DSColor.warning }
        return ToggTheme.color(for: ble.state.visualTone)
    }

    var bleStateTitle: String {
        // Eşleştirme bekleme "Yeniden bağlanıyor…" maskesinin altında kalmasın:
        // kullanıcının araç ekranında yapması gereken işlem açıkça görünsün.
        if ble.pairingRequired || ble.state.isPairingWait {
            return "Araç eşleştirmesi bekleniyor · araç ekranından eşleştirmeyi başlat"
        }
        if model.silentRecovery { return "Yeniden bağlanıyor…" }
        // Tek kaynak: koordinatörün faz modeli (string/boolean karışımı yok).
        let phase = model.link.phase
        if phase == .ready { return "Bağlı · Komut hazır" }
        return phase.label
    }

    var connectTitle: String {
        if ble.state.isDisconnected { return "Araç servisine bağlan" }
        if ble.state.isFailed { return "Yeniden bağlan" }
        return "Bağlantıyı kes"
    }

    func statusPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(ToggTheme.text(.caption))
            Text(text).font(ToggTheme.text(.caption, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(color.opacity(0.15)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    func doorTile(index: Int, open: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: open ? "door.left.hand.open" : "door.left.hand.closed")
                .font(ToggTheme.text(.body)).foregroundStyle(open ? DSColor.negative : DSColor.positive)
            Text("Kapı \(index + 1)")
                .font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
            Text(open ? "Açık" : "Kapalı")
                .font(ToggTheme.text(.micro, weight: .bold)).foregroundStyle(open ? DSColor.negative : DSColor.positive)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Kapı \(index + 1)")
        .accessibilityValue(open ? "Açık" : "Kapalı")
    }

    func lockStatusColor(_ telemetry: BleTelemetry) -> Color {
        switch telemetry.isLocked {
        case true: return DSColor.positive
        case false: return DSColor.negative
        case nil: return DSColor.muted
        }
    }

    func powerStateColor(_ telemetry: BleTelemetry) -> Color {
        switch telemetry.powerState {
        case 4: return DSColor.positive
        case 3: return DSColor.warning
        case 2: return DSColor.accent
        default: return DSColor.muted
        }
    }

    /// "Hazır olunca bildir" isteği. Yalnız tek bildirim; istek 5 dakika
    /// içinde sonuçlanmazsa sessizce düşer (sonsuz bekleyen bildirim yok).
    func requestReadyNotice() {
        NotificationPoster.requestAuthorization(using: notificationPoster)
        vm.readyNoticeRequested = true
        vm.readyNoticeRequestedAt = Date()
        ble.recordDiagnostic("ready_notice · hazır olunca bildir istendi")
    }

    func finishReadyNotice(success: Bool) {
        guard vm.readyNoticeRequested, let requestedAt = vm.readyNoticeRequestedAt else { return }
        vm.readyNoticeRequested = false
        vm.readyNoticeRequestedAt = nil
        guard Date().timeIntervalSince(requestedAt) < 300 else {
            ble.recordDiagnostic("ready_notice_expired · 5 dk içinde sonuçlanmadı")
            return
        }
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "toqdas.ready-notice.\(UUID().uuidString)",
                title: success ? "Araç hazır" : "Araç bağlantısı kurulamadı",
                body: success
                    ? "Dijital anahtar hazır; kilit ve cam komutları kullanılabilir."
                    : "Bağlantı kurulamadı. Uygulama açıkken yeniden deneyin; arka planda komut gönderilmez."
            ),
            using: notificationPoster
        )
        ble.recordDiagnostic(success ? "ready_notice_sent · araç hazır" : "ready_notice_sent · bağlantı kurulamadı")
    }

    func toggleConnection() {
        if ble.state.isDisconnected || ble.state.isFailed {
            keepBLEConnected = true
            model.link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
            // Kullanıcı açıkça bağlanmak istedi: onarım kilidi açılabilir.
            model.link.start(clearRepair: true)
        } else {
            keepBLEConnected = false
            model.link.stop()
        }
    }

    /// Dijital anahtarın kaynağını tazele (önbellek / yenilendi / ilk kez).
        func loadCertificateProvenance() {
        vm.certificateProvenance = CertificateProvenanceStore().load(vin: vehicle.vin)
    }

    /// "Anahtar tekrar alındı mı?" sorusunun görünür yanıtı.
    var digitalKeyStatusLine: String? {
        guard let provenance = vm.certificateProvenance else { return nil }
        let hex = PhoneKeyStore.publicKeyHex(for: vehicle.vin) ?? ""
        let days = CertificateCache.cachedLifecycle(vin: vehicle.vin, phonePublicKeyHex: hex)?.daysRemaining
        return CertificateProvenance.summary(provenance, daysRemaining: days)
    }

    func loadProximitySettings() {
        // 2026-11-18: agresif profil saniyede bir zıplayan yaklaşma/uzaklaşma
        // üretti; kayıtlı agresif bir kez Dengeli'ye çekilir.
        proximitySettings.migrateAggressiveProfileOnce(vin: vehicle.vin)
        if let profile = proximitySettings.profile(vin: vehicle.vin) {
            proximity.profile = profile
        }
        proximity.autoOffEnabled = proximitySettings.autoOffEnabled(vin: vehicle.vin)
        if let minutes = proximitySettings.autoOffMinutes(vin: vehicle.vin) {
            proximity.autoOffMinutes = minutes
        }
        if let custom = proximitySettings.autoOffCustomMinutes(vin: vehicle.vin) {
            proximity.autoOffCustomText = String(custom)
        }
        proximity.autoOffDeadline = proximitySettings.autoOffDeadline(vin: vehicle.vin)
        if !proximity.autoOffEnabled {
            proximity.autoOffDeadline = nil
            proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
        }
        proximity.nearSample = proximitySettings.nearSample(vin: vehicle.vin)
        proximity.farSample = proximitySettings.farSample(vin: vehicle.vin)
        proximity.homeNearSample = proximitySettings.homeNearSample(vin: vehicle.vin)
        proximity.homeFarSample = proximitySettings.homeFarSample(vin: vehicle.vin)
        proximity.calibrationSavedAt = proximitySettings.calibrationSavedAt(vin: vehicle.vin)
        let requested = preferences.proximityEnabled(for: vehicle.vin)
        if requested, proximity.autoOffEnabled,
           let deadline = proximity.autoOffDeadline,
           ProximityAutoOffPolicy.isExpired(deadline, now: Date()) {
            preferences.setProximityEnabled(false, for: vehicle.vin)
            proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
            proximity.autoOffDeadline = nil
            proximity.enabled = false
            proximity.autoOffStatus = "Süre doldu; otomasyon kapatıldı, komut gönderilmedi."
            proximity.status = proximity.autoOffStatus
            return
        }
        guard requested, let calibration = proximityCalibration, calibration.isValid else {
            proximity.enabled = false
            ble.setProximityRSSIPollInterval(nil)
            preferences.setProximityEnabled(false, for: vehicle.vin)
            proximity.status = "Ölçüm bekleniyor"
            return
        }
        proximity.enabled = true
        proximity.gate = ProximityGate(calibration: calibration, profile: proximity.profile)
        proximity.resetCycleGuard()
        proximity.latencyMeter = ProximityLatencyMeter()
        proximity.lastLatency = nil
        ble.setProximityRSSIPollInterval(proximity.profile.pollInterval)
        proximity.status = "Etkin; araç bağlantısı aranıyor"
        if proximity.autoOffEnabled, let deadline = proximity.autoOffDeadline {
            scheduleProximityAutoOff(deadline: deadline)
        } else if proximity.autoOffEnabled {
            proximity.autoOffStatus = "Sayaç ilk doğrulanmış otomatik kilitlemeden sonra başlar."
        }
        keepBLEConnected = true
        model.link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
        if ble.state.isDisconnected || ble.state.isFailed {
            model.link.start()
        }
    }


    func updateChargeStartPercentIfNeeded(_ value: Double) {
        if value < vm.chargeStartPercent {
            vm.chargeStartPercent = value
        }
    }

    func scheduleScrollChargingCalculator(proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo("chargingCalculator", anchor: .top) }
        }
    }

        func resetProximityCalibration() {
        proximity.nearSample = nil
        proximity.farSample = nil
        proximity.calibrationSavedAt = nil
        proximity.gate = nil
        cancelAutoUnlockReverify(clearGrace: true)
        proximitySettings.clearCalibration(vin: vehicle.vin)
        proximity.status = "Ölçümler sıfırlandı. Yeniden yakın ve uzak ölçüm alın."
        if proximity.enabled { setProximityEnabled(false) }
    }

    func captureProximitySample(isNear: Bool) {
        guard ble.state.isReady, let current = ble.rssi else {
            proximity.status = "Ölçüm için dijital anahtar hazır ve bağlı olmalı."
            return
        }
        let recent = Array(proximity.rssiSamples.suffix(3))
        let values = recent.isEmpty ? [current] : recent
        let sample = Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
        // Evdeyken yapılan ölçüm ev kalibrasyonuna yazılır; genel kalibrasyonu etkilemez.
        let atHome = model.geofence.isInsideHome == true
        let place = atHome ? " (ev)" : ""
        if isNear {
            if atHome {
                proximity.homeNearSample = sample
                proximitySettings.setHomeNearSample(sample, vin: vehicle.vin)
            } else {
                proximity.nearSample = sample
                proximitySettings.setNearSample(sample, vin: vehicle.vin)
            }
            proximity.status = "Yakın ölçüm kaydedildi\(place): \(sample) dBm"
        } else {
            if atHome {
                proximity.homeFarSample = sample
                proximitySettings.setHomeFarSample(sample, vin: vehicle.vin)
            } else {
                proximity.farSample = sample
                proximitySettings.setFarSample(sample, vin: vehicle.vin)
            }
            proximity.status = "Uzak ölçüm kaydedildi\(place): \(sample) dBm"
        }
        // Ölçüm anı kaydedilir: eskime uyarısı (30 gün) bundan hesaplanır.
        let savedAt = Date()
        proximity.calibrationSavedAt = savedAt
        proximitySettings.setCalibrationSavedAt(savedAt, vin: vehicle.vin)

        if let calibration = proximityCalibration, calibration.isValid {
            proximity.gate = ProximityGate(calibration: calibration, profile: proximity.profile)
            proximity.resetCycleGuard()
            proximity.latencyMeter = ProximityLatencyMeter()
            proximity.lastLatency = nil
            proximity.suggester.reset()
            if proximity.enabled {
                proximity.status = "Eşikler güncellendi; yakınlık izleniyor."
            }
        } else if proximity.nearSample != nil, proximity.farSample != nil {
            setProximityEnabled(false)
            proximity.status = "Ölçüm farkı yetersiz. Yakın/uzak arasında en az 14 dB olmalı."
            proximity.suggester.reset()
        }
    }

    @MainActor
    /// Dönen değer: geçiş uygulandı mı (saat isteği için; kalibrasyon
    /// geçersizse açma yapılmaz ve false döner).
    @discardableResult
    func setProximityEnabled(_ enabled: Bool) -> Bool {
        if !enabled {
            proximity.enabled = false
            proximity.gate = nil
            cancelAutoUnlockReverify(clearGrace: true)
            proximity.commandCooldownTask?.cancel()
            proximity.commandCooldownTask = nil
            proximity.commandCooldownUntil = nil
            ble.setProximityRSSIPollInterval(nil)
            proximity.autoOffTask?.cancel()
            proximity.autoOffTask = nil
            proximity.pendingAutoLockTask?.cancel()
            proximity.pendingAutoLockTask = nil
            proximity.awaitingLockConfirmation = false
            proximity.autoOffDeadline = nil
            proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
            preferences.setProximityEnabled(false, for: vehicle.vin)
            proximity.status = "Kapalı"
            return true
        }
        guard let calibration = proximityCalibration, calibration.isValid else {
            proximity.enabled = false
            proximity.status = "Önce geçerli yakın/uzak ölçümü yapın."
            return false
        }
        proximity.enabled = true
        preferences.setProximityEnabled(true, for: vehicle.vin)
        cancelAutoUnlockReverify(clearGrace: true)
        proximity.gate = ProximityGate(calibration: calibration, profile: proximity.profile)
        proximity.resetCycleGuard()
        proximity.latencyMeter = ProximityLatencyMeter()
        proximity.lastLatency = nil
        proximity.rssiSamples.removeAll()
        ble.setProximityRSSIPollInterval(proximity.profile.pollInterval)
        proximity.autoOffDeadline = nil
        proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
        proximity.autoOffTask?.cancel()
        proximity.autoOffTask = nil
        proximity.awaitingLockConfirmation = false
        proximity.pendingAutoLockTask?.cancel()
        proximity.pendingAutoLockTask = nil
        if proximity.autoOffEnabled {
            proximity.autoOffStatus = "Sayaç ilk doğrulanmış otomatik kilitlemeden sonra başlar."
        }
        proximity.status = "Etkin; iki kararlı RSSI ölçümü bekleniyor."
        keepBLEConnected = true
        model.link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
        if ble.state.isDisconnected || ble.state.isFailed {
            model.link.start()
        } else if ble.state.isCertificate, !authBusy {
            Task { await authenticateBLE() }
        }
        return true
    }

        func setProximityAutoOffEnabled(_ enabled: Bool) {
        proximity.autoOffEnabled = enabled
        proximitySettings.setAutoOffEnabled(enabled, vin: vehicle.vin)
        proximity.autoOffTask?.cancel()
        proximity.autoOffTask = nil
        guard enabled else {
            proximity.pendingAutoLockTask?.cancel()
            proximity.pendingAutoLockTask = nil
            proximity.awaitingLockConfirmation = false
            proximity.autoOffDeadline = nil
            proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
            proximity.autoOffStatus = ""
            return
        }
        if let deadline = proximity.autoOffDeadline, deadline > Date() {
            scheduleProximityAutoOff(deadline: deadline)
        } else {
            proximity.autoOffDeadline = nil
            proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
            proximity.autoOffStatus = "Sayaç ilk doğrulanmış otomatik kilitlemeden sonra başlar."
        }
    }

    var effectiveProximityAutoOffMinutes: Int {
        if proximity.autoOffMinutes == 0 {
            guard let value = Int(proximity.autoOffCustomText), ProximityAutoOffPolicy.allowedMinutes.contains(value) else { return 30 }
            return value
        }
        return ProximityAutoOffPolicy.allowedMinutes.contains(proximity.autoOffMinutes) ? proximity.autoOffMinutes : 30
    }

        func startProximityAutoOffTimer() {
        guard proximity.enabled, proximity.autoOffEnabled else { return }
        if expireProximityAutoOffIfNeeded() { return }
        // Android behavior: start once after the first verified auto-lock; later
        // lock/unlock cycles do not extend the user's selected time window.
        guard proximity.autoOffDeadline == nil else { return }
        let minutes = effectiveProximityAutoOffMinutes
        guard let deadline = ProximityAutoOffPolicy.deadline(startedAt: Date(), durationMinutes: minutes) else { return }
        proximity.autoOffDeadline = deadline
        proximitySettings.setAutoOffDeadline(deadline, vin: vehicle.vin)
        proximity.autoOffStatus = "Doğrulanmış otomatik kilitten sonra \(minutes) dakika sayılıyor."
        ble.recordDiagnostic("Otomatik kilit doğrulandı; \(minutes) dakika sonra yakınlık kapanacak")
        scheduleProximityAutoOff(deadline: deadline)
    }

        func scheduleProximityAutoOff(deadline: Date) {
        proximity.autoOffTask?.cancel()
        let delay = max(0, deadline.timeIntervalSinceNow)
        proximity.autoOffTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            _ = expireProximityAutoOffIfNeeded()
        }
    }
}
