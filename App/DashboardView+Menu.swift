import SwiftUI

extension DashboardView {

    // MARK: - Alt menü

    var bottomBar: some View {
        HStack(spacing: DSSpace.xxs) {
            ForEach(DashboardTab.allCases) { item in
                Button { tab = item } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 17, weight: tab == item ? .semibold : .regular))
                        Text(item.title)
                            .font(ToggTheme.text(.micro, weight: tab == item ? .bold : .regular))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(tab == item ? DSColor.accent : DSColor.muted)
                    .background(
                        RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous)
                            .fill(tab == item ? DSColor.accent.opacity(0.12) : .clear)
                    )
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityLabel("\(item.title) sekmesi")
                .accessibilityIdentifier("tab.\(item.rawValue)")
                .accessibilityValue(tab == item ? "Seçili" : "")
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(.horizontal, DSSpace.xs)
        .padding(.top, DSSpace.xs)
        .padding(.bottom, DSSpace.xxs)
        .background(
            DSColor.surface
                .overlay(alignment: .top) {
                    Rectangle().fill(DSColor.outline.opacity(0.5)).frame(height: 1)
                }
        )
    }
}
