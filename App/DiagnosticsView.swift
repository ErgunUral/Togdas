import SwiftUI

/// Tanı ekranı (Hesap merkezi → "Tanı"): saat eşitleme durumu ve son BLE
/// tanı olayları. Hesap sekmesinden taşındı; salt okunur, VIN göstermez.
struct DiagnosticsView: View {
    var body: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: DSSpace.md) {
                    watchSyncCard
                    connectionCostCard
                bleEventsCard
                }
                .padding(DSSpace.md)
            }
        }
        .navigationTitle("Tanı")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var watchSyncCard: some View {
        let details = UserDefaults.standard.dictionary(forKey: "toqdas.watch.sync.v1")
        let outcome = details?["outcome"] as? String ?? "bilinmiyor"
        let installed = details?["installed"] as? Bool ?? false
        let paired = details?["paired"] as? Bool ?? false
        let reachable = details?["reachable"] as? Bool ?? false
        let hasSnapshot = details?["hasSnapshot"] as? Bool ?? false
        let stamp = details?["at"] as? Double
        let dateText = stamp.map {
            Date(timeIntervalSince1970: $0).formatted(date: .abbreviated, time: .shortened)
        } ?? "—"
        return VStack(alignment: .leading, spacing: 6) {
            Label("Saat eşitleme durumu", systemImage: "applewatch")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(.white)
            HStack(spacing: 8) {
                statusDot(installed, label: "Kurulu")
                statusDot(paired, label: "Eşleşmiş")
                statusDot(reachable, label: "Erişilebilir")
                statusDot(hasSnapshot, label: "Veri")
            }
            Text("Son gönderim: \(outcome) · \(dateText)")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
            if !installed {
                Text("iPhone, saat uygulamasını kurulu görmüyor. Saatte Toqdas'ı açın; sorun sürerse saat uygulamasını silmeyin, iPhone'daki Watch uygulamasından yeniden yükleyin.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .dsCard()
    }

    /// Pil kararı ölçümle verilsin: son 24 saatte kaç BLE oturumu kuruldu.
    private var connectionCostCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Bağlantı maliyeti", systemImage: "battery.75")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(.white)
            Text(ConnectionCostLedger.text(ConnectionCostLedger().last24h()))
                .font(ToggTheme.text(.caption))
                .foregroundStyle(DSColor.muted)
            Label("Yaklaş-aç karnesi", systemImage: "figure.walk.arrival")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.top, 6)
            Text(ProximityScorecard.text(ProximityScorecard().summary()))
                .font(ToggTheme.text(.caption))
                .foregroundStyle(DSColor.muted)
            Text("Her bağlantı tam bir sertifika el sıkışmasıdır. Evde saatte onlarca bağlantı pil tüketir.")
                .font(.caption2).foregroundStyle(DSColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .dsCard()
    }

    private var bleEventsCard: some View {
        let recent = BLEDiagnosticStore.load().suffix(10).reversed()
        return VStack(alignment: .leading, spacing: 6) {
            Label("Son tanı olayları", systemImage: "stethoscope")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(.white)
            if recent.isEmpty {
                Text("Tanı kaydı yok. BLE bağlantısı kurulduğunda kayıtlar burada görünür.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            } else {
                ForEach(Array(recent), id: \.id) { event in
                    Text("\(event.timestamp.formatted(date: .omitted, time: .shortened)) · \(event.message)")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(2)
                }
            }
            Text("Tam tanı raporu komut ekranından paylaşılabilir.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .dsCard()
    }

    private func statusDot(_ value: Bool, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(value ? DSColor.positive : DSColor.muted)
                .frame(width: 6, height: 6)
            Text(label)
                .font(ToggTheme.text(.micro))
                .foregroundStyle(value ? .white : DSColor.muted)
        }
    }
}
