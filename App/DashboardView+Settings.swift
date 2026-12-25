// Ayarlar: uygulama ve araç ayarları tek başlık altında (2026-12-12).
// Dişli düğmesi bu ekranı açar. Kartlar mevcut bileşenlerdir (davranış aynı);
// yalnız yerleri toplandı. Ekran NavigationStack içinde itilir (sheet değil),
// böylece kartların kendi onay/sayfa sunumları çalışmaya devam eder.

import SwiftUI

enum SettingsPage: String, CaseIterable, Identifiable {
    case vehicle, automation, effects, charging, notifications, appearance, help

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vehicle: return "Araç"
        case .automation: return "Dijital anahtar ve otomasyon"
        case .effects: return "Kilit ve bagaj efektleri"
        case .charging: return "Şarj ücreti"
        case .notifications: return "Bildirimler"
        case .appearance: return "Görünüm"
        case .help: return "Yardım ve kayıtlar"
        }
    }

    var subtitle: String {
        switch self {
        case .vehicle: return "Renk, batarya kapasitesi, şarj hedefi, klima"
        case .automation: return "Bluetooth, yakınlık, geofence"
        case .effects: return "Korna sesi, videolar, önizleme"
        case .charging: return "AC/DC fiyat, Astor tarifesi"
        case .notifications: return "Açık kaldı, kalkış, park"
        case .appearance: return "Tema ve yoğunluk"
        case .help: return "Rehber, araç detayı, servis, tanı"
        }
    }

    var icon: String {
        switch self {
        case .vehicle: return "car.fill"
        case .automation: return "key.horizontal.fill"
        case .effects: return "sparkles"
        case .charging: return "bolt.fill"
        case .notifications: return "bell.badge.fill"
        case .appearance: return "paintpalette.fill"
        case .help: return "questionmark.circle.fill"
        }
    }
}

extension DashboardView {
    // MARK: - Kök

