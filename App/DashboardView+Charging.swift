import SwiftUI

extension DashboardView {

    // MARK: - Şarj

    var chargingCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(ToggTheme.green.opacity(0.2)).frame(width: 38, height: 38)
                    Image(systemName: "bolt.car.fill").foregroundStyle(ToggTheme.green)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Trugo Akıllı Şarj Yönetimi")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text(chargingLabel == "—" ? "Şarj durumu bilinmiyor" : chargingLabel)
                        .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
                }
                Spacer()
            }

            Text("Şarj başlatma/durdurma ve limit değiştirme araca bağlı değil. Enerji/ücret tahmini aşağıdaki hesaplayıcıdadır.")
                .font(.caption2).foregroundStyle(ToggTheme.muted)
        }
        .padding(20)
        .dsCard()
    }

    var chargingOverviewLink: some View {
        Button { vm.tab = .energy } label: {
            HStack(spacing: 12) {
                Image(systemName: "bolt.car.fill")
                    .font(ToggTheme.text(.headline))
                    .foregroundStyle(ToggTheme.green)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Şarj ve istasyonlar")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Durum: \(chargingLabel) · tahmin ve geçmiş")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(ToggTheme.muted)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(ToggTheme.text(.caption, weight: .bold))
                    .foregroundStyle(ToggTheme.muted)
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
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(ToggTheme.blue.opacity(0.18)).frame(width: 38, height: 38)
                        Image(systemName: "bolt.badge.clock")
                            .foregroundStyle(ToggTheme.blue)
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Canlı şarj gözlemi")
                            .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                        Text(live?.charging == true ? "Ölçüm sürüyor" : "Şarj oturumu bekleniyor")
                            .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
                    }
                    Spacer()
                }

                if let live, live.charging {
                    VStack(spacing: 8) {
                        liveRow("Doluluk", vm.telemetry?.batteryPercent.map { "%\(TurkishFormat.decimal($0, digits: 1))" } ?? "—")
                        if let target = model.chargingTarget {
                            liveRow("Hedefe kalan (%\(target))",
                                    ChargingTargetPolicy.remaining(target: target, percent: vm.telemetry?.batteryPercent)
                                        .map { "%\(TurkishFormat.integer($0))" } ?? "—")
                        }
                        liveRow("Menzil", vm.telemetry?.rangeKM.map { "\(TurkishFormat.integer($0)) km" } ?? "—")
                        liveRow("Geçen süre", live.startedAt.map { liveElapsedText(since: $0, now: now) }
                                                  ?? "— (uygulama kapalıydı)")
                        liveRow("Gözlemlenen hız", live.percentPerMinute.map { "%\(TurkishFormat.decimal($0, digits: 2))/dk" }
                                                    ?? "ölçülüyor…")
                        liveRow("Kalan süre", liveRemainingText(live: live, now: now))
                        liveRow("Tahmini bitiş", liveFinishText(live: live, now: now))
                    }
                    .accessibilityElement(children: .combine)
                } else if let last = live?.lastSession {
                    Text("Son oturum: \(TurkishFormat.date(Date(timeIntervalSince1970: last.startedAt), format: "dd.MM HH:mm")) – \(TurkishFormat.date(Date(timeIntervalSince1970: last.endedAt), format: "HH:mm")) · \(liveDurationText(last.endedAt - last.startedAt))")
                        .font(ToggTheme.text(.body)).foregroundStyle(.white)
                } else {
                    Text("Şarj sırasında bu kart süre ve tahmini bitişi izler.")
                        .font(ToggTheme.text(.body)).foregroundStyle(ToggTheme.muted)
                }

                Text("Enerji (kWh/kW) telemetrisi gelmediği için gösterilmez; hız ve bitiş, gözlemlenen yüzde değişiminden hesaplanır. Geçen süre yalnız uygulama açıkken ölçülür.")
                    .font(.caption2).foregroundStyle(ToggTheme.muted)
            }
            .padding(20)
            .dsCard()
            .id("liveChargingCard")
        }
    }

    /// Şarj hedefi seçimi. Uygulama araca durdurma komutu göndermez;
    /// hedef aşılınca yerel bildirim üretir (oturum başına bir kez).
    var chargingTargetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(ToggTheme.blue.opacity(0.18)).frame(width: 38, height: 38)
                    Image(systemName: "target")
                        .foregroundStyle(ToggTheme.blue)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Şarj hedefi")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text(model.chargingTarget.map { "Hedef %\($0)" } ?? "Kapalı")
                        .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
                }
                Spacer()
            }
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
                .font(.caption2).foregroundStyle(ToggTheme.muted)
        }
        .padding(20)
        .dsCard()
        .id("chargingTargetCard")
    }

    /// Şarj geçmişi: tamamlanmış oturumların listesi. Enerji telemetrisi
    /// olmadığı için yalnız süre, yüzde değişimi ve gözlemlenen hız gösterilir.
    var chargingHistoryCard: some View {
        let entries = model.chargingHistory.suffix(8).reversed()
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(ToggTheme.teal.opacity(0.18)).frame(width: 38, height: 38)
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(ToggTheme.teal)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Şarj geçmişi")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text("\(model.chargingHistory.count) oturum kayıtlı")
                        .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
                }
                Spacer()
            }

            if model.chargingHistory.isEmpty {
                Text("Tamamlanan ilk oturum burada listelenir; şarj sırasında canlı gözlem üstteki kartta izlenir.")
                    .font(ToggTheme.text(.body)).foregroundStyle(ToggTheme.muted)
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(entries), id: \.startedAt) { entry in
                        HStack(alignment: .firstTextBaseline) {
                            Text(chargingHistoryDate(entry))
                                .font(ToggTheme.text(.body)).foregroundStyle(.white)
                            Spacer()
                            Text(chargingHistoryValues(entry))
                                .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
                                .multilineTextAlignment(.trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }

            Text("Enerji (kWh) telemetrisi gelmediği için yalnız süre, yüzde değişimi ve gözlemlenen hız gösterilir; ölçülemeyen değer — olur. Oturumlar yalnız uygulama açıkken ölçülür.")
                .font(.caption2).foregroundStyle(ToggTheme.muted)
        }
        .padding(20)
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
            Text(title).font(ToggTheme.text(.body)).foregroundStyle(ToggTheme.muted)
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
                    Circle().fill(ToggTheme.blue.opacity(0.18)).frame(width: 38, height: 38)
                    Image(systemName: "function").foregroundStyle(ToggTheme.blue)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Şarj Hesaplama")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Text("Kapasite ve fiyat varsayımdır")
                        .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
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
                assumptionRow(title: "Birim fiyat", value: $chargePricePerKWh,
                              range: 0...100, step: 0.1, unit: "₺/kWh")
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Tahmini enerji").font(ToggTheme.text(.body)).foregroundStyle(ToggTheme.muted)
                    Spacer()
                    Text(chargeEstimate.energyText)
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white).monospacedDigit()
                        .accessibilityIdentifier("calculator.energy")
                }
                HStack {
                    Text("Tahmini ücret").font(ToggTheme.text(.body)).foregroundStyle(ToggTheme.muted)
                    Spacer()
                    Text(chargeEstimate.costText)
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(ToggTheme.teal).monospacedDigit()
                        .accessibilityIdentifier("calculator.cost")
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(ToggTheme.surfaceVariant))

            Text("Kapasite ve fiyat varsayımdır; şarj kayıpları hesaba katılmaz. Araçta şarj başlatmaz.")
                .font(.caption2).foregroundStyle(ToggTheme.muted)
        }
        .padding(20)
        .dsCard()
        .id("chargingCalculator")
    }

    func percentRow(title: String, value: Binding<Double>,
                            range: ClosedRange<Double>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(ToggTheme.muted)
                Spacer()
                Text("%\(Int(value.wrappedValue.rounded()))")
                    .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(ToggTheme.teal).monospacedDigit()
            }
            Slider(value: value, in: range, step: 1)
                .tint(ToggTheme.teal)
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
        }
    }

    func assumptionRow(title: String, value: Binding<Double>,
                               range: ClosedRange<Double>, step: Double, unit: String) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(ToggTheme.text(.caption)).foregroundStyle(ToggTheme.muted)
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
        .background(RoundedRectangle(cornerRadius: 12).fill(ToggTheme.surfaceVariant))
    }

    var trugoStations: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "bolt.car.fill")
                    .foregroundStyle(ToggTheme.teal)
                    .accessibilityHidden(true)
                Text("En Yakın Trugo Şarj İstasyonları")
                    .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
            }
            VStack(spacing: 8) {
                Image(systemName: "mappin.and.ellipse")
                    .font(ToggTheme.text(.display)).foregroundStyle(ToggTheme.teal)
                Text("Yakındaki istasyonları gör")
                    .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                Text("Apple Maps üzerinden Trugo ve elektrikli araç şarj noktalarını haritada bul.")
                    .font(.caption).foregroundStyle(ToggTheme.muted).multilineTextAlignment(.center)
                Button { showStations = true } label: {
                    Label("Haritayı aç", systemImage: "map.fill")
                        .font(ToggTheme.text(.caption, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 16).frame(height: 38)
                        .background(Capsule().fill(ToggTheme.teal))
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
