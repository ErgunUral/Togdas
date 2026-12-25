import SwiftUI

extension DashboardView {

    // MARK: - Hızlı kontroller

    var lockTileSubtitle: String {
        switch effectiveLocked {
        case true: return ble.telemetry != nil ? "Kilitli" : (vm.stateSnapshot?.lockText() ?? "Kilitli")
        case false: return ble.telemetry != nil ? "Kilit açık" : (vm.stateSnapshot?.lockText() ?? "Kilit açık")
        default: return "Bilinmiyor"
        }
    }

    var climateTileSubtitle: String {
        guard climate.isKnown else { return "Bilinmiyor" }
        return climate.displayOn
            ? "Açık · \(Int(climate.targetTemperature.rounded()))°C"
            : "Kapalı"
    }

    var trunkTileSubtitle: String {
        guard let ajar = effectiveTrunkAjar else { return "Bilinmiyor" }
        if ble.telemetry == nil, let text = vm.stateSnapshot?.trunkText() { return text }
        return ajar ? "Açık" : "Kapalı"
    }

    /// "Hazır" yalnız imzalı telemetriden (`powerState == 4`).
    var driveTileSubtitle: String {
        guard let power = effectivePowerState else { return "Bilinmiyor" }
        if ble.telemetry == nil, let text = vm.stateSnapshot?.driveText() { return text }
        return power == 4 ? "Hazır" : "Hazır değil"
    }

    /// Kilit/bagaj/sürüş/iklim değerlerinden **hiçbiri** yoksa dört ölü
    /// karo yerine tek eylem kartı gösterilir: "Bilinmiyor" tekrarı yerine
    /// "bağlan ve oku" çıkışı.
    var hasAnyVehicleState: Bool {
        ble.state.isReady
            || effectiveLocked != nil || effectiveTrunkAjar != nil
            || effectivePowerState != nil || climate.isKnown
    }