    var settingsRoot: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            List {
                if model.vehicles.count > 1 {
                    Section("Araç seçimi") {
                        ForEach(model.vehicles) { item in
                            Button {
                                model.select(item)
                            } label: {
                                HStack {
                                    Text(item.isShared ? "\(item.title) · Paylaşılan" : item.title)
                                        .foregroundStyle(.white)
                                    Spacer()
                                    if item.vin == vehicle.vin {
                                        Image(systemName: "checkmark").foregroundStyle(DSColor.accent)
                                    }
                                }
                                .frame(minHeight: 44)
                            }
                        }
                    }
                    .listRowBackground(DSColor.surface)
                }

                Section {
                    ForEach(SettingsPage.allCases) { page in
                        NavigationLink {
                            LazySettingsPage { settingsPage(page) }
                        } label: {
                            settingsRow(page)
                        }
                        .accessibilityIdentifier("settings.\(page.rawValue)")
                    }
                }
                .listRowBackground(DSColor.surface)

                Section {
                    Button(role: .destructive) {
                        model.logout()
                    } label: {
                        Label("Çıkış yap", systemImage: "rectangle.portrait.and.arrow.right")
                            .frame(minHeight: 44)
                    }
                }
                .listRowBackground(DSColor.surface)
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func settingsRow(_ page: SettingsPage) -> some View {
        HStack(spacing: 12) {
            Image(systemName: page.icon)
                .font(ToggTheme.text(.lead, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(DSColor.accent))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(page.title)
                    .font(ToggTheme.text(.body, weight: .semibold))
                    .foregroundStyle(.white)
                Text(page.subtitle)
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Sayfalar

    @ViewBuilder
    func settingsPage(_ page: SettingsPage) -> some View {
        if page == .notifications {
            NotificationSettingsView()
                .navigationTitle(page.title)
                .navigationBarTitleDisplayMode(.inline)
        } else {
            ScrollView {
                VStack(spacing: DSSpace.md) {
                    switch page {
                    case .vehicle:
                        vehicleSettingsCard
                        chargingTargetCard
                    case .automation:
                        bleCard
                        proximityCard
                        geofenceCard
                        settingsLinksCard([
                            ("Bluetooth komutları", "key.horizontal", { showCommands = true }),
                            ("Bluetooth taraması", "dot.radiowaves.left.and.right", { showDiscovery = true })
                        ])
                    case .effects:
                        lockEffectCard
                    case .charging:
                        chargingCalculator
                    case .appearance:
                        appearanceSettingsCard
                    case .help:
                        helpLinksCard
                    case .notifications:
                        EmptyView()
                    }
                }
                .padding(.horizontal, DSSpace.md)
                .padding(.vertical, DSSpace.sm)
            }
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle(page.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Araç

    var vehicleSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Araç ayarları", systemImage: "car.fill")
                .font(ToggTheme.text(.lead, weight: .bold))
                .foregroundStyle(.white)

            HStack {
                Text("Araç rengi")
                    .font(ToggTheme.text(.body))
                    .foregroundStyle(.white)
                Spacer()
                Picker("Araç rengi", selection: Binding(
                    get: { vehicleColorOverride ?? "auto" },
                    set: { setVehicleColorOverride($0 == "auto" ? nil : $0) }
                )) {
                    Text("Otomatik (Togg verisi)").tag("auto")
                    ForEach(VehicleAppearance.colorChoices, id: \.file) { choice in
                        Text(choice.title).tag(choice.file)
                    }
                }
                .pickerStyle(.menu)
                .tint(DSColor.accent)
            }
            .frame(minHeight: 44)
            Text("Araç görünümü kartındaki görsel bu renge göre seçilir. Otomatik, Togg'un bildirdiği boyayı kullanır.")
                .font(.caption2).foregroundStyle(DSColor.muted)

            Divider().overlay(DSColor.outline.opacity(0.4))

            Stepper(value: $chargeCapacityKWh, in: 40...120, step: 0.5) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Batarya kapasitesi").font(ToggTheme.text(.body)).foregroundStyle(.white)
                    Text("\(TurkishFormat.decimal(chargeCapacityKWh, digits: 1)) kWh · şarj tahminlerinde kullanılır")
                        .font(.caption2).foregroundStyle(DSColor.muted)
                }
            }
            .frame(minHeight: 44)

            Stepper(value: $climate.targetTemperature, in: 16...30, step: 0.5) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Klima hedefi").font(ToggTheme.text(.body)).foregroundStyle(.white)
                    Text("\(climate.temperatureText) · klima açılırken uygulanır")
                        .font(.caption2).foregroundStyle(DSColor.muted)
                }
            }
            .frame(minHeight: 44)
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    // MARK: - Görünüm

    var appearanceSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Görünüm", systemImage: "paintpalette.fill")
                .font(ToggTheme.text(.lead, weight: .bold))
                .foregroundStyle(.white)
            HStack {
                Text("Renk teması").foregroundStyle(.white)
                Spacer()
                Picker("Renk teması", selection: $themeName) {
                    ForEach(ToggThemeStyle.selectable) { style in
                        Text(style.title).tag(style.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .tint(DSColor.accent)
            }
            .frame(minHeight: 44)
            HStack {
                Text("Yoğunluk").foregroundStyle(.white)
                Spacer()
                Picker("Yoğunluk", selection: $layoutName) {
                    Text("Rahat").tag(DashboardLayoutStyle.classic.rawValue)
                    Text("Sıkı").tag(DashboardLayoutStyle.minimal.rawValue)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 180)
            }
            .frame(minHeight: 44)
            Button {
                showDesignPreview = true
            } label: {
                Label("Tasarım önizleme", systemImage: "square.grid.2x2")
                    .frame(minHeight: 44)
            }
            .tint(DSColor.accent)
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    // MARK: - Yardım

    var helpLinksCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsActionRow("Senaryolar rehberi", icon: "book") {
                scenarioGuideSection = nil
                showScenarioGuide = true
            }
            Divider().overlay(DSColor.outline.opacity(0.4))
            settingsNavRow("Araç detayı", icon: "info.circle") { VehicleDetail(vehicle: vehicle, api: model.api) }
            Divider().overlay(DSColor.outline.opacity(0.4))
            settingsNavRow("Servis kartı", icon: "wrench.and.screwdriver") { ServiceView(vehicle: vehicle, api: model.api) }
            Divider().overlay(DSColor.outline.opacity(0.4))
            settingsNavRow("Seyahatname", icon: "chart.xyaxis.line") { DriveExperienceView(vehicle: vehicle, api: model.api) }
            Divider().overlay(DSColor.outline.opacity(0.4))
            settingsNavRow("Hesap merkezi ve destek", icon: "person.crop.circle") {
                ZStack {
                    DSColor.background.ignoresSafeArea()
                    ScrollView { AccountCenterView(api: model.api).padding() }
                }
            }
            Divider().overlay(DSColor.outline.opacity(0.4))
            settingsNavRow("Tanı kayıtları", icon: "stethoscope") { DiagnosticsView() }
        }
        .padding(.horizontal, DSSpace.md)
        .padding(.vertical, DSSpace.xs)
        .dsCard()
    }

    func settingsLinksCard(_ items: [(String, String, () -> Void)]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                if index > 0 { Divider().overlay(DSColor.outline.opacity(0.4)) }
                settingsActionRow(item.0, icon: item.1, action: item.2)
            }
        }
        .padding(.horizontal, DSSpace.md)
        .padding(.vertical, DSSpace.xs)
        .dsCard()
    }

    private func settingsActionRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            settingsRowLabel(title, icon: icon)
        }
        .buttonStyle(.plain)
    }

    private func settingsNavRow<Destination: View>(_ title: String, icon: String,
                                                   @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            settingsRowLabel(title, icon: icon)
        }
        .buttonStyle(.plain)
    }

    private func settingsRowLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(DSColor.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(title)
                .font(ToggTheme.text(.body))
                .foregroundStyle(.white)
            Spacer()
            Image(systemName: "chevron.right")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(DSColor.muted)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }

    // MARK: - Araç sekmesindeki kısa durum satırı

    /// Yakınlık ve geofence kartları Ayarlar'a taşındı; sekmede yalnız durum
    /// kalır. Dokununca Ayarlar → Dijital anahtar ve otomasyon açılır.
    var automationStatusRow: some View {
        NavigationLink {
            LazySettingsPage { settingsPage(.automation) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(ToggTheme.text(.lead))
                    .foregroundStyle(DSColor.accent)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Yakınlık ve geofence")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Yakınlık: \(proximity.enabled ? "açık" : "kapalı") · Geofence: \(model.geofence.enabled ? "açık" : "kapalı")")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer()
                Text("Ayarla")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.accent)
                Image(systemName: "chevron.right")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
                    .accessibilityHidden(true)
            }
            .padding(DSSpace.md)
            .dsCard()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("vehicle.automationStatus")
    }
}

/// Sayfa yalnız itildiğinde kurulur. Değer tabanlı gezinme (NavigationLink(value:))
/// iç içe kullanıldığında ilk dokunuşta açılmıyordu; bu sarmalayıcı hedefi doğrudan
/// verir ve sayfa gövdesi gerçekten gösterilene kadar hesaplanmaz.
struct LazySettingsPage<Content: View>: View {
    let build: () -> Content
    var body: some View { build() }
}
