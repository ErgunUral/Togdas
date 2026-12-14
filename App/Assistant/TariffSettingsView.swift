// Gece tarifesi ayar sayfası (Faz 2). Değerler UserDefaults'a yazılır; planlayıcı
// (AssistantPlanner) aynı anahtarları okur. Komut göndermez.

import SwiftUI

struct TariffSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    private let defaults: UserDefaults

    @State private var enabled: Bool
    @State private var startHour: Int
    @State private var endHour: Int
    @State private var priceText: String
    @State private var capacityText: String
    @State private var chargerText: String
    @State private var error: String?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let hasTariff = defaults.object(forKey: AssistantPlanner.nightPriceKey) != nil
        _enabled = State(initialValue: hasTariff)
        _startHour = State(initialValue: hasTariff ? defaults.integer(forKey: AssistantPlanner.nightStartKey) : 22)
        _endHour = State(initialValue: hasTariff ? defaults.integer(forKey: AssistantPlanner.nightEndKey) : 6)
        _priceText = State(initialValue: hasTariff
            ? String(format: "%.2f", defaults.double(forKey: AssistantPlanner.nightPriceKey)) : "")
        let capacity = defaults.object(forKey: AssistantPlanner.capacityKey) == nil
            ? DrivingStats.batteryCapacityKWh : defaults.double(forKey: AssistantPlanner.capacityKey)
        let charger = defaults.object(forKey: AssistantPlanner.chargerKey) == nil
            ? AssistantPlanner.defaultChargerKW : defaults.double(forKey: AssistantPlanner.chargerKey)
        _capacityText = State(initialValue: String(format: "%.1f", capacity))
        _chargerText = State(initialValue: String(format: "%.1f", charger))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Gece tarifesi var", isOn: $enabled)
                        .accessibilityIdentifier("tariff.enabled")
                }
                Section("Araç ve şarj") {
                    TextField("Batarya kapasitesi (kWh)", text: $capacityText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("vehicle.capacity")
                    TextField("Şarj gücü (kW)", text: $chargerText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("vehicle.charger")
                }
                if enabled {
                    Section("Gece penceresi") {
                        Stepper("Başlangıç: \(startHour):00", value: $startHour, in: 0...23)
                            .accessibilityIdentifier("tariff.start")
                        Stepper("Bitiş: \(endHour):00", value: $endHour, in: 0...23)
                            .accessibilityIdentifier("tariff.end")
                    }
                    Section("Gece kWh fiyatı (₺)") {
                        TextField("Örn: 4,20", text: $priceText)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("tariff.price")
                    }
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
                Section {
                    Text("Gece penceresi gece yarısını geçebilir (örn. 22:00–06:00). Gündüz fiyatı, Enerji ayarlarındaki kWh fiyatıdır.")
                        .font(.footnote)
                        .foregroundStyle(DSColor.muted)
                }
            }
            .navigationTitle("Şarj ayarları")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet", action: save)
                        .accessibilityIdentifier("tariff.save")
                }
            }
        }
    }

    private func save() {
        switch VehicleInput.values(capacityText: capacityText, chargerText: chargerText) {
        case .failure(.invalidCapacity):
            error = "Batarya kapasitesi 10–200 kWh arasında olmalı."
            return
        case .failure(.invalidChargerPower):
            error = "Şarj gücü 1–250 kW arasında olmalı."
            return
        case .success(let vehicle):
            defaults.set(vehicle.capacityKWh, forKey: AssistantPlanner.capacityKey)
            defaults.set(vehicle.chargerKW, forKey: AssistantPlanner.chargerKey)
        }
        guard enabled else {
            defaults.removeObject(forKey: AssistantPlanner.nightStartKey)
            defaults.removeObject(forKey: AssistantPlanner.nightEndKey)
            defaults.removeObject(forKey: AssistantPlanner.nightPriceKey)
            dismiss()
            return
        }
        switch TariffInput.window(startHour: startHour, endHour: endHour, priceText: priceText) {
        case .failure(.sameHours):
            error = "Başlangıç ve bitiş saati aynı olamaz."
        case .failure(.invalidPrice):
            error = "Fiyat 0 ile \(Int(EnergyPricing.maximumPricePerKWh)) ₺ arasında olmalı."
        case .success(let window):
            defaults.set(window.startHour, forKey: AssistantPlanner.nightStartKey)
            defaults.set(window.endHour, forKey: AssistantPlanner.nightEndKey)
            defaults.set(window.pricePerKWh, forKey: AssistantPlanner.nightPriceKey)
            dismiss()
        }
    }
}
