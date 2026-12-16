import SwiftUI

/// Anlık araç hızı yalnızca API açıkça sağladığında gösterilir.
struct VehicleSpeedCard: View {
    let speedKPH: Double?
    let updatedAt: Date?

    private var isFresh: Bool {
        guard let updatedAt else { return false }
        return Date().timeIntervalSince(updatedAt) < 300
    }

    var body: some View {
        HStack(spacing: DSSpace.md) {
            Image(systemName: "speedometer")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(DSColor.accent)
                .frame(width: 44, height: 44)
                .background(Circle().fill(DSColor.accent.opacity(0.14)))

            VStack(alignment: .leading, spacing: 3) {
                Text("Anlık hız")
                    .font(ToggTheme.text(.lead, weight: .semibold))
                    .foregroundStyle(.white)

                if let speedKPH, isFresh {
                    Text("\(speedKPH, format: .number.precision(.fractionLength(0...1))) km/sa")
                        .font(ToggTheme.text(.title, weight: .bold))
                        .foregroundStyle(DSColor.accent)
                } else if speedKPH != nil {
                    Text("Son hız verisi eski")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.warning)
                } else {
                    Text("Bu telemetride sağlanmıyor")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.muted)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(DSSpace.md)
        .dsCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("vehicle.speed")
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let speedKPH else { return "Anlık hız bilgisi bu telemetride sağlanmıyor" }
        guard isFresh else { return "Son hız verisi eski" }
        return "Anlık hız \(Int(speedKPH.rounded())) kilometre saat"
    }
}
