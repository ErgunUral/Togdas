import SwiftUI

/// Uygulama içi uyarı ayarları (#1 araç açık kaldı, #5 soğuk sabah).
/// Hiçbiri araca komut göndermez; yalnız yerel bildirim kararlarını açar.
struct NotificationSettingsView: View {
    @ObservedObject private var model = GarageModel.shared
    @AppStorage(GarageModel.leftOpenEnabledKey) private var leftOpenEnabled = true
    @AppStorage(GarageModel.coldMorningEnabledKey) private var coldMorningEnabled = false
    @AppStorage(GarageModel.coldMorningDepartureKey) private var departureMinutes = ColdMorningPolicy.defaultDepartureMinutes
    @AppStorage(WeeklyDigestNotifier.enabledKey) private var weeklyDigestEnabled = false

    private var departureBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(byAdding: .minute, value: departureMinutes,
                                      to: Calendar.current.startOfDay(for: Date())) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                departureMinutes = (c.hour ?? 8) * 60 + (c.minute ?? 0)
            })
    }

    var body: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: DSSpace.md) {
                    card(title: "Araç açık kaldı", icon: "lock.trianglebadge.exclamationmark") {
                        Toggle("Uzaklaşınca uyar", isOn: $leftOpenEnabled)
                            .tint(DSColor.accent)
                        note("Bağlantı koptuğunda kilit, kapı ya da bagaj açık görünüyorsa 2 dk sonra bildirim gelir. Araca dönersen iptal olur. Son durum bilinmiyorsa uyarı yapılmaz.")
                    }
                    card(title: "Soğuk sabah önerisi", icon: "snowflake") {
                        Toggle("Kalkıştan önce öner", isOn: $coldMorningEnabled)
                            .tint(DSColor.accent)
                        if coldMorningEnabled {
                            DatePicker("Kalkış saati", selection: departureBinding, displayedComponents: .hourAndMinute)
                                .tint(DSColor.accent)
                        }
                        note("Son bilinen dış sıcaklık \(Int(ColdMorningPolicy.thresholdC)) °C veya altındaysa kalkıştan \(ColdMorningPolicy.leadMinutes) dk önce bildirim gelir. Klima kendiliğinden açılmaz; bildirime dokunup uygulamadan onaylarsın.")
                    }
                    card(title: "Haftalık sürüş özeti", icon: "calendar.badge.clock") {
                        Toggle("Pazar 19:00'da özet bildir", isOn: $weeklyDigestEnabled)
                            .tint(DSColor.accent)
                        note("Son 7 günün sürüş ve şarj özeti cihazda hesaplanıp bildirilir. Yapay zeka anahtarı gerekmez. Özet, uygulama her açıldığında güncellenir.")
                    }
                    card(title: "Park hatırlatıcısı", icon: "parkingsign.circle") {
                        Toggle("Park halinde bildirim", isOn: $model.parkReminderEnabled)
                            .tint(DSColor.accent)
                        if model.parkReminderEnabled {
                            Picker("Süre", selection: $model.parkReminderHours) {
                                ForEach(ParkReminderPolicy.allowedHours, id: \.self) { hours in
                                    Text("\(hours) saat").tag(hours)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(DSColor.accent)
                        }
                        note("Araç kilitli, şarj yok ve standby'da \(model.parkReminderHours) saat sonra bildirim gönderilir. 12 V akü ve şarj durumunu kontrol etmeni hatırlatır.")
                    }
                }
                .padding(DSSpace.md)
            }
        }
        .navigationTitle("Uyarı ayarları")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: leftOpenEnabled) { _, value in
            GarageModel.shared.leftOpenEnabled = value
        }
        .onChange(of: coldMorningEnabled) { _, _ in GarageModel.shared.evaluateColdMorning() }
        .onChange(of: weeklyDigestEnabled) { _, _ in
            WeeklyDigestNotifier.refresh(vin: GarageModel.shared.vehicles.first?.vin)
        }
        .onChange(of: departureMinutes) { _, _ in GarageModel.shared.evaluateColdMorning() }
    }

    private func card<Content: View>(title: String, icon: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            Label(title, systemImage: icon)
                .font(ToggTheme.text(.body, weight: .semibold))
                .foregroundStyle(.white)
            content()
                .font(ToggTheme.text(.caption, weight: .medium))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DSSpace.md)
        .dsCard()
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(ToggTheme.text(.micro))
            .foregroundStyle(DSColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }
}
