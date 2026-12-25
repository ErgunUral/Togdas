import SwiftUI

struct WindowPositionsCard: View {
    let positions: [WindowPosition]

    private var hasApproximateValues: Bool {
        positions.contains { $0.isApproximate }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(title: "Cam konumları", subtitle: "Yaklaşık")

            if positions.isEmpty {
                Label("VehicleInfo API yanıtında cam konumu alanı yok.", systemImage: "exclamationmark.triangle")
                    .font(ToggTheme.text(.body))
                    .foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(DSSpace.md)
                    .dsCard()
            } else {
                VStack(spacing: DSSpace.xs) {
                    ForEach(positions) { position in
                        WindowPositionRow(position: position)
                    }
                }
                .padding(DSSpace.md)
                .dsCard()
            }

            if hasApproximateValues {
                Text("Yüzdeler yaklaşık; araçta kalibrasyon bekliyor.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct WindowPositionRow: View {
    let position: WindowPosition

    var body: some View {
        HStack(spacing: DSSpace.xs) {
            Text(position.position.title)
                .font(ToggTheme.text(.body))
                .foregroundStyle(.white)

            Spacer(minLength: DSSpace.sm)

            Text(position.percent / 100, format: .percent.precision(.fractionLength(1)))
                .font(ToggTheme.text(.body, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(DSColor.warning)

            Text("açık")
                .font(ToggTheme.text(.body))
                .foregroundStyle(DSColor.muted)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cam (position.position.title)")
        .accessibilityValue(Text(
            "(position.percent / 100, format: .percent.precision(.fractionLength(1))) açık"
        ))
    }
}
