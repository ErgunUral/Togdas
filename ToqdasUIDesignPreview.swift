import SwiftUI

#Preview("Yeni dashboard UI") {
    ScrollView {
        VStack(alignment: .leading, spacing: DSSpace.lg) {
            StatusHero(
                eyebrow: "T10F · KOKPİT",
                title: "Kilitli",
                subtitle: "Az önce · BLE telemetrisi",
                status: .fresh,
                metrics: [
                    HeroMetric(label: "Batarya", value: "%82", icon: "battery.75", tint: DSColor.positive),
                    HeroMetric(label: "Menzil", value: "384 km", icon: "road.lanes"),
                    HeroMetric(label: "İnternet", value: "Aktif", icon: "antenna.radiowaves.left.and.right", tint: DSColor.info),
                    HeroMetric(label: "12 V", value: "%96", icon: "bolt.batteryblock", tint: DSColor.positive)
                ],
                footer: "Komut sonucu imzalı telemetriden doğrulanır.",
                primaryTitle: "Veriyi yenile",
                primaryIcon: "arrow.clockwise",
                primaryAction: {}
            )

            VStack(alignment: .leading, spacing: DSSpace.sm) {
                SectionHeader(
                    title: "Hızlı kontroller",
                    subtitle: "En sık kullandığınız işlemler"
                )

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: DSSpace.sm),
                        GridItem(.flexible(), spacing: DSSpace.sm)
                    ],
                    spacing: DSSpace.sm
                ) {
                    ActionTile(
                        title: "Kapılar",
                        subtitle: "Kilitli",
                        icon: "lock.fill",
                        active: true,
                        tint: DSColor.positive,
                        action: {}
                    )

                    ActionTile(
                        title: "İklimlendirme",
                        subtitle: "Kapalı",
                        icon: "snowflake",
                        tint: DSColor.info,
                        action: {}
                    )

                    ActionTile(
                        title: "Arka Bagaj",
                        subtitle: "Kapalı",
                        icon: "car.side.rear.open",
                        tint: DSColor.accent,
                        action: {}
                    )

                    ActionTile(
                        title: "Sürüş",
                        subtitle: "Hazır",
                        icon: "steeringwheel",
                        active: true,
                        tint: DSColor.accent,
                        action: {}
                    )
                }
            }
        }
        .padding(DSSpace.md)
    }
    .background(DSColor.background)
    .preferredColorScheme(.dark)
}
