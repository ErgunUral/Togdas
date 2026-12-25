import SwiftUI
import WatchKit
import AVFoundation
import UserNotifications

@MainActor
private enum WatchCommandVoice {
    private static let synthesizer = AVSpeechSynthesizer()

    static func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        synthesizer.stopSpeaking(at: .immediate)

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = AVSpeechSynthesisVoice(language: "tr-TR")
        utterance.rate = 0.47
        synthesizer.speak(utterance)
    }
}

@main
struct ToqdasWatchApp: App {
    @StateObject private var link = WatchLink()
    /// Kurumsal vurgu — iPhone paletiyle aynı (0x00D2C8).
    private let accent = WatchTheme.accent

    var body: some Scene {
        WindowGroup {
            WatchGarageView(link: link)
                .environment(\.locale, Locale(identifier: "tr_TR"))
                .tint(accent)
        }
    }
}

struct WatchGarageView: View {
    @ObservedObject var link: WatchLink
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pendingCommand: String?
    @State private var showCommandConfirmation = false
    @State private var pendingAutomation: WatchProximityAutomationAction?
    @State private var lastRecovering: Bool?
    @State private var previousReady: Bool?
    @State private var previousLocked: Bool?
    @State private var lastSnapshotStamp: TimeInterval?
    @State private var toneTestNote: String?
    @State private var notificationAllowed: Bool?
    @State private var showSoundSettings = false
    @State private var showWatchFace = false
    @State private var showSecondaryDetails = false
    @State private var showSiriHelp = false
    @State private var showCalibrationGuide = false
    @State private var lastCommandAction: String?
    @State private var commandInFlight = false
    @State private var activeCommandID: UUID?
    @State private var pendingClimateTemperature: Double?
    @State private var showClimateTemperaturePicker = false
    /// Kapalıyken "Klima aç" karosu: seçici açılır, seçilen dereceyle klima açılır.
    @State private var climateOpenPending = false
    @ObservedObject private var siriInbox = WatchSiriCommandInbox.shared
    private let watchPoster = SystemNotificationPoster()

    private var snapshot: WatchSnapshot? { link.snapshot }

    private func telemetryAge(at now: Date) -> TimeInterval? {
        guard let snapshot, let age = snapshot.telemetryAge else { return nil }
        // Saat/telefon saat sapmasında küçük negatif fark veri geldiği an
        // oluşur; "süre bilinmiyor" yazmak yerine 0'a kelepçelenir.
        let elapsed = max(0, now.timeIntervalSince1970 - snapshot.updatedAt)
        return age + elapsed
    }

    private func telemetryFresh(at now: Date) -> Bool {
        guard let age = telemetryAge(at: now) else { return false }
        return age < 15
    }

    private func canCommand(at now: Date) -> Bool {
        // iPhone uygulaması arka plandayken `reachable` false olur; istek
        // tek kez kuyruklu kanala bırakıldığı için düğme kapatılmaz.
        snapshot?.ready == true && snapshot?.vin.isEmpty == false
            && telemetryFresh(at: now) && snapshot?.locked != nil
    }

    /// Gösterim tazeliği: komut eşiği (15 sn) ile karıştırılmamalıdır.
    /// İmzalı telemetri ~30 sn aralıklı gelir; 15–45 sn arası normal dönem
    /// arasıdır ve "eski" değil "bekleniyor" der (sağlıklı bağlantıda
    /// flap yapmaz). 45 sn üstü gerçekten bayat sayılır.
    private func displayStale(at now: Date) -> Bool {
        guard let age = telemetryAge(at: now) else { return true }
        return age >= 45
    }

    private func lockText(at now: Date) -> String {
        if displayStale(at: now) { return "Kilit verisi eski" }
        if !telemetryFresh(at: now) { return "Kilit durumu bekleniyor" }
        switch snapshot?.locked {
        case true: return "Kilitli"
        case false: return "Kilit açık"
        default: return "Kilit bilinmiyor"
        }
    }

    private func lockSymbol(at now: Date) -> String {
        guard !displayStale(at: now) else { return "questionmark.circle" }
        switch snapshot?.locked {
        case true: return "lock.fill"
        case false: return "lock.open.fill"
        default: return "questionmark.circle"
        }
    }

    private func lockColor(at now: Date) -> Color {
        // U2 ton sözlüğü: karar Core'da (LockVisual), renk saat paletinden.
        let tone = LockVisual.tone(locked: snapshot?.locked, isStale: !telemetryFresh(at: now))
        switch tone {
        case .positive: return WatchTheme.positive
        case .warning: return WatchTheme.warning
        case .negative: return WatchTheme.negative
        case .neutral: return WatchTheme.muted
        }
    }

    private func connectionText(at now: Date) -> String {
        if snapshot == nil { return "iPhone’dan veri bekleniyor" }
        if snapshot?.recovering == true { return "iPhone bağlantıyı yeniden kuruyor…" }
        // reachable yalnız iPhone uygulaması ön plandayken true olur
        // (platform davranışı); arka plan normaldir, alarm değil.
        if !link.reachable {
            return "iPhone uygulaması arka planda · son veri \(dataAgeText(at: now))"
        }
        if snapshot?.ready != true { return "Dijital anahtar hazır değil" }
        if telemetryFresh(at: now) { return "Telemetri güncel" }
        if let age = telemetryAge(at: now), age < 45 {
            return "İmzalı telemetri bekleniyor (\(Int(age)) sn önce)"
        }
        return "İmzalı telemetri eski (\(dataAgeText(at: now)))"
    }

    private func dataAgeText(at now: Date) -> String {
        guard let age = telemetryAge(at: now) else { return "süre bilinmiyor" }
        if age < 60 { return "\(Int(age)) sn önce" }
        if age < 3600 { return "\(Int(age / 60)) dk önce" }
        return "\(Int(age / 3600)) sa önce"
    }

    private var apiReceivedText: String? {
        guard let receivedAt = snapshot?.cloudReceivedAt else { return nil }
        let date = Date(timeIntervalSince1970: receivedAt)
        return "API alındı: \(date.formatted(date: .omitted, time: .shortened))"
    }

    private func needsRefresh(at now: Date) -> Bool {
        snapshot != nil && !telemetryFresh(at: now) && link.reachable
    }

