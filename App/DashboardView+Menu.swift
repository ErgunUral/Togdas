import SwiftUI

extension DashboardView {

    // MARK: - Alt menü

    var bottomBar: some View {
        HStack(spacing: DSSpace.xxs) {
            ForEach(DashboardTab.allCases) { item in
                Button { vm.tab = item } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(ToggTheme.text(.headline, weight: vm.tab == item ? .semibold : .regular))
                        Text(item.title)
                            .font(ToggTheme.text(.micro, weight: vm.tab == item ? .bold : .regular))
                            .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(vm.tab == item ? DSColor.accent : DSColor.muted)
                    .background(
                        RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous)
                            .fill(vm.tab == item ? DSColor.accent.opacity(0.12) : .clear)
                    )
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityLabel("\(item.title) sekmesi")
                .accessibilityIdentifier("vm.tab.\(item.rawValue)")
                .accessibilityValue(vm.tab == item ? "Seçili" : "")
                .accessibilityAddTraits(vm.tab == item ? .isSelected : [])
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
