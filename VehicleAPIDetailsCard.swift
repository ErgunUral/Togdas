import SwiftUI

struct VehicleAPIDetailsCard: View {
    let extras: VehicleExtras?

    private var hasDetails: Bool {
        guard let extras else { return false }
        return extras.manufacture != nil
            || extras.model != nil
            || extras.year != nil
            || extras.color != nil
            || extras.softwareVersion != nil
            || extras.batteryTemperature != nil
            || extras.batteryTotalEnergy != nil
            || extras.batteryCycle != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(title: "Araç API ayrıntıları", subtitle: "VehicleInfo")

            if let extras, hasDetails {
                VStack(spacing: DSSpace.xs) {
                    if let manufacture = extras.manufacture {
                        DataRow(label: "Üretici", value: manufacture)
                    }
                    if let model = extras.model {
                        DataRow(label: "Model", value: model)
                    }
                    if let year = extras.year {
                        DataRow(label: "Model yılı", value: year)
                    }
                    if let color = extras.color {
                        DataRow(label: "Renk", value: color)
                    }
                    if let softwareVersion = extras.softwareVersion {
                        DataRow(label: "Yazılım", value: softwareVersion)
                    }
                    if let temperature = extras.batteryTemperature {
                        DataRow(
                            label: "Batarya sıcaklığı",
                            value: "\(TurkishFormat.decimal(temperature, digits: 1)) °C"
                        )
                    }
                    if let energy = extras.batteryTotalEnergy {
                        DataRow(
                            label: "Toplam enerji",
                            value: "\(TurkishFormat.decimal(energy, digits: 1)) kWh"
                        )
                    }
                    if let cycle = extras.batteryCycle {
                        DataRow(
                            label: "Batarya döngüsü",
                            value: TurkishFormat.decimal(cycle, digits: 1)
                        )
                    }
                }
                .padding(DSSpace.md)
                .dsCard()
            }
        }
    }
}