    var body: some View {
        // Telemetri ve komut sonuçları gözlemci üzerinden anında yenilenir;
        // zamanlayıcı yalnızca veri yaşını güncel tutar.
        TimelineView(.periodic(from: .now, by: 10)) { timeline in
            let now = timeline.date
            ScrollView {
                VStack(spacing: WatchTheme.lg) {
                    heroCard(at: now)

                    if snapshot == nil || snapshot?.recovering == true {
                        WatchConnectionRecoveryCard(
                            isRecovering: snapshot?.recovering == true,
                            onRefresh: { link.requestRefresh() }
                        )
                    }

                    watchFaceButton

                    sectionHeader("Araç Komutları", systemImage: "lock.shield")
                    commandSection(at: now)

                    if commandInFlight || link.lastResult != nil {
                        let result = link.lastResult
                        WatchCommandStatusBanner(
                            isPending: commandInFlight,
                            isSuccessful: result?.status == "forwarded" || result?.status == "acknowledged",
                            message: commandInFlight
                                ? "iPhone üzerinden araç servisine iletiliyor."
                                : (result?.message ?? "Komut sonucu bekleniyor."),
                            tint: commandInFlight
                                ? WatchTheme.accent
                                : commandResultTint(result?.status)
                        )
                    }

                    automationSection

                    sectionHeader("Araç Verisi", systemImage: "gauge.with.needle")
                    if isCharging {
                        infoCard(title: "Şarj", systemImage: "battery.100percent.bolt") {
                            Text(chargingLine(at: now))
                                .font(WatchTheme.fontDetail)
                                .foregroundStyle(WatchTheme.muted)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    metricGrid(at: now)

                    if showSecondaryDetails {
                        VStack(alignment: .leading, spacing: WatchTheme.lg) {
                        if snapshot?.maintenanceTitle != nil || snapshot?.maintenanceDueKM != nil
                            || snapshot?.tireMinPSI != nil {
                            sectionHeader("Araç Sağlığı", systemImage: "cross.case")
                            WatchVehicleHealthSection(
                                maintenanceTitle: snapshot?.maintenanceTitle,
                                maintenanceDueKM: snapshot?.maintenanceDueKM,
                                odometerKM: snapshot?.odometerKM,
                                tireMinPSI: snapshot?.tireMinPSI,
                                tireMinPosition: snapshot?.tireMinPosition,
                                tireMinSeverity: snapshot?.tireMinSeverity
                            )
                        }

                        sectionHeader("Bağlantı", systemImage: "antenna.radiowaves.left.and.right")
                        statusBand(at: now)

                        // Bağlantı sağlığı kartı (BleSessionQualitySummary özeti).
                        if snapshot?.sessionQualityText != nil || snapshot?.lastSeenText != nil {
                            infoCard(title: "Bağlantı sağlığı",
                                     systemImage: "antenna.radiowaves.left.and.right") {
                                if let qualityText = snapshot?.sessionQualityText {
                                    Text(qualityText)
                                        .font(WatchTheme.fontDetail)
                                        .foregroundStyle(WatchTheme.muted)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                if let lastSeen = snapshot?.lastSeenText {
                                    Text(lastSeen)
                                        .font(WatchTheme.fontDetail)
                                        .foregroundStyle(WatchTheme.muted)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                if let apiReceivedText {
                                    Text(apiReceivedText)
                                        .font(WatchTheme.fontDetail)
                                        .foregroundStyle(WatchTheme.muted)
                                        .multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }

                        // Son komut + durum tek panelde birleştirildi.
                        VStack(alignment: .leading, spacing: WatchTheme.xs) {
                            HStack(spacing: WatchTheme.sm) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(WatchTheme.fontDetail)
                                    .foregroundStyle(WatchTheme.muted)
                                    .accessibilityHidden(true)
                                Text("Son komut / Durum")
                                    .font(WatchTheme.fontSection)
                                    .foregroundStyle(WatchTheme.primary)
                            }
                            if let lastCommand = snapshot?.lastCommandText {
                                Text(lastCommand)
                                    .font(WatchTheme.fontDetail)
                                    .foregroundStyle(WatchTheme.muted)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            Text(!link.reachable
                                ? "iPhone arka planda; komut iletilir ama sonuç birkaç saniye gecikebilir."
                                : (link.lastResult?.message ?? "İstek iPhone üzerinden iletilir. Kilit onayı araç telemetrisinden gelir."))
                                .font(WatchTheme.fontDetail)
                                .foregroundStyle(WatchTheme.muted)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(WatchTheme.md)
                        .background(
                            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                                .fill(WatchTheme.surfaceVariant)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
                        )
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Son komut ve durum")

                        soundSettingsSection

                        Text("Bagaj ve cam komutları iPhone üzerinden iletilir; klima sonucu araç durumundan doğrulanır.")
                            .font(WatchTheme.fontDetail)
                            .foregroundStyle(WatchTheme.muted)
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .move(edge: .top).combined(with: .opacity)
                        )
                    }

                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            showSecondaryDetails.toggle()
                        }
                    } label: {
                        Label(
                            showSecondaryDetails ? "Detayları gizle" : "Araç detayları",
                            systemImage: showSecondaryDetails ? "chevron.up" : "chevron.down"
                        )
                        .font(WatchTheme.fontCaptionSemibold)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(WatchTheme.accent)
                    .accessibilityLabel(showSecondaryDetails ? "Araç detaylarını gizle" : "Araç detaylarını göster")
                    .accessibilityHint("Sağlık, bağlantı, otomasyon ve ses ayarlarını açar.")
                }
                .padding(.horizontal, WatchTheme.sm)
                .padding(.bottom, WatchTheme.lg)
            }
            .background(WatchTheme.background.ignoresSafeArea())
        }
        .onReceive(siriInbox.$pendingAction.compactMap { $0 }) { action in
            // Siri/Kısayol niyeti komutu doğrudan göndermez: mevcut onay
            // diyaloğunu açar. Tüketim bir sonraki döngüde yapılır; view
            // güncellemesi sırasında yayıncı değiştirilmez.
            DispatchQueue.main.async {
                siriInbox.consume()
                guard action == "lock" || action == "unlock" else { return }
                pendingCommand = action
                showCommandConfirmation = true
            }
        }
        .confirmationDialog("Yakınlık otomasyonu",
                            isPresented: Binding(
                                get: { pendingAutomation != nil },
                                set: { if !$0 { pendingAutomation = nil } }),
                            titleVisibility: .visible) {
            Button(pendingAutomation == .enable ? "Aç" : "Kapat") {
                if let automation = pendingAutomation {
                    link.request(automation.action, vin: snapshot?.vin ?? "")
                }
                pendingAutomation = nil
            }
            Button("Vazgeç", role: .cancel) { pendingAutomation = nil }
        } message: {
            Text(pendingAutomation?.confirmationText ?? "")
        }
        .confirmationDialog("Klima derecesi", isPresented: $showClimateTemperaturePicker,
                            titleVisibility: .visible) {
            ForEach(ClimateTargetScale.values, id: \.self) { temperature in
                Button("\(temperature)°C") {
                    pendingClimateTemperature = Double(temperature)
                    if climateOpenPending {
                        climateOpenPending = false
                        pendingCommand = "climateOn"
                        request("climateOn")
                    } else {
                        pendingCommand = "climateSet"
                        showCommandConfirmation = true
                    }
                }
            }
            Button("Vazgeç", role: .cancel) { climateOpenPending = false }
        } message: {
            Text("Saatten seçilen hedef derece klima açıkken uygulanır.")
        }
        .confirmationDialog("Araç komutu gönderilsin mi?", isPresented: $showCommandConfirmation,
                            titleVisibility: .visible) {
            Button(confirmationTitle, role: .destructive) {
                if let pendingCommand { request(pendingCommand) }
            }
            Button("Vazgeç", role: .cancel) { pendingCommand = nil }
        } message: {
            Text(commandConfirmationMessage)
        }
        .alert("Siri ile Toqdas", isPresented: $showSiriHelp) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Siri'ye “Arabamı kilitle”, “Arabamı aç” veya “Toqdas'a sor” diyebilirsin. Araç komutları Watch'ta onaylanır; sonuç telemetriyle doğrulanır.")
        }
        .alert("Yakınlık kalibrasyonu", isPresented: $showCalibrationGuide) {
            Button("Veriyi yenile") {
                link.requestRefresh()
            }
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("iPhone’da Toqdas’ı açın → Ayarlar → Dijital anahtar ve otomasyon → Yakınlık kalibrasyonu. Önce araçtan uzakta ‘Uzak ölçümü’, sonra araca yakınken ‘Yakın ölçümü’ tamamlayın. Watch bu ölçümleri yalnızca görüntüler; araç anahtarı taşımaz.")
        }
        .onChange(of: link.lastResult?.id) { _, _ in
            guard let result = link.lastResult else { return }
            commandInFlight = false
            activeCommandID = nil
            speakCommandResult(result)
            // Ses/haptik `announce` içinde; tanınmayan durumlarda eski haptik.
            if !announceCommandResult(result) {
                Self.playHaptic(for: result)
            }
        }
        .onChange(of: link.snapshot?.updatedAt) { _, _ in
            checkChargingTargetOnWatch()
            announceConnectionIfNeeded()
            announceLockChangeIfNeeded()
        }
        .onChange(of: link.snapshot?.recovering) { _, _ in
            confirmRecoveryIfNeeded()
        }
        .onAppear {
            lastRecovering = link.snapshot?.recovering
        }
        .onAppear {
            // Bildirim izni açılışta istenir: arka plan sesi ilk olay anında
            // değil, kullanıcı izni gördüğünde garantiye alınır.
            NotificationPoster.requestAuthorization(using: watchPoster)
            refreshNotificationPermission()
            refreshIfStale()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                link.requestRefresh()
                refreshIfStale()
            }
        }
        .onChange(of: link.reachable) { _, reachable in
            if reachable { refreshIfStale() }
        }
        // W6 canlı akış: uygulama ekrandayken iPhone'dan düzenli veri istenir
        // (saatten gelen mesaj arka plandaki iPhone uygulamasını uyandırır).
        // Ekran kapanınca/arka planda görev iptal olur; pil harcanmaz.
        .task(id: scenePhase == .active) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(WatchLiveSyncPolicy.pollInterval * 1_000_000_000))
                guard !Task.isCancelled, scenePhase == .active else { return }
                link.requestLiveRefresh()
            }
        }
        // Kadran sistem modalı olarak DEĞİL, tam ekran katman olarak
        // gösterilir: `fullScreenCover` watchOS'ta kendi X (kapat) düğmesini
        // çiziyordu. Katmanda kapatma yalnız kadrana dokunarak yapılır.
        .overlay {
            if showWatchFace {
                ToqdasWatchFaceView(snapshot: snapshot) {
                    showWatchFace = false
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Toq Kadran açık. Çıkmak için dokunun.")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(named: "Kapat") { showWatchFace = false }
            }
        }
    }

    /// Bağlantı duyurusu: araç verisi READY olduğunda saatte haptik + ses.
    ///
    /// Ses iki kanaldan gelir, çünkü ikisi farklı durumlarda duyulur:
    /// - **Ön planda** (kullanıcı saate bakıyor): `WatchChime` doğrudan ton
    ///   çalar. watchOS kendi uygulamasının bildirimini ön planda sessiz
    ///   işler; "gerçekten bağlandı" geri bildirimi böyle duyulur.
    /// - **Arka planda**: yerel bildirim (izin verildiyse) sesli teslim edilir.
    ///
    /// Duyuru hem READY'ye geçişte hem de saat ilk açıldığında veri taze ise
    /// yapılır: kullanıcı saati açtığında "bağlı mı" sorusunun yanıtı sessiz
    /// kalmasın. 90 sn sönümleme tekrarı önler; VIN yok.
    private func announceConnectionIfNeeded() {
        let ready = link.snapshot?.ready == true
        let stamp = link.snapshot?.updatedAt
        // Veri akışı kesilip geri geldiyse (60 sn boşluk) bu da "bağlandı"dır:
        // kullanıcı saati açtığında veri sessizce akmaya başlamasın.
        let resumed = stamp != nil && lastSnapshotStamp != nil
            && (stamp! - lastSnapshotStamp!) >= 60
        lastSnapshotStamp = stamp
        defer { previousReady = ready }
        if resumed, ready {
            announce(.resumed)
            return
        }
        if let previous = previousReady {
            guard !previous, ready else { return }
        } else {
            // İlk gözlem: yalnız taze veri "gerçekten bağlı" sayılır; cache'ten
            // gelen eski READY sessizce duyurulmaz (tazelik `announce` içinde).
            guard ready else { return }
        }
        announce(.connected)
    }

    /// Ses + haptik + (arka planda) yerel bildirim.
    ///
    /// Karar `WatchSoundPolicy`de: kullanıcı ayarı, imzalı veri tazeliği ve
    /// sönümleme orada uygulanır; burada yalnız platform işi (ton/bildirim)
    /// yapılır ve sonuç saat tanısına tek satır yazılır. Ses kararı hiçbir
    /// zaman "araç hazır/başarılı" iddiası üretmez.
    private func announce(_ event: WatchSoundPolicy.Event, now: Date = Date()) {
        let toggle = WatchSoundPolicy.toggle(for: event)
        let enabled = WatchSoundSettings.isEnabled(toggle)
        let key = WatchSoundPolicy.dampingKey(for: event)
        let last = UserDefaults.standard.double(forKey: key)
        let since = last > 0 ? now.timeIntervalSince1970 - last : nil
        let decision = WatchSoundPolicy.decision(
            event: event,
            enabled: enabled,
            fresh: telemetryFresh(at: now),
            foreground: scenePhase == .active,
            sinceLast: since)
        switch decision {
        case .suppressed(let reason):
            WatchDiagnostics.log("ses · \(event.rawValue) · \(reason)")
        case .announce(let channel):
            UserDefaults.standard.set(now.timeIntervalSince1970, forKey: key)
            WKInterfaceDevice.current().play(Self.haptic(for: event))
            switch channel {
            case .chime(let tone):
                let played = WatchChime.play(tone)
                WatchDiagnostics.log("ses · \(event.rawValue) · ton "
                                     + (played ? "çalındı" : "çalınamadı (ses oturumu)"))
            case .notification(let count):
                postNotifications(for: event, count: count)
                WatchDiagnostics.log("ses · \(event.rawValue) · \(count) bildirim")
            case .none:
                break
            }
        }
    }

    /// Komut sonucu sesi. "forwarded" yalnız **iletildi** demektir (araç
    /// yanıtı bekleniyor) → metin "Komut iletildi"; ack uygulandı anlamına
    /// gelmez. "unavailable"/"rejected" dürüstçe "tamamlanmadı" der.
    @discardableResult
    private func announceCommandResult(_ result: WatchCommandResult) -> Bool {
        switch result.status {
        case "forwarded", "acknowledged":
            announce(.commandForwarded)
            return true
        case "unavailable", "rejected", "expired":
            announce(.commandFailed)
            return true
        default:
            return false
        }
    }

    private static func haptic(for event: WatchSoundPolicy.Event) -> WKHapticType {
        switch event {
        case .connected, .resumed: return .success
        case .locked: return .success
        case .unlocked: return .notification
        case .commandForwarded: return .success
        case .commandFailed: return .failure
        }
    }

    /// Arka plan bildirimi. watchOS özel bildirim sesi desteklemediği için
    /// kilit açılması **çift** bildirimle ayrılır (0,5 sn arayla).
    private func postNotifications(for event: WatchSoundPolicy.Event, count: Int) {
        NotificationPoster.requestAuthorization(using: watchPoster)
        let draft = NotificationPoster.Draft(
            identifier: UUID().uuidString,
            title: WatchSoundPolicy.title(for: event),
            body: WatchSoundPolicy.body(for: event),
            timeSensitive: false,
            sound: true)
        NotificationPoster.post(draft, using: watchPoster)
        if count > 1 {
            NotificationPoster.post(draft, using: watchPoster, delay: 0.5)
        }
    }

    /// Kilit geçişi duyurusu. Ön planda **ton** (kilit = tek ton, açık =
    /// çift ton), arka planda **bildirim sayısı** (kilit 1, açık 2) —
    /// watchOS özel bildirim sesi desteklemediği için ayrım böyle kurulur.
    ///
    /// Tazelik kapısı burada değil `WatchSoundPolicy.decision` içinde:
    /// imzalı veri eskiyse duyuru yapılmaz ("kilitlendi" iddiası üretilmez),
    /// sessiz kalır ve tanıya "imzalı veri eski" yazılır. Metinler telemetri
    /// kilit durumunu anlatır; kapının fiziksel açılması ayrı bir iddiadır.
    private func announceLockChangeIfNeeded() {
        let locked = link.snapshot?.locked
        defer { previousLocked = locked }
        guard let previous = previousLocked, let locked, previous != locked else { return }
        announce(locked ? .locked : .unlocked)
    }

    /// Şarj durumu satırı: yüzde, kullanıcı hedefi ve hedefe kalan.
    /// Eksik değer yazılmaz (0 uydurulmaz). Veri bayatsa "şarj sürüyor"
    /// iddiası kurulmaz; yaş etiketiyle gösterilir.
    private func chargingLine(at now: Date) -> String {
        guard let snapshot else { return "Şarj durumu bekleniyor" }
        var parts: [String] = []
        if let percent = snapshot.batteryPercent {
            parts.append("%\(Int(percent.rounded()))")
        }
        if let target = snapshot.chargingTargetPercent, let percent = snapshot.batteryPercent {
            let remaining = max(0, target - Int(percent.rounded()))
            parts.append("hedef %\(target) · kalan %\(remaining)")
        }
        let detail = parts.isEmpty ? "" : " · \(parts.joined(separator: " · "))"
        if displayStale(at: now) {
            return "Şarj durumu eski (\(dataAgeText(at: now)))\(detail)"
        }
        return "Şarj sürüyor\(detail)"
    }

    /// Saat tarafı hedef gözcüsü: hedefe ulaşıldığında saatte yerel
    /// bildirim + haptik. Oturum başına bir kez: dedupe anahtarı oturum
    /// başlangıcını içerir, VIN içermez. Eksik yüzde asla "ulaşıldı"
    /// üretmez (Core politikasıyla aynı taban).
    private func checkChargingTargetOnWatch() {
        guard let snapshot else { return }
        guard snapshot.chargingActive == true,
              let target = snapshot.chargingTargetPercent,
              let startedAt = snapshot.chargingStartedAt,
              let percent = snapshot.batteryPercent,
              ChargingTargetPolicy.reached(target: target, percent: percent) else { return }
        let key = "toqdas.chargingtarget.watch.\(Int(startedAt)).\(target)"
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: key) == false else { return }
        defaults.set(true, forKey: key)
        WKInterfaceDevice.current().play(.notification)
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: UUID().uuidString,
                title: "Şarj hedefi (%\(target)) aşıldı",
                body: "Akü %\(Int(percent.rounded())). Araç şarjı uygulamadan durdurmaz.",
                timeSensitive: false),
            using: watchPoster
        )
    }

    /// Sessiz kurtarma bittiğinde tek onay haptiği: "yeniden kuruyor"
    /// durumundan READY'ye geçiş kullanıcıya sessizce bildirilir.
    private func confirmRecoveryIfNeeded() {
        let recovering = link.snapshot?.recovering ?? false
        if lastRecovering == true, recovering == false, link.snapshot?.ready == true {
            WKInterfaceDevice.current().play(.success)
        }
        lastRecovering = recovering
    }

    /// Saat açıldığında veri 15 saniyeden eskiyse iPhone'dan tazeleme ister
    /// (W6; önceden 30 sn). Kullanıcı "Veriyi yenile" düğmesini aramaz;
    /// istek yalnız telefon erişilebilirse gider (kuyruk yok).
    private func refreshIfStale() {
        guard link.reachable else { return }
        guard WatchSnapshot.isStale(updatedAt: snapshot?.updatedAt,
                                    after: WatchLiveSyncPolicy.staleRefreshThreshold) else { return }
        link.requestRefresh()
    }

    /// Yakınlık otomasyonu anahtarı: araç komutu göndermez; iPhone'a
    /// uygulama içi geçiş isteği iletir. Durum snapshot'tan gelir.
    private var automationSection: some View {
        let state = snapshot?.proximityEnabled
        let calibrationReady = snapshot?.proximityCalibrated == true
        let stateText = state == true
            ? (calibrationReady ? "Hazır" : "Kalibrasyon gerekli")
            : (state == false ? "Kapalı" : "—")
        let canToggle = link.reachable && snapshot?.vin.isEmpty == false
            && pendingAutomation == nil && !stateIsLoading
        return VStack(alignment: .leading, spacing: WatchTheme.sm) {
            HStack(spacing: WatchTheme.xs) {
                Image(systemName: "location.north.circle")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.accent)
                    .accessibilityHidden(true)
                Text("Yakınlık otomasyonu")
                    .font(WatchTheme.fontSection)
                    .foregroundStyle(WatchTheme.primary)
                Spacer(minLength: WatchTheme.xs)
                Text(stateText)
                    .font(WatchTheme.fontMicro)
                    .foregroundStyle(
                        state == true
                            ? (calibrationReady ? WatchTheme.positive : WatchTheme.warning)
                            : WatchTheme.muted
                    )
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 0.22),
                        value: stateText
                    )
            }
            if state == true && !calibrationReady {
                Text("Önce iPhone’da yakın ve uzak ölçümlerini tamamlayın. Watch yalnızca bu güvenli akışı etkinleştirir.")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    showCalibrationGuide = true
                } label: {
                    Label("Kalibrasyon yolunu göster", systemImage: "iphone.and.arrow.forward")
                        .font(WatchTheme.fontCaption)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .tint(WatchTheme.warning)
                .accessibilityLabel("iPhone kalibrasyon yolunu göster")
                .accessibilityHint("iPhone’da Ayarlar, Dijital anahtar ve otomasyon, Yakınlık kalibrasyonu yolunu açıklar.")
            }
            HStack(spacing: WatchTheme.md) {
                Button {
                    pendingAutomation = .enable
                } label: {
                    Label("Aç", systemImage: "location.north.circle")
                        .font(WatchTheme.fontCaption)
                }
                .disabled(!canToggle || state == true)
                .accessibilityLabel("Yakınlık otomasyonunu aç")
                .accessibilityHint("iPhone üzerindeki güvenli yakınlık akışını etkinleştirir; Watch araç anahtarı taşımaz.")
                Button {
                    pendingAutomation = .disable
                } label: {
                    Label("Kapat", systemImage: "location.slash")
                        .font(WatchTheme.fontCaption)
                }
                .disabled(!canToggle || state == false)
                .accessibilityLabel("Yakınlık otomasyonunu kapat")
                .accessibilityHint("iPhone üzerindeki yakınlık akışını devre dışı bırakır.")
            }
            .buttonStyle(.bordered)
            if !link.reachable {
                Text("Watch araçla doğrudan konuşmaz; güvenli Bluetooth işlemi iPhone üzerinden yürür.")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(WatchTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
    }

    /// Uygulama anahtarı, araç komutlarının READY/telemetri şartına
    /// tabi değildir; yalnız iPhone erişimi yeterlidir.
    private var stateIsLoading: Bool { false }

    /// Komut yanıtına göre dokunsal geri bildirim. "forwarded" başarının
    /// kanıtı değildir; onay telemetriden gelir, bu nedenle bildirim/hata
    /// tipi kullanılır ve kesin onay tıklaması çalınmaz.
    // MARK: - Görsel bileşenler (EPIC-WUI-01)

    /// Bölüm başlığı: mikro, büyük harf, accent ikon — kart grupları arasında
    /// görsel hiyerarşi kurar. VoiceOver'da başlık olarak duyurulur.
    private func sectionHeader(_ title: String, systemImage: String) -> some View {
        HStack(spacing: WatchTheme.xs) {
            Image(systemName: systemImage)
                .font(WatchTheme.fontLabel)
                .foregroundStyle(WatchTheme.accent)
                .frame(width: 24, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: WatchTheme.xs, style: .continuous)
                        .fill(WatchTheme.accent.opacity(0.14))
                )
                .accessibilityHidden(true)
            Text(title)
                .font(WatchTheme.fontLabel)
                .foregroundStyle(WatchTheme.muted)
                .textCase(.uppercase)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, WatchTheme.xs)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Toq Kadran girişi: birincil, accent dolgulu, yüksek kontrastlı buton.
    private var watchFaceButton: some View {
        Button {
            showWatchFace = true
        } label: {
            HStack(spacing: WatchTheme.xs) {
                Image(systemName: "circle.hexagongrid.fill")
                    .accessibilityHidden(true)
                Text("Toq Kadran")
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(WatchTheme.fontLabel)
                    .accessibilityHidden(true)
            }
            .font(WatchTheme.fontCaptionSemibold)
            .foregroundStyle(WatchTheme.background)
            .padding(.horizontal, WatchTheme.md)
            .frame(maxWidth: .infinity, minHeight: WatchTheme.primaryButtonHeight)
            .background(
                RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                    .fill(WatchTheme.accent)
            )
            .contentShape(RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous))
        }
        .buttonStyle(WatchTileButtonStyle())
        .accessibilityLabel("Toq Kadran'ı aç")
        .accessibilityHint("Tam ekran araç kadranını gösterir.")
    }

    private func heroCard(at now: Date) -> some View {
        WatchHeroCard(
            vehicleName: snapshot?.vehicleName ?? "Toqdas",
            lockText: lockText(at: now),
            lockIcon: lockSymbol(at: now),
            lockColor: lockColor(at: now),
            connectionText: connectionText(at: now),
            isStale: displayStale(at: now),
            telemetryFresh: telemetryFresh(at: now),
            hasSnapshot: snapshot != nil,
            detailLine: detailLine,
            ready: canCommand(at: now),
            canRefresh: needsRefresh(at: now),
            onRefresh: { link.requestRefresh() }
        )
    }

    private func statusBand(at now: Date) -> some View {
        VStack(alignment: .leading, spacing: WatchTheme.sm) {
            statusRow(
                title: "Araç verisi",
                value: vehicleDataStatusText(at: now),
                color: vehicleDataStatusColor(at: now),
                systemImage: vehicleDataStatusIcon(at: now)
            )
            statusRow(
                title: "iPhone",
                value: phoneConnectivityText(at: now),
                color: phoneConnectivityColor(at: now),
                systemImage: phoneConnectivityIcon(at: now)
            )
            statusRow(
                title: "Son güncelleme",
                value: lastUpdateDiagnosticText(at: now),
                color: WatchTheme.muted,
                systemImage: "clock.arrow.circlepath"
            )
        }
        .padding(WatchTheme.md)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [WatchTheme.surfaceVariant, WatchTheme.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
        .accessibilityElement(children: .contain)
    }

    private func statusRow(title: String, value: String, color: Color, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: WatchTheme.sm) {
            Image(systemName: systemImage)
                .font(WatchTheme.fontDetail)
                .foregroundStyle(color)
                .frame(width: WatchTheme.iconMedium)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: WatchTheme.xxs) {
                Text(title)
                    .font(WatchTheme.fontSection)
                    .foregroundStyle(WatchTheme.muted)
                Text(value)
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    private func vehicleDataStatusText(at now: Date) -> String {
        if snapshot == nil { return "Veri bekleniyor" }
        if snapshot?.recovering == true { return "Yeniden bağlanıyor" }
        if displayStale(at: now) { return "Eski (\(dataAgeText(at: now)))" }
        if !telemetryFresh(at: now) { return "Bekleniyor (\(dataAgeText(at: now)))" }
        if snapshot?.ready == true { return "Güncel ve hazır" }
        return "Güncel, anahtar hazır değil"
    }

    private func vehicleDataStatusColor(at now: Date) -> Color {
        if snapshot == nil || displayStale(at: now) { return WatchTheme.warning }
        if snapshot?.recovering == true { return WatchTheme.warning }
        if telemetryFresh(at: now), snapshot?.ready == true { return WatchTheme.positive }
        return WatchTheme.warning
    }

    private func vehicleDataStatusIcon(at now: Date) -> String {
        if snapshot == nil { return "clock" }
        if snapshot?.recovering == true { return "arrow.triangle.2.circlepath" }
        if displayStale(at: now) { return "exclamationmark.triangle.fill" }
        if telemetryFresh(at: now), snapshot?.ready == true { return "checkmark.circle.fill" }
        return "clock.badge.exclamationmark"
    }

    private func phoneConnectivityText(at now: Date) -> String {
        // W6 göstergesi: "Canlı · 3 sn" / "iPhone uygulaması uykuda · son veri 2 dk".
        // Yaş = iPhone'un veriyi gönderdiği andan beri (araç telemetrisi yaşı değil).
        let age = snapshot.map { now.timeIntervalSince1970 - $0.updatedAt }
        return WatchLiveSyncPolicy.linkStatusText(reachable: link.reachable, age: age)
    }

    private func phoneConnectivityColor(at now: Date) -> Color {
        if link.reachable { return WatchTheme.positive }
        // Reachable olmaması normal arka plan durumu olabilir; veri tazeyse alarm verme.
        if snapshot != nil, !displayStale(at: now) { return WatchTheme.muted }
        return WatchTheme.warning
    }

    private func phoneConnectivityIcon(at now: Date) -> String {
        if link.reachable { return "iphone.radiowaves.left.and.right" }
        if snapshot != nil, !displayStale(at: now) { return "iphone" }
        return "iphone.slash"
    }

    private func lastUpdateDiagnosticText(at now: Date) -> String {
        var parts: [String] = []
        if telemetryAge(at: now) != nil {
            parts.append("veri \(dataAgeText(at: now))")
        } else if snapshot != nil {
            parts.append("veri yaşı bilinmiyor")
        } else {
            parts.append("veri yok")
        }
        if let last = WatchDiagnostics.events().last {
            let elapsed = max(0, now.timeIntervalSince1970 - last.at)
            let ageText: String
            if elapsed < 60 { ageText = "\(Int(elapsed)) sn önce" }
            else if elapsed < 3600 { ageText = "\(Int(elapsed / 60)) dk önce" }
            else { ageText = "\(Int(elapsed / 3600)) sa önce" }
            parts.append("olay: \(last.message) (\(ageText))")
        }
        return parts.joined(separator: " · ")
    }

    private func metricGrid(at now: Date) -> some View {
        WatchMetricGrid(
            batteryText: batteryText,
            batteryIcon: batteryIcon,
            batteryTint: isCharging ? WatchTheme.positive : nil,
            rangeText: rangeText,
            temperatureText: temperatureText,
            trunkText: telemetryFresh(at: now) ? trunkText : "Bagaj —",
            trunkTint: telemetryFresh(at: now) && snapshot?.trunkAjar == true ? WatchTheme.warning : nil,
            auxBatteryText: auxBatteryText,
            auxTint: auxTint,
            odometerText: odometerText,
            lastSeenText: snapshot?.lastSeenText,
            sessionQualityText: snapshot?.sessionQualityText
        )
    }

    /// Komutlar küçük ekranlarda iki sütunlu, kolay dokunulur karolar halinde gösterilir.
    private func commandSection(at now: Date) -> some View {
        let enabled = canCommand(at: now) && !commandInFlight
        let climateEnabled = link.reachable && snapshot?.vin.isEmpty == false && !commandInFlight
        return VStack(alignment: .leading, spacing: WatchTheme.sm) {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: WatchTheme.sm),
                    GridItem(.flexible(), spacing: WatchTheme.sm)
                ],
                spacing: WatchTheme.sm
            ) {
                commandButton("Kilitle", systemImage: "lock.fill", action: "lock",
                              tint: WatchTheme.negative, enabled: enabled)
                commandButton("Aç", systemImage: "lock.open.fill", action: "unlock",
                              tint: WatchTheme.positive, enabled: enabled)
                commandButton(trunkCommandTitle, systemImage: "car.side", action: trunkAction,
                              tint: WatchTheme.accent, enabled: enabled)
                if snapshot?.climateOn == true {
                    commandButton(climateCommandTitle, systemImage: "snowflake", action: climateAction,
                                  tint: WatchTheme.info, enabled: climateEnabled,
                                  hint: "Komut iPhone üzerinden Togg uzaktan kontrol servisine gönderilir; araç durumu ile doğrulanır.")
                } else {
                    commandButton("Klima aç", systemImage: "snowflake", action: "climateOn",
                                  tint: WatchTheme.info, enabled: climateEnabled,
                                  hint: "Önce derece seçilir; klima seçilen dereceyle açılır.",
                                  onTap: {
                                      climateOpenPending = true
                                      showClimateTemperaturePicker = true
                                  })
                }
                commandButton("Cam aç", systemImage: "rectangle.topthird.inset.filled", action: "windowsOpen",
                              tint: WatchTheme.warning, enabled: enabled)
                commandButton("Cam kapat", systemImage: "rectangle.bottomthird.inset.filled", action: "windowsClose",
                              tint: WatchTheme.warning, enabled: enabled)
            }

            if let availability = commandAvailabilityText(at: now) {
                Label(availability, systemImage: "info.circle")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Komut durumu: \(availability)")
            }

            Button {
                showSiriHelp = true
            } label: {
                Label("Siri'den yardım al", systemImage: "waveform.and.mic")
                    .font(WatchTheme.fontDetail)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(WatchTheme.accent)
            .accessibilityHint("Siri ile Toqdas komutlarını nasıl kullanacağını açıklar.")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Araç komutları")
    }

    private func climateTemperatureMenu(enabled: Bool) -> some View {
        Button {
            showClimateTemperaturePicker = true
        } label: {
            VStack(spacing: WatchTheme.xs) {
                Image(systemName: "thermometer.medium")
                    .font(WatchTheme.fontTitle2)
                    .accessibilityHidden(true)
                Text("Klima °C")
                    .font(WatchTheme.fontSection)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(enabled ? WatchTheme.info : WatchTheme.muted)
            .frame(maxWidth: .infinity, minHeight: WatchTheme.commandTileHeight)
            .padding(.horizontal, WatchTheme.xxs)
            .background(
                RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                    .fill(WatchTheme.surfaceVariant)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                    .stroke(enabled ? WatchTheme.info.opacity(0.28) : WatchTheme.outlineSubtle, lineWidth: 0.75)
            )
            .opacity(enabled ? 1 : 0.55)
        }
        .buttonStyle(WatchTileButtonStyle())
        .frame(maxWidth: .infinity)
        .disabled(!enabled)
        .accessibilityLabel("Klima derecesini değiştir")
        .accessibilityHint("16 ile 30 derece arasında hızlı bir hedef seçer.")
    }

    private func commandResultTint(_ status: String?) -> Color {
        switch status {
        case "rejected", "unavailable", "expired":
            return WatchTheme.negative
        case "forwarded", "acknowledged":
            return WatchTheme.positive
        default:
            return WatchTheme.muted
        }
    }

    private func commandAvailabilityText(at now: Date) -> String? {
        if commandInFlight { return "Komut gönderiliyor; yeni komut için sonucu bekleyin." }
        if snapshot == nil { return "Komutlar için araç verisi bekleniyor." }
        if !link.reachable { return "Kilit ve cam komutları için iPhone bağlantısı gerekli." }
        if snapshot?.recovering == true { return "iPhone yeniden bağlanıyor." }
        if !telemetryFresh(at: now) { return "Kilit ve cam komutları için taze telemetri bekleniyor." }
        if snapshot?.ready != true { return "Dijital anahtar hazır değil." }
        if snapshot?.locked == nil { return "Kilit durumu bilinmiyor." }
        return nil
    }

    private func infoCard<Content: View>(title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: WatchTheme.xs) {
            Label(title, systemImage: systemImage)
                .font(WatchTheme.fontSection)
                .foregroundStyle(WatchTheme.accent)
            content()
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(WatchTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
    }

    // MARK: - Ses ve bildirim ayarları

    /// Üç anahtar + izin durumu + ton denemesi. Tercihler `UserDefaults`ta
    /// (VIN yok); kararlar `WatchSoundPolicy`de olduğu için buradaki
    /// değişiklik bir sonraki olaydan itibaren geçerlidir.
    private var soundSettingsSection: some View {
        VStack(alignment: .leading, spacing: WatchTheme.sm) {
            // watchOS'ta DisclosureGroup yok; aç/kapa düğmesi.
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { showSoundSettings.toggle() }
            } label: {
                HStack(spacing: WatchTheme.xs) {
                    Image(systemName: "speaker.wave.2")
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(WatchTheme.accent)
                    Text("Ses ve bildirimler")
                        .font(WatchTheme.fontSection)
                    Spacer()
                    Image(systemName: showSoundSettings ? "chevron.up" : "chevron.down")
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(WatchTheme.muted)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ses ve bildirim ayarları")
            .accessibilityHint(showSoundSettings ? "Ayarları gizle" : "Ayarları göster")
            .accessibilityValue(showSoundSettings ? "Açık" : "Kapalı")

            if showSoundSettings {
                ForEach(WatchSoundPolicy.Toggle.allCases, id: \.rawValue) { toggle in
                    Toggle(isOn: soundBinding(toggle)) {
                        VStack(alignment: .leading, spacing: WatchTheme.xxs) {
                            Text(toggle.title)
                                .font(WatchTheme.fontSection)
                            Text(toggle.detail)
                                .font(WatchTheme.fontDetail)
                                .foregroundStyle(WatchTheme.muted)
                        }
                    }
                    .font(WatchTheme.fontDetail)
                    .tint(WatchTheme.accent)
                }

                Divider().overlay(WatchTheme.outline)

                Text(notificationPermissionText)
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(notificationAllowed == false ? WatchTheme.warning : WatchTheme.muted)
                    .multilineTextAlignment(.leading)

                Button("Sesi dene") {
                    toneTestNote = WatchChime.play(.connected)
                        ? "Ton çalındı. Duymadıysan: Ayarlar > Ses ve Dokunsal."
                        : "Ton çalınamadı; ses oturumu açılamadı."
                }
                .buttonStyle(.bordered)
                .tint(WatchTheme.accent)
                .font(WatchTheme.fontDetail)

                if let toneTestNote {
                    Text(toneTestNote)
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(WatchTheme.muted)
                }

                Text("Ses yalnız saatin ses düzeyi açıkken duyulur; arka planda "
                     + "kilit açılması iki bip, kilitlenme tek bip.")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
            }
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(WatchTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
    }

    private func soundBinding(_ toggle: WatchSoundPolicy.Toggle) -> Binding<Bool> {
        Binding(
            get: { WatchSoundSettings.isEnabled(toggle) },
            set: { enabled in
                WatchSoundSettings.set(enabled, for: toggle)
                WatchDiagnostics.log("ses ayarı · \(toggle.rawValue) · "
                                     + (enabled ? "açık" : "kapalı"))
            }
        )
    }

    private var notificationPermissionText: String {
        switch notificationAllowed {
        case .none: return "Bildirim izni kontrol ediliyor…"
        case .some(true): return "Arka planda bildirim sesi açık."
        case .some(false): return "Arka planda ses kapalı · Ayarlar > Bildirimler."
        }
    }

    private func refreshNotificationPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
            DispatchQueue.main.async { notificationAllowed = allowed }
        }
    }

    private static func playHaptic(for result: WatchCommandResult) {
        switch result.status {
        case "forwarded":
            WKInterfaceDevice.current().play(.notification)
        case "rejected", "unavailable":
            WKInterfaceDevice.current().play(.failure)
        default:
            break
        }
    }

    private var batteryText: String {
        guard let value = snapshot?.batteryPercent else { return "— %" }
        return "%\(Int(value.rounded()))"
    }

    /// Şarj kararı: telefonun canlı oturum bayrağı (`chargingActive`) esas
    /// alınır; yoksa ham sunucu değeri `ChargingStateClassifier` ile
    /// sınıflandırılır. Ham değer "CHRGMODE_…" biçiminde gelir; birebir
    /// "charging" eşleşmesi hiçbir zaman tutmazdı.
    private var isCharging: Bool {
        snapshot?.chargingActive == true
            || ChargingStateClassifier.isCharging(snapshot?.chargingState)
    }

    private var batteryIcon: String {
        isCharging ? "battery.100percent.bolt" : "battery.100percent"
    }

    private var auxBatteryText: String {
        guard let value = snapshot?.auxiliaryBatteryPercent else { return "12V —" }
        return "12V \(AuxiliaryBatteryPolicy.percentText(value) ?? "—")"
    }

    /// 12 V renk kuralı widget ile aynıdır (`AuxiliaryBatteryPolicy`):
    /// ≤%25 kırmızı, ≤%40 turuncu; eksik veri (nil) renklenmez ("bilgi
    /// yok" ≠ uyarı).
    private var auxTint: Color? {
        guard let assessment = AuxiliaryBatteryPolicy.assess(snapshot?.auxiliaryBatteryPercent) else { return nil }
        return assessment.isCritical ? WatchTheme.negative : WatchTheme.warning
    }

    private var odometerText: String {
        guard let value = snapshot?.odometerKM else { return "— km" }
        return "\(Int(value.rounded()).formatted()) km"
    }

    private var powerText: String? {
        switch snapshot?.powerState {
        case 2: return "Bekleme"
        case 3: return "Aksesuar"
        case 4: return "Hazır"
        default: return nil
        }
    }

    private var detailLine: String? {
        guard let snapshot else { return nil }
        var parts: [String] = []
        if let powerText { parts.append("Güç: \(powerText)") }
        if snapshot.doorCount == 4 {
            parts.append(snapshot.openDoors == 0 ? "Kapılar kapalı" : "\(snapshot.openDoors) kapı açık")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var confirmationTitle: String {
        switch pendingCommand {
        case "unlock": return "Kilidi aç"
        case "trunkOpen": return "Bagajı aç"
        case "trunkClose": return "Bagajı kapat"
        case "climateOn":
            return "\(Int((pendingClimateTemperature ?? 22).rounded()))°C ile klimayı aç"
        case "climateOff": return "Klimayı kapat"
        case "climateSet":
            return "\(Int((pendingClimateTemperature ?? 22).rounded()))°C yap"
        case "windowsOpen": return "Camları aç"
        case "windowsClose": return "Camları kapat"
        default: return "Kilitle"
        }
    }

    private var commandConfirmationMessage: String {
        switch pendingCommand {
        case "climateOn", "climateOff":
            return "Komut Togg uzaktan kontrol servisine gönderilir; sonuç araç durumundan doğrulanır."
        case "climateSet":
            return "Klima hedef derecesi Togg uzaktan kontrol servisine gönderilir; araç durumu tekrar okunur."
        case "windowsOpen":
            return "Yan camlar kademeli açılır. Park hâlinde açık cam bırakmayın."
        case "windowsClose":
            return "Yan camlar kademeli kapanır; tam kapanma araçtan ayrıca doğrulanamaz."
        default:
            return "Komut iPhone üzerinden iletilir. İşlemden önce dijital anahtarın hazır ve imzalı araç durumu güncel olmalı."
        }
    }

    private var trunkCommandTitle: String {
        snapshot?.trunkAjar == true ? "Bagaj kapat" : "Bagaj aç"
    }

    private var trunkAction: String {
        snapshot?.trunkAjar == true ? "trunkClose" : "trunkOpen"
    }

    private var climateCommandTitle: String {
        snapshot?.climateOn == true ? "Klima kapat" : "Klima aç"
    }

    private var climateAction: String {
        snapshot?.climateOn == true ? "climateOff" : "climateOn"
    }

    private var rangeText: String {
        guard let value = snapshot?.rangeKM else { return "— km" }
        return "\(Int(value.rounded())) km"
    }

    private var temperatureText: String {
        guard let value = snapshot?.outsideTemperatureC else { return "—°C" }
        return "\(Int(value.rounded()))°C"
    }

    private var trunkText: String {
        switch snapshot?.trunkAjar {
        case true: return "Bagaj açık"
        case false: return "Bagaj kapalı"
        default: return "Bagaj —"
        }
    }

    private func metric(_ text: String, systemImage: String, tint: Color? = nil) -> some View {
        Label(text, systemImage: systemImage)
            .font(WatchTheme.fontSection)
            .foregroundStyle(tint ?? WatchTheme.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Komut karosu: renkli ikon + etiket, tint'li yüzey ve ince kenarlık.
    /// Taze imzalı telemetri yoksa soluk ve devre dışı görünür.
    private func commandButton(_ title: String, systemImage: String, action: String,
                               tint: Color, enabled: Bool,
                               hint: String = "Komut iPhone üzerinden gönderilir; taze imzalı telemetri gerekir.",
                               onTap: (() -> Void)? = nil) -> some View {
        let activeTint = enabled ? tint : WatchTheme.muted
        return Button {
            if let onTap {
                onTap()
            } else {
                pendingCommand = action
                showCommandConfirmation = true
            }
        } label: {
            VStack(spacing: WatchTheme.xs) {
                Image(systemName: systemImage)
                    .font(WatchTheme.fontTitle2)
                    .accessibilityHidden(true)
                Text(title)
                    .font(WatchTheme.fontSection)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(activeTint)
            .frame(maxWidth: .infinity, minHeight: WatchTheme.commandTileHeight)
            .padding(.horizontal, WatchTheme.xxs)
            .background(
                RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                    .fill(WatchTheme.surfaceVariant)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                    .stroke(enabled ? tint.opacity(0.28) : WatchTheme.outlineSubtle, lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous))
            .opacity(enabled ? 1 : 0.55)
        }
        .buttonStyle(WatchTileButtonStyle())
        .frame(maxWidth: .infinity)
        .disabled(!enabled)
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }

    private func previewButton(_ title: String) -> some View {
        Button(title) {}
            .buttonStyle(.bordered)
            .font(WatchTheme.fontSection)
            .disabled(true)
    }

    private func request(_ action: String) {
        guard let vin = snapshot?.vin, !vin.isEmpty else { return }
        lastCommandAction = action
        commandInFlight = true
        let commandID = UUID()
        activeCommandID = commandID
        speakCommand("\(spokenCommandName(action)) komutu gönderiliyor.")
        let carriesTemperature = action == "climateSet" || action == "climateOn"
        link.request(action, vin: vin, temperature: carriesTemperature ? pendingClimateTemperature : nil)

        // iPhone yanıt vermezse Watch sonsuza kadar kilitli kalmasın.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard activeCommandID == commandID else { return }
            commandInFlight = false
            activeCommandID = nil
        }
    }

    private func spokenCommandName(_ action: String) -> String {
        switch action {
        case "lock": return "Kilitle"
        case "unlock": return "Kilit aç"
        case "trunkOpen": return "Bagaj aç"
        case "trunkClose": return "Bagaj kapat"
        case "climateOn":
            if let temperature = pendingClimateTemperature {
                return "Klima aç \(Int(temperature.rounded())) derece"
            }
            return "Klima aç"
        case "climateOff": return "Klima kapat"
        case "climateSet":
            return "Klima \(Int((pendingClimateTemperature ?? 22).rounded())) derece"
        case "windowsOpen": return "Cam aç"
        case "windowsClose": return "Cam kapat"
        default: return "Araç"
        }
    }

    private func speakCommandResult(_ result: WatchCommandResult) {
        let command = lastCommandAction.map(spokenCommandName) ?? "Araç"
        let status: String
        switch result.status {
        case "forwarded", "acknowledged":
            status = "iletildi"
        case "rejected":
            status = "reddedildi"
        case "unavailable", "expired":
            status = "iletilemedi"
        default:
            status = result.status
        }
        speakCommand("\(command) komutu \(status). \(result.message)")
    }

    private func speakCommand(_ text: String) {
        Task { @MainActor in
            WatchCommandVoice.speak(text)
        }
    }
}


/// Komut karosu ve birincil buton için basma geri bildirimi.
/// Reduce Motion açıkken yalnız opaklık değişir, ölçek uygulanmaz.
private struct WatchTileButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Saatte uygulama içi kısa tonlar (ön plan geri bildirimi).
///
/// Neden gerekli: watchOS, uygulama ön plandayken kendi yerel bildirimini
/// **sessiz** işler; kullanıcı ön planda hiçbir ses duymuyordu (bağlantı ve
/// kilit geçişleri dahil). Tonlar bellek içinde üretilen kısa WAV'lardır
/// (paket varlığı yok, telif yok), `AVAudioPlayer` ile çalınır.
///
/// Kasıtlı sınırlar:
/// - Yalnız ön planda çağrılır; arka planda ayrım bildirim **sayısıyla**.
/// - Çalınamazsa sessiz düşer (çağıran tanıya yazar); haptik zaten verildi.
/// - Oturum çalma bitince kapatılır: saatteki diğer sesler kesilmez ve
///   ses oturumu açık kalmaz (eskiden `setActive(false)` hiç çağrılmıyordu).
enum WatchChime {
    nonisolated(unsafe) private static var player: AVAudioPlayer?

    @discardableResult
    @MainActor
    static func play(_ tone: WatchSoundPolicy.Tone) -> Bool {
        guard let data = toneData(tone) else { return false }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let audio = try AVAudioPlayer(data: data)
            audio.volume = 0.9
            audio.delegate = ChimeDelegate.shared
            audio.play()
            player = audio
            return true
        } catch {
            try? AVAudioSession.sharedInstance().setActive(false)
            return false
        }
    }

    /// Çalma bitince (ya da çözme hatasında) oturumu bırak.
    @MainActor
    fileprivate static func finish() {
        player = nil
        try? AVAudioSession.sharedInstance()
            .setActive(false, options: [.notifyOthersOnDeactivation])
    }

    nonisolated private final class ChimeDelegate: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
        static let shared = ChimeDelegate()

        func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
            Task { @MainActor in WatchChime.finish() }
        }

        func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
            Task { @MainActor in WatchChime.finish() }
        }
    }

    /// Ton sözlüğü: yön ve sonuç farkı frekans dizisiyle kurulur.
    /// Kilit = alçalan, açılma = yükselen çift, komut = tek/inen kısa notalar.
    private static func segments(for tone: WatchSoundPolicy.Tone)
    -> [(frequency: Double, seconds: Double)] {
        switch tone {
        case .connected:
            return [(880, 0.18), (0, 0.05), (1174.66, 0.26)]
        case .lock:
            return [(987.77, 0.14), (0, 0.04), (659.25, 0.20)]
        case .unlock:
            return [(659.25, 0.12), (0, 0.04), (987.77, 0.12), (0, 0.06), (1318.51, 0.16)]
        case .commandOK:
            return [(1046.50, 0.12)]
        case .commandFail:
            return [(392.00, 0.14), (0, 0.04), (329.63, 0.20)]
        }
    }

    /// 16-bit PCM mono WAV (44,1 kHz).
    private static func toneData(_ tone: WatchSoundPolicy.Tone) -> Data? {
        let rate = 44_100
        var samples: [Int16] = []
        for segment in segments(for: tone) {
            let count = Int(segment.seconds * Double(rate))
            guard count > 0 else { continue }
            let attack = max(1, Int(0.01 * Double(rate)))
            let release = max(1, Int(0.02 * Double(rate)))
            for index in 0..<count {
                guard segment.frequency > 0 else {
                    samples.append(0)
                    continue
                }
                let time = Double(index) / Double(rate)
                let envelope = min(1.0, Double(index) / Double(attack))
                    * min(1.0, Double(count - index) / Double(release))
                let value = sin(2 * .pi * segment.frequency * time) * 0.35 * envelope
                samples.append(Int16(max(-1, min(1, value)) * 32_767))
            }
        }
        guard !samples.isEmpty else { return nil }

        var data = Data()
        let byteCount = UInt32(samples.count * 2)
        func append(_ string: String) { data.append(contentsOf: Array(string.utf8)) }
        func append32(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        func append16(_ value: UInt16) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }

        append("RIFF")
        append32(36 + byteCount)
        append("WAVEfmt ")
        append32(16)
        append16(1)                      // PCM
        append16(1)                      // mono
        append32(UInt32(rate))
        append32(UInt32(rate * 2))       // byte rate
        append16(2)                      // block align
        append16(16)                     // bits per sample
        append("data")
        append32(byteCount)
        for sample in samples {
            append16(UInt16(bitPattern: sample))
        }
        return data
    }
}

private struct WatchVehicleHealthSection: View {
    let maintenanceTitle: String?
    let maintenanceDueKM: Double?
    let odometerKM: Double?
    let tireMinPSI: Double?
    let tireMinPosition: String?
    let tireMinSeverity: String?

    var body: some View {
        VStack(spacing: WatchTheme.sm) {
            if maintenanceTitle != nil || maintenanceDueKM != nil {
                healthCard(title: "Bakım", systemImage: "wrench.and.screwdriver") {
                    Text(maintenanceText)
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(maintenanceColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if let tireMinPSI {
                healthCard(title: "Lastik basıncı", systemImage: "circle.dotted") {
                    Text(tireText(tireMinPSI))
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(tireColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Araç sağlığı")
    }

    private var maintenanceText: String {
        let title = maintenanceTitle ?? "Bakım"
        guard let due = maintenanceDueKM else {
            return "\(title) · km bilinmiyor"
        }
        guard let odometerKM else {
            return "\(title) · hedef \(distanceText(due))"
        }

        let remaining = due - odometerKM
        if remaining <= 0 {
            return "\(title) · \(distanceText(abs(remaining))) gecikti"
        }
        return "\(title) · \(distanceText(remaining)) kaldı"
    }

    private var maintenanceColor: Color {
        guard let due = maintenanceDueKM, let odometerKM else {
            return WatchTheme.muted
        }
        return due <= odometerKM ? WatchTheme.negative : WatchTheme.warning
    }

    private var tireColor: Color {
        switch tireMinSeverity?.lowercased() {
        case "critical": return WatchTheme.negative
        case "low": return WatchTheme.warning
        default: return WatchTheme.primary
        }
    }

    private func tireText(_ psi: Double) -> String {
        let position = tireMinPosition ?? "En düşük"
        let value = psi.formatted(.number.precision(.fractionLength(0...1)))
        return "\(position) · \(value) PSI"
    }

    private func distanceText(_ kilometers: Double) -> String {
        Measurement(value: kilometers, unit: UnitLength.kilometers)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    private func healthCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: WatchTheme.xs) {
            Label(title, systemImage: systemImage)
                .font(WatchTheme.fontSection)
                .foregroundStyle(WatchTheme.accent)
            content()
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(WatchTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
    }
}
