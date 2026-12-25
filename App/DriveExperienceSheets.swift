import SwiftUI

// MARK: - Hedef ve dışa aktarma
struct ExperienceDetailTarget: Identifiable {
    let id: String
    let kind: ExperienceKind
    let detailID: String

    init(kind: ExperienceKind, detailID: String) {
        self.kind = kind
        self.detailID = detailID
        self.id = kind.rawValue + ":" + detailID
    }
}

/// Togg Drive Experience: dönem özeti, topluluk karşılaştırması,

// MARK: - Dönem seçici

/// Takvimden dönem atlama. Haftalık için tarih, aylık için yıl+ay,
/// yıllık için yıl seçilir; gelecek dönem seçilemez.
struct PeriodPickerSheet: View {
    let period: String
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var year: Int
    @State private var month: Int
    @State private var weekDate: Date

    private let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                          "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    init(period: String, initialAnchor: String?, onSelect: @escaping (String) -> Void) {
        self.period = period
        self.onSelect = onSelect
        let now = Date()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let components = calendar.dateComponents([.year, .month], from: now)
        _year = State(initialValue: components.year ?? 2026)
        _month = State(initialValue: components.month ?? 1)
        _weekDate = State(initialValue: now)
        if let initialAnchor {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            formatter.dateFormat = period == "Annual" ? "yyyy"
                : (period == "Weekly" ? "yyyy-MM-dd" : "yyyy-MM")
            if let date = formatter.date(from: initialAnchor) {
                let parts = calendar.dateComponents([.year, .month], from: date)
                _year = State(initialValue: parts.year ?? _year.wrappedValue)
                _month = State(initialValue: parts.month ?? _month.wrappedValue)
                _weekDate = State(initialValue: date)
            }
        }
    }

    private var currentYear: Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar.component(.year, from: Date())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    switch period {
                    case "Annual":
                        yearGrid
                    case "Weekly":
                        DatePicker("Hafta", selection: $weekDate, in: weekRange,
                                   displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .tint(DSColor.accent)
                    default:
                        yearStepper
                        monthGrid
                    }
                }
                .padding(20)
            }
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle("Dönem seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var weekRange: ClosedRange<Date> {
        let start = Calendar(identifier: .gregorian).date(byAdding: .year, value: -3, to: Date()) ?? Date()
        return start...Date()
    }

    private var yearStepper: some View {
        HStack {
            Button { if year > 2023 { year -= 1 } } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 36)
            }
            .disabled(year <= 2023)
            Spacer()
            Text(String(year)).font(ToggTheme.text(.title, weight: .bold)).foregroundStyle(.white)
            Spacer()
            Button { if year < currentYear { year += 1 } } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 36)
            }
            .disabled(year >= currentYear)
        }
        .foregroundStyle(DSColor.accent)
        .padding(.horizontal, 8)
    }

    private var monthGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
            ForEach(1...12, id: \.self) { value in
                let disabled = year == currentYear && value > currentMonth
                Button {
                    choose(String(format: "%04d-%02d", year, value))
                } label: {
                    Text(months[value - 1])
                        .font(ToggTheme.text(.body, weight: .semibold))
                        .foregroundStyle(disabled ? DSColor.muted : .white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12)
                            .fill(disabled ? DSColor.surfaceVariant.opacity(0.4) : DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
                .disabled(disabled)
            }
        }
    }

    private var currentMonth: Int {
        Calendar(identifier: .gregorian).component(.month, from: Date())
    }

    private var yearGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
            ForEach(2023...currentYear, id: \.self) { value in
                Button {
                    choose(String(value))
                } label: {
                    Text(String(value))
                        .font(ToggTheme.text(.lead, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.surfaceVariant))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func choose(_ anchor: String) {
        onSelect(anchor)
        dismiss()
    }
}

// MARK: - Ayrıntı

struct ExperienceDetailSheet: View {
    let api: ToggAPI
    let vin: String
    let target: ExperienceDetailTarget
    let pricePerKWh: Double

    @Environment(\.dismiss) private var dismiss
    @State private var detail: ExperienceDetail?
    @State private var error: String?
    @State private var busy = false
    @State private var raw = ""
    @State private var generation = 0

    var body: some View {
        NavigationStack {
            ZStack {
                DSColor.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        if busy && detail == nil {
                            ProgressView().tint(DSColor.accent).padding(32)
                        }
                        if let error {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.negative)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(error).font(.footnote).foregroundStyle(DSColor.negative)
                                    Button("Tekrar dene") { Task { await load() } }
                                        .font(ToggTheme.text(.caption, weight: .bold))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 12).frame(height: 32)
                                        .background(Capsule().fill(DSColor.accent))
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.negative.opacity(0.08)))
                        }
                        if let detail {
                            detailHeader(detail)
                            if !detail.metrics.isEmpty {
                                metricsGrid(detail.metrics)
                            }
                            if !detail.notes.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(detail.notes, id: \.self) { note in
                                        Text(note).font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(RoundedRectangle(cornerRadius: 16).fill(DSColor.surfaceVariant.opacity(0.6)))
                            }
                            ForEach(detail.sections) { section in
                                detailSection(section)
                            }
                        }
                        if !raw.isEmpty {
                            DisclosureGroup("Teknik yanıt") {
                                Text(raw)
                                    .font(.system(size: 9, design: .monospaced))
                                    .foregroundStyle(DSColor.muted)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .font(.caption)
                            .foregroundStyle(DSColor.muted)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(target.kind == .charges ? "Şarj ayrıntısı" : "Yolculuk ayrıntısı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Kapat")
                }
            }
            .task { await load() }
        }
    }

    private func detailHeader(_ detail: ExperienceDetail) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(detail.dateText.isEmpty ? "Tarih belirtilmemiş" : detail.dateText)
                .font(ToggTheme.text(.headline, weight: .bold)).foregroundStyle(.white)
            if !detail.subtitle.isEmpty {
                Text(detail.subtitle)
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .dsCard()
    }

    private func metricsGrid(_ metrics: [ExperienceMetric]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(metrics) { metric in
                VStack(alignment: .leading, spacing: 3) {
                    Text(metric.label)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                    Text(metric.value)
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.65)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.surfaceVariant))
            }
        }
    }

    private func detailSection(_ section: ExperienceDetailSection) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(section.title)
                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
            ForEach(section.metrics) { metric in
                HStack(spacing: 6) {
                    Text(metric.label)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    Spacer(minLength: 6)
                    Text(metric.value)
                        .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
                }
            }
        }
        .padding(16)
        .dsCard()
    }

    @MainActor
    private func load() async {
        generation += 1
        let token = generation
        busy = true
        error = nil
        defer { if token == generation { busy = false } }
        do {
            let data = try await api.driveExperience(
                vin: vin, kind: target.kind.detailKind, id: target.detailID
            )
            guard token == generation else { return }
            raw = String(decoding: data, as: UTF8.self)
            guard let parsed = ExperienceFormat.detail(from: data, kind: target.kind,
                                                      pricePerKWh: pricePerKWh) else {
                error = "Kayıt ayrıntısı beklenen biçimde değil."
                return
            }
            detail = parsed
        } catch {
            guard token == generation else { return }
            self.error = error.localizedDescription
        }
    }
}

/// Paylaşım sayfası için dosya kimliği.
struct ExperienceExportFile: Identifiable {
    let id = UUID()
    let url: URL
}
