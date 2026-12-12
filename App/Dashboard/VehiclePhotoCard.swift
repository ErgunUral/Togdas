import SwiftUI
import PhotosUI
import UIKit

struct VehiclePhotoCard: View {
    let image: UIImage?
    /// Kullanıcı fotoğrafı yoksa gösterilen, renk bilgisine göre seçilen
    /// otomatik araç render'ı.
    let appearanceImage: UIImage?
    let appearanceCaption: String?
    /// Araç listesi plakası. Boşsa gösterilmez; VIN yazılmaz.
    let plate: String
    let isBusy: Bool
    let onPick: (PhotosPickerItem) -> Void
    let onRemove: () -> Void
    /// Kartın altındaki küçük göstergeler (batarya, 12 V). Boşsa satır yok.
    var gauges: [MiniGaugeItem] = []
    /// Yalnız efekt noktası kaydının anahtarı; ekrana yazılmaz.
    var vin: String = ""


    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Araç görünümü")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text(image == nil ? "Sistem rengi ve plaka bilgisi" : "Özel araç fotoğrafı")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                }
                Spacer()
                // Fotoğraf ekleme düğmesi kaldırıldı (kullanıcı isteği 2026-12-12).
                if image != nil {
                    Button(role: .destructive, action: onRemove) {
                        Text("Kaldır")
                            .font(ToggTheme.text(.micro, weight: .bold))
                    }
                    .buttonStyle(.plain)
                    .disabled(isBusy)
                    .accessibilityLabel("Araç fotoğrafını kaldır")
                }
            }

            ZStack {
                RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [DSColor.surfaceVariant, DSColor.surface],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous)
                            .stroke(DSColor.outline.opacity(0.5), lineWidth: 1)
                    )
                    .frame(height: 196)

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 196)
                        .frame(maxWidth: .infinity)
                        .overlay(LockEffectVideoOverlay(vin: vin, fill: true))
                        .overlay(PhotoLockEffectOverlay(imageSize: image.size, vin: vin, source: .photo, fill: true))
                        .clipShape(RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous))
                        .accessibilityLabel("Araç fotoğrafı" + (!plate.isEmpty ? ", \(plate)" : ""))
                        .overlay(alignment: .bottomTrailing) {
                            if !plate.isEmpty {
                                vehiclePlateBadge(plate)
                                    .padding(10)
                            }
                        }
                } else if let appearanceImage {
                    Image(uiImage: appearanceImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 196)
                        .frame(maxWidth: .infinity)
                        .overlay(LockEffectVideoOverlay(vin: vin, fill: false))
                        .overlay(PhotoLockEffectOverlay(imageSize: appearanceImage.size, vin: vin, source: .render, fill: false))
                        .accessibilityLabel(
                            "Araç görseli"
                            + (appearanceCaption.map { ", \($0)" } ?? "")
                            + (!plate.isEmpty ? ", \(plate)" : "")
                        )
                        .overlay(alignment: .bottomLeading) {
                            if let appearanceCaption {
                                vehiclePhotoPill(appearanceCaption)
                                    .padding(10)
                            }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            if !plate.isEmpty {
                                vehiclePlateBadge(plate)
                                    .padding(10)
                            }
                        }
                } else {
                    VStack(spacing: DSSpace.xs) {
                        Image(systemName: "car.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(DSColor.muted)
                        Text("Araç görseli bekleniyor")
                            .font(ToggTheme.text(.caption, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Sistem rengi gelince burada görünür.")
                            .font(ToggTheme.text(.micro))
                            .foregroundStyle(DSColor.muted)
                    }
                    .accessibilityElement(children: .combine)
                }

                if isBusy {
                    ProgressView()
                        .tint(DSColor.accent)
                }
            }

            if !gauges.isEmpty {
                Divider().overlay(DSColor.outline.opacity(0.4))
                HStack(spacing: DSSpace.md) {
                    ForEach(gauges) { MiniGauge(item: $0) }
                }
            }
        }
        .padding(DSSpace.md)
        .dsCard()
        // Kilit/bagaj efekti burada oynar: görünürlük kaydı bu karttadır
        // (Kilit efekti ayarları artık Ayarlar ekranında).
        .onAppear {
            LockEffectTrigger.shared.currentVIN = vin
            LockEffectTrigger.shared.viewerAppeared()
            #if DEBUG
            // Geliştirme: `-lockEffectDemo lock|unlock|trunkOpen|trunkClose`
            // ile açılışta önizleme (araca komut gitmez).
            if let demo = UserDefaults.standard.string(forKey: "lockEffectDemo") {
                let kind: LockEffect.Kind = ["unlock": .unlock, "trunkOpen": .trunkOpen,
                                             "trunkClose": .trunkClose][demo] ?? .lock
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                    LockEffectTrigger.shared.fire(kind, preview: true)
                }
            }
            #endif
        }
        .onDisappear { LockEffectTrigger.shared.viewerDisappeared() }
    }

    private func vehiclePhotoPill(_ text: String) -> some View {
        Text(text)
            .font(ToggTheme.text(.micro, weight: .semibold))
            .foregroundStyle(DSColor.muted)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(DSColor.surfaceVariant.opacity(0.9)))
    }

    /// Gerçek TR plakası görünümü: mavi şerit + plaka metni.
    private func vehiclePlateBadge(_ plate: String) -> some View {
        HStack(spacing: 0) {
            ZStack {
                Rectangle()
                    .fill(Color(red: 0.0, green: 0.23, blue: 0.66))
                Text("TR")
                    .font(.system(size: 7, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: 20)

            Text(plate)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.black.opacity(0.88))
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.94))
        }
        .fixedSize()
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .stroke(Color.black.opacity(0.18), lineWidth: 0.6)
        )
        .accessibilityLabel("Plaka \(plate)")
    }
}

/// Araç görünümü kartının alt satırındaki küçük halka gösterge.
struct MiniGaugeItem: Identifiable {
    let title: String
    let valueText: String
    /// nil = veri yok (halka boş, değer "—").
    let progress: Double?
    let tint: Color
    var subtitle: String? = nil
    var id: String { title }
}

private struct MiniGauge: View {
    let item: MiniGaugeItem

    private var clamped: Double? {
        guard let p = item.progress, p.isFinite else { return nil }
        return min(max(p, 0), 1)
    }

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle().stroke(DSColor.surfaceVariant, lineWidth: 4)
                if let clamped {
                    Circle()
                        .trim(from: 0, to: clamped)
                        .stroke(item.tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
            }
            .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(ToggTheme.text(.micro, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
                HStack(spacing: 4) {
                    Text(item.valueText)
                        .font(ToggTheme.text(.body, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                    if let subtitle = item.subtitle {
                        Text("· \(subtitle)")
                            .font(ToggTheme.text(.caption))
                            .foregroundStyle(DSColor.muted)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.title)
        .accessibilityValue([item.valueText, item.subtitle].compactMap { $0 }.joined(separator: ", "))
    }
}
