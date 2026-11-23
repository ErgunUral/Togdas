import SwiftUI
import PhotosUI
import UIKit

struct VehiclePhotoCard: View {
    let image: UIImage?
    let isBusy: Bool
    let onPick: (PhotosPickerItem) -> Void
    let onRemove: () -> Void

    @State private var selection: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            HStack {
                Label("Araç Fotoğrafı", systemImage: "camera.fill")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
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
                RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous)
                    .fill(DSColor.surfaceVariant)
                    .frame(height: 180)

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous))
                        .accessibilityLabel("Araç fotoğrafı")
                } else {
                    VStack(spacing: DSSpace.xs) {
                        Image(systemName: "car.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(DSColor.muted)
                        Text("Aracına özel bir fotoğraf ekle")
                            .font(ToggTheme.text(.caption))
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
                Label(image == nil ? "Fotoğraf Ekle" : "Fotoğrafı Değiştir", systemImage: "photo.badge.plus")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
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
}
