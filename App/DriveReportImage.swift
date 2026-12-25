import SwiftUI
import UIKit

/// Seyahatname raporunun paylaşılabilir görseli. Sayılar `DrivingStatsStore` günlük özetlerinden gelir.
struct DriveReportCard: View {
    let days: [DrivingStatsStore.DailySummary]
    let generatedAt: Date

    private var totalKm: Double { days.reduce(0) { $0 + $1.km } }
    private var averageKm: Double { days.isEmpty ? 0 : totalKm / Double(days.count) }
    private var longest: DrivingStatsStore.DailySummary? { days.max { $0.km < $1.km } }
    private var maxKm: Double { max(days.map(\.km).max() ?? 0, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Toqdas · Seyahatname")
                    .font(.system(size: 22, weight: .bold))
                Text(periodText)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 14) {
                stat("\(Self.km(totalKm))", "toplam km")
                stat("\(days.count)", "kayıtlı gün")
                stat("\(Self.km(averageKm))", "günlük ortalama")
            }
            if let longest {
                Text("En uzun gün: \(Self.km(longest.km)) km (\(Self.shortDate(longest.date)))")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            bars
            Text("Oluşturuldu: \(Self.stamp(generatedAt))")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 420, alignment: .leading)
        .background(Color(.systemBackground))
    }

    private var periodText: String {
        guard let first = days.first, let last = days.last else { return "Veri yok" }
        return "\(Self.shortDate(first.date)) – \(Self.shortDate(last.date))"
    }

    private var bars: some View {
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(days, id: \.date) { day in
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.teal.gradient)
                    .frame(height: max(3, CGFloat(day.km / maxKm) * 110))
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 110, alignment: .bottom)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static func km(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }

    private static func shortDate(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[2]).\(parts[1])"
    }

    private static func stamp(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMM yyyy HH:mm"
        return f.string(from: date)
    }
}

enum DriveReportImage {
    /// Raporu PNG olarak yazar; yazılamazsa nil döner.
    @MainActor
    static func writePNG(days: [DrivingStatsStore.DailySummary], now: Date = Date()) -> URL? {
        let renderer = ImageRenderer(content: DriveReportCard(days: days, generatedAt: now))
        renderer.scale = 3
        guard let image = renderer.uiImage, let data = image.pngData() else { return nil }
        let name = "Toqdas-seyahat-raporu-\(Int(now.timeIntervalSince1970)).png"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
