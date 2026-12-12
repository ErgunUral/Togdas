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
    /// Yalnız efekt noktası kaydının anahtarı; ekrana yazılmaz.
    var vin: String = ""

    @State private var selection: PhotosPickerItem?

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
                        .frame(height: 188)
                        .frame(maxWidth: .infinity)
                        .overlay(LockEffectVideoOverlay(vin: vin, fill: false))
                        .overlay(PhotoLockEffectOverlay(imageSize: appearanceImage.size, vin: vin, source: .render, fill: false))
                        .padding(.horizontal, DSSpace.sm)
                        .padding(.vertical, DSSpace.xs)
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

            PhotosPicker(selection: $selection, matching: .images, photoLibrary: .shared()) {
                Label(image == nil ? "Fotoğraf ekle" : "Fotoğrafı değiştir", systemImage: "photo.badge.plus")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(DSColor.accent)
            .disabled(isBusy)
            .accessibilityLabel(image == nil ? "Araç fotoğrafı ekle" : "Araç fotoğrafını değiştir")
            .onChange(of: selection) { newValue in
                guard let newValue else { return }
                onPick(newValue)
                selection = nil
            }
        }
        .padding(DSSpace.md)
        .dsCard()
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
