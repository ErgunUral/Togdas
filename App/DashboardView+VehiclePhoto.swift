import SwiftUI
import PhotosUI
import UIKit

extension DashboardView {
    func loadVehiclePhoto() {
        let vin = vehicle.vin
        Task.detached(priority: .userInitiated) {
            let image = VehiclePhotoStore().loadPhoto(for: vin)
            await MainActor.run {
                guard self.vehicle.vin == vin else { return }
                self.vehiclePhoto = image
            }
        }
    }

    /// Kayıtlı model/renk bilgisini ve ona karşılık gelen paket görselini
    /// yükler. Ağ beklemeden kart doğru görseli gösterir.
    func loadVehicleAppearance() {
        let vin = vehicle.vin
        let saved = VehicleAppearanceStore().load(vin: vin)
        let manual = VehicleAppearanceStore().loadOverride(vin: vin)
        Task.detached(priority: .utility) {
            let image = (manual ?? saved?.imageName).flatMap { VehicleRenderAsset.image(named: $0) }
            await MainActor.run {
                guard self.vehicle.vin == vin else { return }
                self.vehicleAppearance = saved
                self.vehicleColorOverride = manual
                self.vehicleRenderImage = image
            }
        }
    }

    /// `VehicleInfo` yanıtından model/renk bilgisini tazeler. Liste boyası ve
    /// elle seçilen renk korunur; info yalnız boş alanı doldurur.
    func applyVehicleAppearance(fromVehicleInfo data: Data) {
        let vin = vehicle.vin
        guard let info = VehicleAppearance.parse(vehicleInfo: data) else { return }
        let store = VehicleAppearanceStore()
        let merged = VehicleAppearance.merging(saved: store.load(vin: vin), info: info)
        store.save(merged, vin: vin)
        guard merged != vehicleAppearance else { return }
        // Elle seçilen boya sunucu rengine üstündür; görsel değişmez.
        if store.loadOverride(vin: vin) != nil {
            vehicleAppearance = merged
            return
        }
        Task.detached(priority: .utility) {
            let image = merged.imageName.flatMap { VehicleRenderAsset.image(named: $0) }
            await MainActor.run {
                guard self.vehicle.vin == vin else { return }
                self.vehicleAppearance = merged
                self.vehicleRenderImage = image
            }
        }
    }



    /// Ayarlar → Araç rengi. nil = otomatik (Togg verisi).
    func setVehicleColorOverride(_ file: String?) {
        VehicleAppearanceStore().saveOverride(file, vin: vehicle.vin)
        loadVehicleAppearance()
    }

    func handleVehiclePhotoPick(_ item: PhotosPickerItem) {
        let vin = vehicle.vin
        vehiclePhotoBusy = true
        Task {
            defer { vehiclePhotoBusy = false }
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    error = "Fotoğraf yüklenemedi."
                    return
                }
                try VehiclePhotoStore().savePhoto(image, for: vin)
                guard vehicle.vin == vin else { return }
                vehiclePhoto = image
            } catch {
                self.error = (error as? LocalizedError)?.errorDescription ?? "Fotoğraf kaydedilemedi."
            }
        }
    }

    func removeVehiclePhoto() {
        let vin = vehicle.vin
        vehiclePhotoBusy = true
        Task {
            defer { vehiclePhotoBusy = false }
            do {
                try VehiclePhotoStore().removePhoto(for: vin)
                guard vehicle.vin == vin else { return }
                vehiclePhoto = nil
            } catch {
                self.error = (error as? LocalizedError)?.errorDescription ?? "Fotoğraf kaldırılamadı."
            }
        }
    }
}
