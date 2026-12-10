import SwiftUI

/// Kokpit tasarım önizlemesi (Yön 1).
struct DesignPreviewView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var toastVisible = true

    var body: some View {
        SheetShell(
            title: "Kokpit önizleme",
            subtitle: "Yön 1: koyu kokpit / otomotiv. Büyük değer, net durum, teknik panel.",
            footnote: "Örnek değerler sabittir; bu ekran araç verisi okumaz ve komut göndermez."
        ) {
            VStack(alignment: .leading, spacing: DSSpace.lg) {
                StatusHero(
                    eyebrow: "ARAÇ",
                    title: "Kilitli",
                    subtitle: "12 sn önce · BLE",
                    status: .fresh,
                    statusDetail: "Güncel",
                    metrics: [
                        HeroMetric(label: "Menzil", value: "312 km", icon: "road.lanes"),
                        HeroMetric(label: "Batarya", value: "%64", icon: "battery.75"),
                        HeroMetric(label: "12 V", value: "%78", icon: "bolt.batteryblock")
                    ],
                    footer: "Komut onayı uygulandı anlamına gelmez; sonuç imzalı telemetriden doğrulanır.",
                    primaryTitle: "Veriyi yenile",
                    primaryIcon: "arrow.clockwise",
                    primaryAction: {}
                )

                SectionHeader(title: "Gösterge paneli", subtitle: "Büyük değer + teknik bağlam")
                HStack(spacing: DSSpace.md) {
                    GaugeRing(title: "Batarya", valueText: "%64", progress: 0.64, tint: DSColor.accent, subtitle: "312 km")
                    GaugeRing(title: "Hedef", valueText: "%80", progress: 0.80, tint: DSColor.positive, subtitle: "kalan %16")
                    GaugeRing(title: "12 V", valueText: "%78", progress: 0.78, tint: DSColor.warning, subtitle: "stabil")
                }
                .frame(maxWidth: .infinity)
                .padding(DSSpace.md)
                .dsCard()

                SectionHeader(title: "Kokpit göstergeleri")
                VStack(spacing: DSSpace.md) {
                    HStack(alignment: .top, spacing: DSSpace.md) {
                        MetricReadout(value: "312", unit: "km", label: "Menzil")
                        MetricReadout(value: "%64", label: "Batarya", tint: DSColor.accent)
                        MetricReadout(value: "—", unit: "km/s", label: "Hız", tint: DSColor.muted)
                    }
                    Divider().overlay(DSColor.outline.opacity(0.5))
                    GaugeBar(label: "Batarya", valueText: "%64", progress: 0.64, tint: DSColor.accent, detail: "Son veri 12 sn önce")
                    GaugeBar(label: "Şarj hedefi", valueText: "%80", progress: 0.80, tint: DSColor.positive, detail: "Hedefe %16")
                }
                .padding(DSSpace.md)
                .dsCard()

                SectionHeader(title: "Komutlar")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: DSSpace.sm),
                                    GridItem(.flexible(), spacing: DSSpace.sm)], spacing: DSSpace.sm) {
                    ActionTile(title: "Kilitli", subtitle: "Kapılar", icon: "lock.fill", active: true, tint: DSColor.accent) {}
                    ActionTile(title: "Kapalı", subtitle: "İklim", icon: "snowflake", tint: DSColor.info) {}
                    ActionTile(title: "Kapalı", subtitle: "Bagaj", icon: "car.side.rear.open", tint: DSColor.warning) {}
                    ActionTile(title: "Hazır", subtitle: "Sürüş", icon: "steeringwheel", active: true, tint: DSColor.positive) {}
                }

                SectionHeader(title: "Durumlar")
                HStack(spacing: DSSpace.xs) {
                    StatusPill(status: .fresh)
                    StatusPill(status: .waiting)
                    StatusPill(status: .stale)
                    StatusPill(status: .critical)
                }

                if toastVisible {
                    ToastBanner(text: "Kokpit teması uygulandı.", status: .fresh) { toastVisible = false }
                }
            }
            .dsAppear(index: 0, reduceMotion: reduceMotion)
        }
    }
}
