import SwiftUI

extension DriveExperienceView {
    // MARK: - Başlık

    var titleCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(DSColor.accent.opacity(0.2)).frame(width: 40, height: 40)
                Image(systemName: "chart.xyaxis.line")
                    .font(ToggTheme.text(.headline)).foregroundStyle(DSColor.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Seyahatname")
                    .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                Text(vehicle.title + " • " + (vehicle.plate.isEmpty ? vehicle.vin : vehicle.plate))
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(16)
        .dsCard()
    }

    func errorBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.negative)
            Text(text).font(.footnote).foregroundStyle(DSColor.negative)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.negative.opacity(0.08)))
    }

    // MARK: - Özet

    func summaryView(_ dashboard: ExperienceDashboard) -> some View {
        VStack(spacing: 12) {
            if dashboard.sections.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(dashboard.sections) { section in
                            Button {
                                selectedSummaryID = section.id
                            } label: {
                                Text(section.title)
                                    .font(ToggTheme.text(.caption, weight: .semibold))
                                    .foregroundStyle(selectedSummaryID == section.id ? .black : .white)
                                    .padding(.horizontal, 12)
                                    .frame(height: 32)
                                    .background(
                                        Capsule().fill(selectedSummaryID == section.id
                                                       ? DSColor.accent : DSColor.surfaceVariant)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let section = selectedSection(in: dashboard) {
                summarySectionCard(section)
            }

            if !dashboard.comparisons.isEmpty {
                comparisonCard(dashboard.comparisons)
            }

            if dashboard.lastJourney != nil || dashboard.lastCharge != nil {
                highlightsRow(dashboard)
            }
        }
    }

    private func selectedSection(in dashboard: ExperienceDashboard) -> ExperienceSummarySection? {
        if let selectedSummaryID,
           let section = dashboard.sections.first(where: { $0.id == selectedSummaryID }) {
            return section
        }
        return dashboard.sections.first
    }

    private func summarySectionCard(_ section: ExperienceSummarySection) -> some View {
        let hero = hero(for: section)
        let stats = summaryStats(section, heroLabel: hero?.label)
        let extras = summaryExtras(section, heroLabel: hero?.label, stats: stats)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(section.title)
                    .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(DSColor.muted)
                Spacer()
                if let score = section.economyScore {
                    Text("Verim \(ExperienceFormat.whole(score))/100")
                        .font(ToggTheme.text(.micro, weight: .semibold))
                        .foregroundStyle(DSColor.accent)
                }
            }

            if let hero {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(hero.value)
                            .font(ToggTheme.text(.display, weight: .bold))
                            .foregroundStyle(.white)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text(hero.unit)
                            .font(ToggTheme.text(.body, weight: .semibold))
                            .foregroundStyle(DSColor.muted)
                    }
                    Text(hero.label)
                        .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                }
            }

            if !stats.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(stats) { metric in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(metric.label)
                                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                                .lineLimit(1)
                            Text(metric.value)
                                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
                                .lineLimit(1).minimumScaleFactor(0.65)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            if !extras.isEmpty {
                Divider().overlay(DSColor.outline.opacity(0.5))
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(extras) { metric in
                        HStack(spacing: 6) {
                            Text(metric.label)
                                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(metric.value)
                                .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                }
            }

            let notes = summaryNotes(section)
            if !notes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(notes, id: \.0) { item in
                        HStack(alignment: .top, spacing: 4) {
                            Text(item.0 + ":").font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                            Text(item.1).font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(.white)
                        }
                    }
                }
            }
        }
        .padding(18)
        .dsCard()
    }

    private func hero(for section: ExperienceSummarySection) -> (value: String, unit: String, label: String)? {
        if let distance = section.distanceKM {
            return (ExperienceFormat.oneDecimal(distance), "km", "Mesafe")
        }
        if let added = section.addedEnergyKWh {
            return (ExperienceFormat.oneDecimal(added), "kWh", "Eklenen enerji")
        }
        if let count = section.journeyCount {
            return (ExperienceFormat.whole(count), "yolculuk", "Yolculuk")
        }
        if let count = section.chargeCount {
            return (ExperienceFormat.whole(count), "şarj", "Şarj")
        }
        if let energy = section.totalConsumptionKWh {
            return (ExperienceFormat.oneDecimal(energy), "kWh", "Tüketim")
        }
        return nil
    }

    private func summaryStats(_ section: ExperienceSummarySection, heroLabel: String?) -> [ExperienceMetric] {
        var result: [ExperienceMetric] = []
        func add(_ label: String, _ value: String?) {
            guard label != heroLabel, let value, result.count < 3,
                  !result.contains(where: { $0.label == label }) else { return }
            result.append(ExperienceMetric(label: label, value: value))
        }
        add("Mesafe", ExperienceFormat.distance(section.distanceKM))
        add("Yolculuk", section.journeyCount.map { ExperienceFormat.whole($0) })
        add("Süre", ExperienceFormat.duration(minutes: section.durationMinutes))
        add("Ort. tüketim", ExperienceFormat.consumption(section.averageConsumption))
        add("Tüketim", ExperienceFormat.energy(section.totalConsumptionKWh))
        add("Ort. hız", section.averageSpeedKMH.map { "\(ExperienceFormat.oneDecimal($0)) km/sa" })
        add("Şarj", section.chargeCount.map { ExperienceFormat.whole($0) })
        add("Eklenen enerji", ExperienceFormat.energy(section.addedEnergyKWh))
        return result
    }

    private func summaryExtras(_ section: ExperienceSummarySection, heroLabel: String?, stats: [ExperienceMetric]) -> [ExperienceMetric] {
        let used = Set(stats.map(\.label) + [heroLabel].compactMap { $0 })
        var result: [ExperienceMetric] = []
        func add(_ label: String, _ value: String?) {
            guard !used.contains(label), let value, result.count < 6,
                  !result.contains(where: { $0.label == label }) else { return }
            result.append(ExperienceMetric(label: label, value: value))
        }
        add("Mesafe", ExperienceFormat.distance(section.distanceKM))
        add("Yolculuk", section.journeyCount.map { ExperienceFormat.whole($0) })
        add("Süre", ExperienceFormat.duration(minutes: section.durationMinutes))
        add("Ort. tüketim", ExperienceFormat.consumption(section.averageConsumption))
        add("Tüketim", ExperienceFormat.energy(section.totalConsumptionKWh))
        add("Ort. hız", section.averageSpeedKMH.map { "\(ExperienceFormat.oneDecimal($0)) km/sa" })
        add("Şarj", section.chargeCount.map { ExperienceFormat.whole($0) })
        add("Eklenen enerji", ExperienceFormat.energy(section.addedEnergyKWh))
        return result
    }

    private func summaryNotes(_ section: ExperienceSummarySection) -> [(String, String)] {
        var result: [(String, String)] = []
        if let value = section.preferredMode { result.append(("Tercih edilen sürüş modu", value)) }
        if let value = section.airCondition { result.append(("Klima kullanımı", value)) }
        if let value = section.chargingType { result.append(("Şarj türü", value)) }
        return result
    }

    private func comparisonCard(_ comparisons: [ExperienceComparison]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Toplulukla karşılaştırma")
                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white)
            ForEach(comparisons) { comparison in
                let maximum = max(comparison.you ?? 0, comparison.community ?? 0, 1)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(comparison.label)
                            .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(.white)
                        Spacer()
                        Text(comparison.unit)
                            .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    }
                    comparisonRow("Sen", value: comparison.you, unit: comparison.unit,
                                  maximum: maximum, color: DSColor.accent)
                    comparisonRow("Topluluk", value: comparison.community, unit: comparison.unit,
                                  maximum: maximum, color: DSColor.muted)
                    if comparison.id == "avg_consumption_per_100km",
                       let you = comparison.you, let community = comparison.community, community > 0 {
                        let difference = abs(you - community) / community * 100
                        let text = you < community ? "daha düşük tüketim"
                            : (you > community ? "daha yüksek tüketim" : "aynı tüketim")
                        let amount = difference < 1 ? "<1" : ExperienceFormat.whole(difference)
                        Text("\(amount)% \(text)")
                            .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                    }
                }
            }
        }
        .padding(18)
        .dsCard()
    }

    private func comparisonRow(_ title: String, value: Double?, unit: String,
                               maximum: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                Spacer()
                Text(comparisonValue(value, unit: unit))
                    .font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(.white)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(DSColor.outline.opacity(0.35))
                    Capsule().fill(color)
                        .frame(width: geometry.size.width * (value.map { min(1, max(0, $0 / maximum)) } ?? 0))
                }
            }
            .frame(height: 6)
        }
    }

    private func comparisonValue(_ value: Double?, unit: String) -> String {
        guard let value else { return "Veri yok" }
        if unit == "adet" { return ExperienceFormat.whole(value) }
        return ExperienceFormat.oneDecimal(value)
    }

    private func highlightsRow(_ dashboard: ExperienceDashboard) -> some View {
        HStack(spacing: 10) {
            if let journey = dashboard.lastJourney { highlightCard(journey) }
            if let charge = dashboard.lastCharge { highlightCard(charge) }
        }
    }

    private func highlightCard(_ highlight: ExperienceHighlight) -> some View {
        Button {
            if let detailID = highlight.detailID {
                detailTarget = ExperienceDetailTarget(kind: highlight.kind, detailID: detailID)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(highlight.title)
                        .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(.white)
                    Spacer()
                    if highlight.detailID != nil {
                        Image(systemName: "chevron.right")
                            .font(ToggTheme.text(.micro, weight: .bold)).foregroundStyle(DSColor.muted)
                    }
                }
                if !highlight.dateText.isEmpty {
                    Text(highlight.dateText)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                }
                if !highlight.detailText.isEmpty {
                    Text(highlight.detailText)
                        .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(DSColor.accent)
                        .lineLimit(1).minimumScaleFactor(0.7)
                } else {
                    Text("Ayrıntı için dokun")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .dsCard()
        }
        .buttonStyle(.plain)
        .disabled(highlight.detailID == nil)
    }
}
