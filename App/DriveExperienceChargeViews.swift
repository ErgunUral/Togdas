import SwiftUI

extension DriveExperienceView {
    // MARK: - Elektrik birim fiyatı
    var priceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "bolt.badge.clock")
                    .font(ToggTheme.text(.lead)).foregroundStyle(DSColor.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Elektrik birim fiyatı")
                        .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                    Text("Sunucu gerçek tutarı döndürürse o gösterilir; dönmezse maliyet bu fiyatla tahmin edilir. Fatura değildir.")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                HStack(spacing: 4) {
                    TextField("10", value: $pricePerKWh,
                              format: .number.precision(.fractionLength(0...2)))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(ToggTheme.text(.lead, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 64)
                    Text("₺/kWh")
                        .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(DSColor.surfaceVariant))
        .onChange(of: pricePerKWh) { _, value in
            let clamped = EnergyPricing(pricePerKWh: value).pricePerKWh
            if clamped != value { pricePerKWh = clamped }
            recomputeMetricsFromLastResponse()
        }
    }

    var periodMetricsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Dönem Özeti")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Text(anchorLabel)
                    .font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
                    .lineLimit(1)
            }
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
            if kind == .charges {
                Text("Harcama, dönemin eklenen enerjisi × birim fiyat ile tahmin edilir; servis tutarı varsa kayıt detayında gösterilir.")
                    .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .dsCard()
    }

    /// Seçilen ölçüye göre çubukları dönüştürür; ölçüsü olmayan dönem atlanır.
    private var displayedBars: [ExperienceBar] {
        bars.compactMap { bar in
            guard let value = bar.value(for: chartMetric) else { return nil }
            return ExperienceBar(id: bar.id, label: bar.label, value: value,
                                 unit: chartMetric.unit, values: bar.values)
        }
    }

    func costComparisonCard(_ comparison: ChargeCostComparison) -> some View {
        let difference = comparison.differenceTRY
        let tint = difference > 0 ? DSColor.warning : DSColor.accent
        let percent = comparison.differenceRatio.map { "\(Int((abs($0) * 100).rounded()))%" }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Gerçek / tahmin", systemImage: "equal.circle")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Text("≈ tahmin").font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            }
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Gerçek (sunucu)")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    Text("\(ExperienceFormat.twoDecimals(comparison.actualTRY)) ₺")
                        .font(ToggTheme.text(.title, weight: .bold)).foregroundStyle(DSColor.accent)
                        .monospacedDigit()
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Tahmin (\(ExperienceFormat.oneDecimal(comparison.assumedPricePerKWh)) ₺/kWh)")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    Text("≈ \(ExperienceFormat.twoDecimals(comparison.estimatedTRY)) ₺")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(DSColor.muted)
                        .monospacedDigit()
                }
            }
            HStack(spacing: 6) {
                Text(difference > 0 ? "Gerçek tutar daha yüksek"
                     : (difference < 0 ? "Gerçek tutar daha düşük" : "Tutarlar aynı"))
                Spacer(minLength: 4)
                Text("\(difference >= 0 ? "+" : "−")\(ExperienceFormat.twoDecimals(abs(difference))) ₺\(percent.map { " (%\($0))" } ?? "")")
                    .foregroundStyle(tint)
                    .monospacedDigit()
            }
            .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
            if let unit = comparison.actualPricePerKWh {
                Text("Gerçek birim \(ExperienceFormat.twoDecimals(unit)) ₺/kWh · varsayım \(ExperienceFormat.oneDecimal(comparison.assumedPricePerKWh)) ₺/kWh · \(ExperienceFormat.twoDecimals(comparison.energyKWh)) kWh")
                    .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Tahmin, dönemin enerjisi × seçtiğiniz birim fiyattır; fatura değildir. Gerçek tutar sunucudan gelir ve tahminle değiştirilmez.")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .dsCard()
        .accessibilityElement(children: .combine)
    }

    var chargeTypeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Türlere göre maliyet", systemImage: "bolt.horizontal.circle")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                Spacer()
                if chargeTypesLoading {
                    ProgressView().controlSize(.mini).tint(DSColor.accent)
                }
            }
            if chargeTypeStats.isEmpty {
                Text("Dönemdeki şarjlar taranıyor…")
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity, minHeight: 40)
            } else {
                ForEach(chargeTypeStats) { stat in
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(stat.type)
                                .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
                            Text("\(stat.sessions) seans · \(ExperienceFormat.twoDecimals(stat.energyKWh)) kWh")
                                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                            if let unitCost = stat.averageCostPerKWh,
                               let perSession = stat.averageCostPerSession {
                                Text("\(ExperienceFormat.twoDecimals(unitCost)) ₺/kWh · seans \(ExperienceFormat.twoDecimals(perSession)) ₺")
                                    .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                            }
                        }
                        Spacer(minLength: 4)
                        Text(stat.hasCost
                             ? "\(stat.hasEstimatedCost ? "≈ " : "")\(ExperienceFormat.twoDecimals(stat.costTRY)) ₺"
                             : "—")
                            .font(ToggTheme.text(.body, weight: .bold))
                            .foregroundStyle(stat.hasCost ? DSColor.accent : DSColor.muted)
                            .monospacedDigit()
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.surfaceVariant))
                    .accessibilityElement(children: .combine)
                }
            }
            Text(chargeTypesIncomplete
                 ? "Dönemin tüm kayıtları taranamadı; özet yüklenen şarjlardan. Tutar sunucunun seans toplamıdır."
                 : "Dönemdeki tüm şarj kayıtlarından. Tutar sunucunun seans toplamıdır; eksik tutar varsa birim fiyatla tahmin edilir (≈).")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .dsCard()
    }

    var chartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Dönem grafiği")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Picker("Grafik ölçüsü", selection: $chartMetric) {
                    ForEach(ExperienceChartMetric.available(for: kind)) { metric in
                        Text(metric.title).tag(metric)
                    }
                }
                .pickerStyle(.menu)
                .tint(DSColor.accent)
                .accessibilityLabel("Grafik ölçüsü")
            }
            if displayedBars.isEmpty {
                Text("Bu ölçü için dönem verisi yok.")
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                ExperienceBarChart(bars: displayedBars)
            }
            Text("Her çubuk bir dönemi gösterir; yalnız sunucu değeri bulunan dönemler kullanılır. Ölçü: \(chartMetric.title.lowercased()).")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
        }
        .padding(16)
        .dsCard()
    }

    // MARK: - Kayıtlar

    func recordCard(_ record: ExperienceRecord) -> some View {
        Button {
            if let detailID = record.detailID {
                detailTarget = ExperienceDetailTarget(kind: record.kind, detailID: detailID)
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(record.dateText.isEmpty ? "Tarih belirtilmemiş" : record.dateText)
                        .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    if record.detailID != nil {
                        Image(systemName: "chevron.right")
                            .font(ToggTheme.text(.micro, weight: .bold)).foregroundStyle(DSColor.muted)
                    }
                }
                if !record.subtitle.isEmpty {
                    Text(record.subtitle)
                        .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                        .lineLimit(2)
                }
                if !record.metrics.isEmpty {
                    Divider().overlay(DSColor.outline.opacity(0.5))
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(record.metrics) { field in
                            HStack(spacing: 4) {
                                Text(field.label)
                                    .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(field.value)
                                    .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .dsCard()
        }
        .buttonStyle(.plain)
        .disabled(record.detailID == nil)
    }

    var technicalResponse: some View {
        DisclosureGroup("Teknik yanıt") {
            Text(raw.isEmpty ? rawSummary : raw)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(DSColor.muted)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.caption)
        .foregroundStyle(DSColor.muted)
    }

    // MARK: - Veri
}

// MARK: - Grafik

struct ExperienceBarChart: View {
    let bars: [ExperienceBar]

    private func barValueText(_ bar: ExperienceBar) -> String {
        let number = bar.unit == "adet" ? ExperienceFormat.whole(bar.value) : ExperienceFormat.oneDecimal(bar.value)
        return "\(number) \(bar.unit)"
    }

    var body: some View {
        let maximum = max(bars.map(\.value).max() ?? 0, 1)
        VStack(spacing: 7) {
            ForEach(bars) { bar in
                HStack(spacing: 8) {
                    Text(bar.label.isEmpty ? "—" : bar.label)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        .frame(width: 62, alignment: .leading).lineLimit(1)
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(DSColor.outline.opacity(0.35))
                            Capsule().fill(DSColor.accent)
                                .frame(width: max(2, geometry.size.width * min(1, bar.value / maximum)))
                        }
                    }
                    .frame(height: 7)
                    Text(barValueText(bar))
                        .font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 62, alignment: .trailing).lineLimit(1)
                }
            }
        }
    }
}
