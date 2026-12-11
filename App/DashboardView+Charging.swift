import SwiftUI

extension DashboardView {

    // MARK: - Şarj

    var chargingCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(title: "Trugo şarj", subtitle: chargingLabel == "—" ? "Şarj durumu bilinmiyor" : chargingLabel)
            Text("Şarj başlatma/durdurma ve limit değiştirme araca bağlı değil. Enerji/ücret tahmini aşağıdaki hesaplayıcıdadır.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    var chargingOverviewLink: some View {
        Button { vm.tab = .energy } label: {
            HStack(spacing: 12) {
                Image(systemName: "bolt.car.fill")
                    .font(ToggTheme.text(.headline))
                    .foregroundStyle(DSColor.positive)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Şarj ve istasyonlar")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Durum: \(chargingLabel) · tahmin ve geçmiş")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(ToggTheme.text(.caption, weight: .bold))
                    .foregroundStyle(DSColor.muted)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard()
        }
        .buttonStyle(.plain)
    }

    /// Canlı şarj gözlemi. Dürüst sınırlar: enerji (kWh/kW) telemetride
    /// yok, gösterilmez; hız ve bitiş gözlemlenen yüzde eğiminden hesaplanır;
    /// geçen süre yalnız uygulama açıkken ölçülür. "Kalan süre" ile "tahmini
    /// bitiş" tek tabandan üretilir (resmi uygulamadaki çelişki burada yok).
    var liveChargingCard: some View {
        TimelineView(.periodic(from: .now, by: 5)) { timeline in
            let now = timeline.date
            let live = model.chargingLive
            VStack(alignment: .leading, spacing: DSSpace.sm) {
                SectionHeader(
                    title: "Canlı şarj gözlemi",
                    subtitle: live?.charging == true ? "Ölçüm sürüyor" : "Şarj oturumu bekleniyor"
                )

                if let live, live.charging {
                    HStack(alignment: .top, spacing: DSSpace.md) {
                        GaugeRing(
                            title: "Batarya",
                            valueText: vm.telemetry?.batteryPercent.map { "%\(Int($0.rounded()))" } ?? "—",
                            progress: vm.telemetry?.batteryPercent.map { $0 / 100.0 },
                            tint: DSColor.accent,
                            subtitle: vm.telemetry?.rangeKM.map { "\(Int($0.rounded())) km" } ?? "menzil —"
                        )
                        VStack(spacing: DSSpace.xs) {
                            DataRow(label: "Doluluk", value: vm.telemetry?.batteryPercent.map { "%\(TurkishFormat.decimal($0, digits: 1))" } ?? "—")
                            if let target = model.chargingTarget {
                                DataRow(label: "Hedefe kalan", value: ChargingTargetPolicy.remaining(target: target, percent: vm.telemetry?.batteryPercent)
                                            .map { "%\(TurkishFormat.integer($0))" } ?? "—",
                                        detail: "Hedef %\(target)")
                            }
                            DataRow(label: "Geçen süre", value: live.startedAt.map { liveElapsedText(since: $0, now: now) } ?? "— (uygulama kapalıydı)")
                            DataRow(label: "Hız", value: live.percentPerMinute.map { "%\(TurkishFormat.decimal($0, digits: 2))/dk" } ?? "ölçülüyor…")
                            DataRow(label: "Kalan süre", value: liveRemainingText(live: live, now: now))
                            DataRow(label: "Tahmini bitiş", value: liveFinishText(live: live, now: now))
                        }
                    }
                    .accessibilityElement(children: .combine)
                } else if let last = live?.lastSession {
                    Text("Son oturum: \(TurkishFormat.date(Date(timeIntervalSince1970: last.startedAt), format: "dd.MM HH:mm")) – \(TurkishFormat.date(Date(timeIntervalSince1970: last.endedAt), format: "HH:mm")) · \(liveDurationText(last.endedAt - last.startedAt))")
                        .font(ToggTheme.text(.body))
                        .foregroundStyle(.white)
                } else {
                    Text("Şarj sırasında bu kart süre ve tahmini bitişi izler.")
                        .font(ToggTheme.text(.body))
                        .foregroundStyle(DSColor.muted)
                }

                Text("Enerji (kWh/kW) telemetrisi gelmediği için gösterilmez; hız ve bitiş, gözlemlenen yüzde değişiminden hesaplanır. Geçen süre yalnız uygulama açıkken ölçülür.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(DSSpace.md)
            .dsCard()
            .id("liveChargingCard")
        }
    }

    /// Şarj hedefi seçimi. Uygulama araca durdurma komutu göndermez;
    /// hedef aşılınca yerel bildirim üretir (oturum başına bir kez).
    var chargingTargetCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(
                title: "Şarj hedefi",
                subtitle: model.chargingTarget.map { "Hedef %\($0)" } ?? "Kapalı"
            )
            Picker("Şarj hedefi", selection: Binding(
                get: { model.chargingTarget ?? 0 },
                set: { model.setChargingTarget($0 == 0 ? nil : $0) })) {
                Text("Kapalı").tag(0)
                Text("%50").tag(50)
                Text("%80").tag(80)
                Text("%90").tag(90)
            }
            .pickerStyle(.segmented)
            Text("Araç şarjı uygulamadan durdurulmaz; hedefe ulaşıldığında bildirim alırsın, gerekirse uygulamadan veya şarj ünitesinden durdurursun.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DSSpace.md)
        .dsCard()
        .id("chargingTargetCard")
    }

    /// Şarj geçmişi: tamamlanmış oturumların listesi. Enerji telemetrisi
    /// olmadığı için yalnız süre, yüzde değişimi ve gözlemlenen hız gösterilir.
    var chargingHistoryCard: some View {
        let entries = model.chargingHistory.suffix(8).reversed()
        return VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(
                title: "Şarj geçmişi",
                subtitle: "\(model.chargingHistory.count) oturum kayıtlı"
            )

            if model.chargingHistory.isEmpty {
                Text("Tamamlanan ilk oturum burada listelenir; şarj sırasında canlı gözlem üstteki kartta izlenir.")
                    .font(ToggTheme.text(.body))
                    .foregroundStyle(DSColor.muted)
            } else {
                VStack(spacing: DSSpace.xs) {
                    ForEach(Array(entries), id: \.startedAt) { entry in
                        DataRow(
                            label: chargingHistoryDate(entry),
                            value: chargingHistoryValues(entry)
                        )
                        .accessibilityElement(children: .combine)
                    }
                }
            }

            Text("Enerji (kWh) telemetrisi gelmediği için yalnız süre, yüzde değişimi ve gözlemlenen hız gösterilir; ölçülemeyen değer — olur. Oturumlar yalnız uygulama açıkken ölçülür.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(DSSpace.md)
        .dsCard()
        .id("chargingHistoryCard")
    }

    func chargingHistoryDate(_ entry: ChargingHistoryEntry) -> String {
        let start = Date(timeIntervalSince1970: entry.startedAt)
        let end = Date(timeIntervalSince1970: entry.endedAt)
        return TurkishFormat.date(start, format: "dd.MM HH:mm") + " – "
            + TurkishFormat.date(end, format: "HH:mm")
    }

    func chargingHistoryValues(_ entry: ChargingHistoryEntry) -> String {
        var parts: [String] = [liveDurationText(entry.endedAt - entry.startedAt)]
        if let start = entry.startPercent, let end = entry.endPercent {
            parts.append("%\(TurkishFormat.integer(start)) → %\(TurkishFormat.integer(end))")
        }
        if let rate = entry.ratePerMinute {
            parts.append("%\(TurkishFormat.decimal(rate, digits: 2))/dk")
        }
        return parts.joined(separator: " · ")
    }

    func liveRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(ToggTheme.text(.body)).foregroundStyle(DSColor.muted)
            Spacer()
            Text(value)
                .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    func liveElapsedText(since startedAt: TimeInterval, now: Date) -> String {
        liveDurationText(max(0, now.timeIntervalSince1970 - startedAt))
    }

    func liveDurationText(_ seconds: Double) -> String {
        let total = Int(seconds.rounded())
        if total < 60 { return "\(total) sn" }
        if total < 3600 { return "\(total / 60) dk \(total % 60) sn" }
        return "\(total / 3600) sa \((total % 3600) / 60) dk"
    }

    func liveRemainingMinutes(live: ChargingLiveState, now: Date) -> Double? {
        guard let rate = live.percentPerMinute,
              let percent = vm.telemetry?.batteryPercent else { return nil }
        let remaining = max(0, 100 - percent)
        return remaining / rate * 60
    }

    func liveRemainingText(live: ChargingLiveState, now: Date) -> String {
        guard let seconds = liveRemainingMinutes(live: live, now: now) else { return "—" }
        return liveDurationText(seconds)
    }

    /// Tahmini bitiş, kalan süre ile aynı hızdan üretilir: iki değer asla
    /// çelişmez (aynı taban, iki gösterim).
    func liveFinishText(live: ChargingLiveState, now: Date) -> String {
        guard let seconds = liveRemainingMinutes(live: live, now: now) else { return "—" }
        return TurkishFormat.date(now.addingTimeInterval(seconds), format: "HH:mm")
    }

    var chargingCalculator: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(DSColor.info.opacity(0.18)).frame(width: 38, height: 38)
                    Image(systemName: "function").foregroundStyle(DSColor.info)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Şarj Hesaplama")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text("Kapasite ve fiyat varsayımdır")
                        .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                }
                Spacer()
            }

            percentRow(title: "Başlangıç doluluğu", value: $vm.chargeStartPercent,
                       range: 0...99, identifier: "calculator.startPercent")
            percentRow(title: "Hedef doluluk", value: $vm.chargeTargetPercent,
                       range: 1...100, identifier: "calculator.targetPercent")

            VStack(spacing: 8) {
                assumptionRow(title: "Hesaplama kapasitesi", value: $chargeCapacityKWh,
                              range: 1...200, step: 0.1, unit: "kWh")
                assumptionRow(title: "Birim fiyat (AC)", value: $chargePricePerKWh,
                              range: 0...100, step: 0.1, unit: "₺/kWh")
                assumptionRow(title: "Birim fiyat (DC)", value: $chargePriceDCPerKWh,
                              range: 0...100, step: 0.1, unit: "₺/kWh")
                Button {
                    chargePricePerKWh = ChargingTariff.astor.acPerKWh
                    chargePriceDCPerKWh = ChargingTariff.astor.dcPerKWh
                } label: {
                    Label("Astor tarifesini uygula", systemImage: "bolt.badge.checkmark")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(DSColor.info)
                Text("\(ChargingTariff.astor.summary). Tarife değişebilir; Astor uygulamasından teyit edin. DC fiyatı 0 ise hızlı şarjda da AC fiyatı kullanılır.")
                    .font(.caption2).foregroundStyle(DSColor.muted)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Tahmini enerji").font(ToggTheme.text(.body)).foregroundStyle(DSColor.muted)
                    Spacer()
                    Text(chargeEstimate.energyText)
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white).monospacedDigit()
                        .accessibilityIdentifier("calculator.energy")
                }
                HStack {
                    Text("Tahmini ücret").font(ToggTheme.text(.body)).foregroundStyle(DSColor.muted)
                    Spacer()
                    Text(chargeEstimate.costText)
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(DSColor.accent).monospacedDigit()
                        .accessibilityIdentifier("calculator.cost")
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(DSColor.surfaceVariant))

            Text("Kapasite ve fiyat varsayımdır; şarj kayıpları hesaba katılmaz. Araçta şarj başlatmaz.")
                .font(.caption2).foregroundStyle(DSColor.muted)
        }
        .padding(20)
        .dsCard()
        .id("chargingCalculator")
    }

    func percentRow(title: String, value: Binding<Double>,
                            range: ClosedRange<Double>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(DSColor.muted)
                Spacer()
                Text("%\(Int(value.wrappedValue.rounded()))")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(DSColor.accent).monospacedDigit()
            }
            Slider(value: value, in: range, step: 1)
                .tint(DSColor.accent)
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
        }
    }

    func assumptionRow(title: String, value: Binding<Double>,
                               range: ClosedRange<Double>, step: Double, unit: String) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text("\(ExperienceFormat.oneDecimal(value.wrappedValue)) \(unit)")
                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(.white).monospacedDigit()
                .lineLimit(1)
            Stepper("", value: value, in: range, step: step)
                .labelsHidden()
                .scaleEffect(0.8)
                .accessibilityLabel(title)
        }
        .padding(.horizontal, 12).padding(.vertical, 5)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(DSColor.surfaceVariant))
    }

    var trugoStations: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "bolt.car.fill")
                    .foregroundStyle(DSColor.accent)
                    .accessibilityHidden(true)
                Text("En Yakın Trugo Şarj İstasyonları")
                    .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
            }
            VStack(spacing: 8) {
                Image(systemName: "mappin.and.ellipse")
                    .font(ToggTheme.text(.display)).foregroundStyle(DSColor.accent)
                Text("Yakındaki istasyonları gör")
                    .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                Text("Apple Maps üzerinden Trugo ve elektrikli araç şarj noktalarını haritada bul.")
                    .font(.caption).foregroundStyle(DSColor.muted).multilineTextAlignment(.center)
                Button { showStations = true } label: {
                    Label("Haritayı aç", systemImage: "map.fill")
                        .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 16).frame(height: 38)
                        .background(Capsule().fill(DSColor.accent))
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .dsCard()
        }
    }
}
