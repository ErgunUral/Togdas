import SwiftUI

/// Sürüş günlüğü kartı (#6): bugün / dün / son 7 gün km ve tahmini
/// tüketim (%/100 km) + ortalama dış sıcaklık. kWh gösterilmez (araç
/// vermiyor); şarjlı aralıklar tüketime girmez.
struct DrivingLogCard: View {
    let vin: String
    /// Bulut verisi yenilendikçe kartın yeniden okunması için.
    let refreshToken: Date?

    private struct Row: Identifiable {
        let id: String
        let title: String
        let day: DrivingLog.Day?
    }

    private var rows: [Row] {
        let log = DrivingLogStore().load(vin: vin)
        let now = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now) ?? now
        return [
            Row(id: "today", title: "Bugün", day: log.day(now)),
            Row(id: "yesterday", title: "Dün", day: log.day(yesterday)),
            Row(id: "week", title: "Son 7 gün", day: log.summary(lastDays: 7, today: now))
        ]
    }

    var body: some View {
        let rows = self.rows
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            Label("Sürüş günlüğü", systemImage: "road.lanes")
                .font(ToggTheme.text(.lead, weight: .semibold))
                .foregroundStyle(DSColor.accent)
            ForEach(rows) { row in
                HStack {
                    Text(row.title)
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 80, alignment: .leading)
                    Text(row.day.map { DrivingLog.kmText($0.km) } ?? "—")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(row.day.map(DrivingLog.consumptionText) ?? "—")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.muted)
                    if let t = row.day?.averageTemperature {
                        Text("\(Int(t.rounded())) °C")
                            .font(ToggTheme.text(.micro))
                            .foregroundStyle(DSColor.muted)
                            .frame(width: 44, alignment: .trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            Text("Tahmini: bulut kilometre ve batarya farkından hesaplanır. Şarjlı aralıklar tüketime girmez; kWh verisi araçtan gelmez.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DSSpace.md)
        .dsCard()
        .id(refreshToken)
    }
}
