// Başlık (e-posta, araç, telemetri durumu, menüler)
// DashboardView'dan ayrıldı (2026-11-12) — yalnız taşıma; davranış değişikliği yok.

import SwiftUI

// MARK: - Başlık

struct DashboardHeader: View {
    let email: String
    let vehicle: Vehicle
    let badge: String
    let connected: Bool
    let updatedAt: Date?
    let location: String?
    let busy: Bool
    let vehicles: [Vehicle]
    let selectedVin: String?
    let onSelectVehicle: (Vehicle) -> Void
    let onRefresh: () -> Void
    let onOpenVoice: () -> Void
    let onOpenCommands: () -> Void
    let onOpenService: () -> Void
    let onOpenExperience: () -> Void
    let onOpenAccount: () -> Void
    let onOpenDetail: () -> Void
    let onOpenDiscovery: () -> Void
    let onOpenScenarioGuide: () -> Void
    let onOpenDesignPreview: () -> Void
    let onLogout: () -> Void
    @Binding var themeName: String
    @Binding var layoutName: String

    private var telemetryIsFresh: Bool {
        guard let updatedAt else { return false }
        return Date().timeIntervalSince(updatedAt) < 300
    }

    private var telemetryColor: Color {
        telemetryIsFresh ? DSColor.positive : DSColor.warning
    }

    private var telemetryLabel: String {
        telemetryIsFresh ? "Canlı Telemetri" : "Son Telemetri"
    }

    private var updatedText: String {
        guard let updatedAt else { return "• henüz okunmadı" }
        if Calendar.current.isDateInToday(updatedAt) {
            return "• \(updatedAt.formatted(date: .omitted, time: .shortened))"
        }
        return "• \(updatedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute()))"
    }

    var body: some View {
        VStack(spacing: DSSpace.sm) {
            HStack(alignment: .center, spacing: DSSpace.sm) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: DSSpace.xs) {
                        Text("TOQDAS")
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(DSColor.accent)
                            .tracking(1.8)
                        Text(badge)
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(DSColor.muted)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(DSColor.surfaceVariant))
                    }

                    Text(vehicle.title)
                        .font(ToggTheme.text(.title, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 4) {
                        Text(vehicle.plate.isEmpty ? vehicle.vin : vehicle.plate)
                            .font(ToggTheme.text(.micro, weight: .semibold))
                            .foregroundStyle(DSColor.muted)
                            .lineLimit(1)
                        if vehicle.isShared {
                            Text("• Paylaşılan")
                                .font(ToggTheme.text(.micro, weight: .semibold))
                                .foregroundStyle(DSColor.accent)
                        }
                    }
                }

                Spacer(minLength: DSSpace.xs)

                Button(action: onOpenVoice) {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Sesli komut")
                .accessibilityHint("Sesli asistan ekranını açar")

                Menu {
                    if vehicles.count > 1 {
                        Menu("Araç seç", systemImage: "car.2.fill") {
                            ForEach(vehicles) { item in
                                Button {
                                    onSelectVehicle(item)
                                } label: {
                                    if item.vin == selectedVin {
                                        Label(item.isShared ? "\(item.title) · Paylaşılan" : item.title,
                                              systemImage: item.isShared ? "person.2.fill" : "checkmark")
                                    } else {
                                        Text(item.isShared ? "\(item.title) · Paylaşılan" : item.title)
                                    }
                                }
                            }
                        }
                        Divider()
                    }
                    Button("Araç detayı", systemImage: "info.circle") { onOpenDetail() }
                    Button("Senaryolar rehberi", systemImage: "book") { onOpenScenarioGuide() }
                    Button("Servis kartı", systemImage: "wrench.and.screwdriver") { onOpenService() }
                    Button("Seyahatname", systemImage: "chart.xyaxis.line") { onOpenExperience() }
                    Button("Bildirimler & destek", systemImage: "bell.badge") { onOpenAccount() }
                    Menu("Bluetooth", systemImage: "dot.radiowaves.left.and.right") {
                        Button("Bluetooth komutları", systemImage: "key.horizontal") { onOpenCommands() }
                        Button("Bluetooth taraması", systemImage: "dot.radiowaves.left.and.right") { onOpenDiscovery() }
                    }
                    Menu("Görünüm", systemImage: "paintpalette") {
                        Picker("Renk teması", selection: $themeName) {
                            ForEach(ToggThemeStyle.selectable) { style in
                                Text(style.title).tag(style.rawValue)
                            }
                        }
                        Picker("Yoğunluk", selection: $layoutName) {
                            Text("Rahat").tag(DashboardLayoutStyle.classic.rawValue)
                            Text("Sıkı").tag(DashboardLayoutStyle.minimal.rawValue)
                        }
                        Button("Tasarım önizleme", systemImage: "square.grid.2x2") { onOpenDesignPreview() }
                    }
                    Divider()
                    Button("Çıkış yap", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { onLogout() }
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).fill(DSColor.surfaceVariant))
                }
                .accessibilityLabel("Menü")
                .accessibilityIdentifier("header.menu")
            }

            Button(action: onRefresh) {
                HStack(spacing: DSSpace.sm) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(connected ? (telemetryIsFresh ? DSColor.positive : DSColor.warning) : DSColor.negative)
                            .frame(width: 7, height: 7)
                        Text(connected ? (telemetryIsFresh ? "Bağlı" : "Son veri") : "Veri yok")
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(.white)
                        Text("•")
                            .foregroundStyle(DSColor.muted)
                        Text(telemetryLabel + " " + updatedText)
                            .font(ToggTheme.text(.micro))
                            .foregroundStyle(DSColor.muted)
                            .lineLimit(1)
                    }
                    Spacer(minLength: DSSpace.xs)
                    if busy {
                        ProgressView().tint(DSColor.accent).scaleEffect(0.75)
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(DSColor.accent)
                            Text(location ?? "Konum yok")
                                .font(ToggTheme.text(.micro, weight: .medium))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                }
                .padding(.horizontal, DSSpace.sm)
                .padding(.vertical, 10)
                .dsCard()
            }
            .buttonStyle(.plain)
        }
    }
}
