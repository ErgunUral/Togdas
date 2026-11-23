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