    var quickActions: some View {
        VStack(alignment: .leading, spacing: DSSpace.xs) {
            SectionHeader(title: "Hızlı kontroller", subtitle: "Kapı, iklim, bagaj, sürüş")
            if !hasAnyVehicleState {
                EmptyState(
                    icon: "antenna.radiowaves.left.and.right",
                    title: "Araç durumu henüz okunmadı",
                    message: "Kilit, bagaj ve sürüş durumu yalnız araçla kurulan BLE oturumunda okunur. Araç yakınken bağlanın; okunan son imzalı değer yaşıyla birlikte saklanır.",
                    actionTitle: ble.state.isReady ? "Durumu oku" : "Araçla bağlan",
                    action: {
                        if ble.state.isReady {
                            Task { await authenticateBLE() }
                        } else {
                            toggleConnection()
                        }
                    },
                    prominentAction: true
                )
            } else {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: DSSpace.sm),
                                GridItem(.flexible(), spacing: DSSpace.sm)],
                      spacing: DSSpace.sm) {
                ActionTile(
                    title: "Kapılar",
                    subtitle: lockTileSubtitle,
                    icon: effectiveLocked == false ? "lock.open.fill" : "lock.fill",
                    active: effectiveLocked == false,
                    tint: DSColor.warning,
                    statusColor: ble.state.isReady
                        ? ble.telemetry?.isLocked.map { $0 ? DSColor.positive : DSColor.warning }
                        : nil
                ) {
                    if ble.state.isReady, let locked = ble.telemetry?.isLocked {
                        alert = .confirm(locked ? .unlock : .lock)
                    } else {
                        showCommands = true
                    }
                }

                ActionTile(
                    title: "İklimlendirme",
                    subtitle: climateTileSubtitle,
                    icon: "snowflake",
                    active: climate.isKnown && climate.displayOn,
                    tint: DSColor.info,
                    statusColor: ble.state.isReady && climate.isKnown
                        ? (climate.displayOn ? DSColor.info : DSColor.muted)
                        : nil
                ) {
                    if ble.state.isReady {
                        Task { await climate.toggle() }
                    } else {
                        showAllControls = true
                    }
                }

                ActionTile(
                    title: "Arka Bagaj",
                    subtitle: trunkTileSubtitle,
                    icon: "car.side.rear.open",
                    active: effectiveTrunkAjar == true,
                    tint: DSColor.accent,
                    statusColor: ble.state.isReady
                        ? ble.telemetry.map { $0.trunkAjar == 1 ? DSColor.warning : DSColor.positive }
                        : nil
                ) {
                    if ble.state.isReady, let trunk = ble.telemetry?.trunkAjar {
                        alert = .confirm(trunk == 1 ? .trunkClose : .trunkOpen)
                    } else {
                        showCommands = true
                    }
                }

                ActionTile(
                    title: "Sürüş",
                    subtitle: driveTileSubtitle,
                    icon: "steeringwheel",
                    active: effectivePowerState == 4,
                    tint: DSColor.accent,
                    statusColor: ble.state.isReady
                        ? ble.telemetry.map { $0.powerState == 4 ? DSColor.positive : DSColor.warning }
                        : nil
                ) {
                    showQuickStart = true
                }
            }
            // Renk, araç bağlantısı ve mevcut telemetri durumunu yansıtır.
            // Komut güvenliği ayrı kalır: taze telemetri yoksa düğmeler yine pasiftir.
            .disabled(!commandsReady)
            .opacity(ble.state.isReady ? 1 : 0.55)
            .id("quickActions")
            if !commandsReady {
                VStack(alignment: .leading, spacing: 6) {
                    Text(connectionPhaseText ?? connectionBlockerText ?? "Komutlar için bağlantı ve güncel imzalı araç durumu gerekir.")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Komutlar hazır değil: \(connectionPhaseText ?? connectionBlockerText ?? "bağlantı ve güncel araç durumu bekleniyor")")
                    Button {
                        requestReadyNotice()
                    } label: {
                        Label(vm.readyNoticeRequested
                              ? "Hazır olunca haber vereceğim"
                              : "Hazır olunca bildir",
                              systemImage: vm.readyNoticeRequested ? "bell.badge" : "bell")
                            .font(ToggTheme.text(.micro, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(DSColor.accent)
                    .disabled(vm.readyNoticeRequested)
                    .accessibilityHint("Bağlantı ve güncel araç durumu hazır olduğunda yerel bildirim gönderilir; uygulama kapalıysa bildirim gelmez.")
                }
            } else if let rssi = ble.rssi, rssi >= -70 {
                Text("Araç, telefon yakındayken kendi kendine kilit açar. Kilitli tutmak için telefonu uzaklaştırın.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            }
        }
    }

    /// "Uzaklaşınca kilitle" bileti: araç yanında kilit uygulanmadığında
    /// kullanıcı bileti kurar; sinyal zayıfladığı an tek komut gider.
    @ViewBuilder
    var deferredLockRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            if proximity.deferredLockTicket == nil {
                HStack(spacing: 10) {
                    Button {
                        armDeferredLockTicket()
                    } label: {
                        Label("Uzaklaşınca kilitle", systemImage: "figure.walk.departure")
                            .font(ToggTheme.text(.caption, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.surfaceVariant))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("deferredLock.arm")
                }
                Text("Araç, dijital anahtar yanındayken kilit komutunu uygulamıyor. Bilet, sinyal zayıfladığında tek kilitleme komutu gönderir (en çok 10 dk). Arka planda sinyal örneği ~1 dk gecikebilir.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: 10) {
                    Label("Uzaklaşma bekleniyor", systemImage: "figure.walk.departure")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                    Spacer()
                    Button {
                        cancelDeferredLockTicket(reason: "Bilet iptal edildi; kilitleme gönderilmedi.")
                    } label: {
                        Text("İptal")
                            .font(ToggTheme.text(.caption, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 32)
                            .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("deferredLock.cancel")
                }
            }
            if let status = proximity.deferredLockStatus {
                Text(status)
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
