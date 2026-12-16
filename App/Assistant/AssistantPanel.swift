// Toqq Asistan sekmesi (Faz 1, salt okunur). Metni AssistantRouter'a verir;
// sorgulara son araç önbelleğinden yanıt verir. Komut göndermez: eylem
// yönlendirmeleri bu sürümde yalnız bilgi amaçlı gösterilir.

import SwiftUI
import UIKit

extension DashboardView {
    var assistantTab: some View {
        // Durum yanıtları sesli asistanla aynı kaynaktan gelir (canlı telemetri);
        // böylece iki yüzey aynı soruya aynı cevabı verir.
        AssistantPanel(vin: vehicle.vin,
                       statusReply: { voiceStatusResponse($0) },
                       commandReply: { voiceCommandResponse($0) },
                       facts: { assistantVehicleFacts() },
                       voice: voice)
    }
}

struct AssistantPanel: View {
    let vin: String
    let statusReply: (VoiceStatusTopic) -> String
    /// Araç komutu: sesli asistanın politika + onay akışından geçer (onay ekranı, Face ID).
    let commandReply: (VoiceCommand) -> String
    /// Araç verisi (detaylı özet ve dil modeli anlatımı için).
    let facts: () -> VehicleFacts
    /// Araç ekranındaki (çalışan) ses örneği; Asistan kendi örneğini kullanmaz.
    @ObservedObject var voice: VoiceAssistant
    @StateObject private var wake = WakeWordListener()
    @Environment(\.scenePhase) private var scenePhase
    /// "Merhaba Toggy" dinleme: varsayılan açık (sesle konuşma). Yalnızca uygulama açıkken çalışır.
    /// Anahtar sürümlüdür; eski kapalı kayıt bu varsayılanı bozmaz.
    @AppStorage("toqq.wake.enabled.v2") private var wakeEnabled = true
    @State private var answer: String?
    /// Son sorulan soru (sesle anlaşılan metin); yanıtın üstünde gösterilir.
    @State private var lastQuestion: String?
    @State private var showTariff = false
    @State private var history = AssistantHistory()
    /// Toggy'nin düşünme durumu: soru alındı, yanıt henüz hazır değil.
    @State private var isThinking = false
    /// Yanıta bağlı Toggy tepkisi; kısa süre sonra kendiliğinden söner.
    @State private var reaction: ToggyReaction?
    /// Öğrenilmiş yanıtlar (yalnızca cihazda). Değişince kaydedilir.
    @State private var learnedAnswers = AssistantLearnedStore.load()
    @State private var showLearned = false
    /// Son konu ve yanıt: takip sorularını ('peki ya', 'tekrar söyle') çözmek için.
    @State private var context = AssistantContext()

    private let router = AssistantRouter()
    /// Web özeti sağlayıcısı. Varsayılan devre dışı: sağlayıcı seçilene kadar dış istek yok.
    private let webSearch: AssistantWebSearching = DisabledWebSearch()

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            primaryCard
            voiceStatusCard
            recentQuestionsCard
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(isPresented: $showTariff) { TariffSettingsView() }
        .sheet(isPresented: $showLearned) { LearnedAnswersSheet(book: $learnedAnswers) }
        .onChange(of: learnedAnswers) { _, book in AssistantLearnedStore.save(book) }
        .onAppear {
            wake.onWake = { remainder in
                wake.stop()
                handleWake(remainder: remainder)
            }
            syncWakeListener()
        }
        .onChange(of: scenePhase) { _, _ in syncWakeListener() }
        .onChange(of: voice.isListening) { _, _ in syncWakeListener() }
        .onChange(of: voice.isSpeaking) { _, _ in syncWakeListener() }
        .onChange(of: isThinking) { _, _ in syncWakeListener() }
        .onDisappear { wake.stop() }
        // Yanıt bittikten sonra dinlemenin geri dönmesini güvenceye alır: koşullar uygunsa
        // ve dinleyici kapalıysa iki saniyede bir yeniden dener (olay kaçarsa da toparlanır).
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            voice.refreshSpeakingState()
            if wakeEnabled, scenePhase == .active, !wake.isListening { syncWakeListener() }
        }
    }

    // MARK: - Kartlar (tasarım B: Toggy · Ses durumu · Son sorular)

    /// Toggy, elle konuşma düğmesi, uyandırma anahtarı ve şarj ayarları.
    private var primaryCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Asistan")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: DSSpace.xxs) {
                ToggyView(mood: ToggyStateMapper.mood(isListening: voice.isListening,
                                                      isThinking: isThinking,
                                                      isSpeaking: voice.isSpeaking),
                          reaction: reaction)
                Text("Toggy")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)

            Text("Sesle sor veya komut ver. Kilit, bagaj ve klima komutları onay ister.")
                .font(.footnote)
                .foregroundStyle(DSColor.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Button(action: toggleDictation) {
                Label(voice.isListening ? "Dinliyorum… (bitirmek için dokun)" : "Elle konuşmak için dokun",
                      systemImage: voice.isListening ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.borderedProminent)
            .tint(DSColor.accent)
            .accessibilityLabel(voice.isListening ? "Dinlemeyi bitir" : "Konuş")
            .accessibilityHint("Sorunu söyle. Konuşman bitince yanıt verilir.")
            .accessibilityValue(voice.isListening ? "Dinleniyor" : "")
            .accessibilityIdentifier("assistant.dictate")

            Toggle("“Merhaba Toggy” ile konuş (uygulama açıkken)", isOn: $wakeEnabled)
                .font(.footnote)
                .accessibilityIdentifier("assistant.wake")
                .onChange(of: wakeEnabled) { _, _ in syncWakeListener() }
            if wakeEnabled {
                Text(wake.isListening ? "“Merhaba Toggy” de, seni dinliyorum." : "Dinleme şu an duraklatıldı.")
                    .font(.footnote)
                    .foregroundStyle(DSColor.muted)
            }

            Button("Şarj ayarları") { showTariff = true }
                .font(.footnote)
                .accessibilityIdentifier("assistant.tariff")
        }
        .padding(DSSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }

    /// Dinleme durumu, ses çubukları, hata mesajları ve son yanıt.
    private var voiceStatusCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Ses durumu")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DSColor.muted)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: DSSpace.md) {
                SoundBars(active: voice.isListening || wake.isListening)
                Text(voiceStatusText)
                    .font(.subheadline.weight(.medium))
                    .accessibilityIdentifier("assistant.status")
                Spacer(minLength: 0)
            }

            if case .failed(let message) = voice.phase {
                Text(message).font(.footnote).foregroundStyle(DSColor.negative)
            } else if case .denied(let message) = voice.phase {
                Text(message).font(.footnote).foregroundStyle(DSColor.negative)
            }

            if let lastQuestion {
                Text("Sen: \(lastQuestion)")
                    .font(.footnote)
                    .foregroundStyle(DSColor.muted)
                    .accessibilityIdentifier("assistant.question")
            }

            if let answer {
                Text(answer)
                    .font(.body)
                    .accessibilityIdentifier("assistant.answer")
                Button {
                    voice.speak(answer)
                } label: {
                    Label("Tekrar dinle", systemImage: "speaker.wave.2.fill")
                }
                .font(.footnote)
                .accessibilityIdentifier("assistant.speak")
            }
        }
        .padding(DSSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }

    /// Son sorular; bir satıra dokunmak yanıtı yeniden okur.
    private var recentQuestionsCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Son sorular")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DSColor.muted)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            if history.items.isEmpty {
                Text("Henüz soru yok. Sorduğun sorular burada görünür.")
                    .font(.footnote)
                    .foregroundStyle(DSColor.muted)
            } else {
                ForEach(history.items) { item in
                    Button {
                        voice.speak(item.answer)
                    } label: {
                        VStack(alignment: .leading, spacing: DSSpace.xxs) {
                            Text(item.question).font(.footnote.weight(.semibold))
                            Text(item.answer).font(.footnote).foregroundStyle(DSColor.muted)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Yanıtı yeniden dinlemek için dokun")
                }
            }

            Button {
                showLearned = true
            } label: {
                Label("Öğrenilen cevaplar (\(learnedAnswers.items.count))", systemImage: "brain")
                    .font(.footnote)
            }
            .accessibilityHint("Toggy'nin öğrendiği cevapları görür, silersin")
        }
        .padding(DSSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
    }

    /// Öğrenilmiş cevapların listesi: tek tek silme ve tümünü temizleme.
    private struct LearnedAnswersSheet: View {
        @Binding var book: AssistantLearnedAnswers
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            NavigationStack {
                List {
                    if book.items.isEmpty {
                        Text("Henüz öğrenilmiş cevap yok. Genel sorulara verilen yanıtlar burada görünür.")
                            .foregroundStyle(DSColor.muted)
                    }
                    ForEach(book.items) { item in
                        VStack(alignment: .leading, spacing: DSSpace.xxs) {
                            Text(item.question).font(.footnote.weight(.semibold))
                            Text(item.answer).font(.footnote).foregroundStyle(DSColor.muted)
                        }
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { book.items[$0].id }
                        ids.forEach { book.remove(id: $0) }
                    }
                }
                .navigationTitle("Öğrenilenler")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { dismiss() }
                    }
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Tümünü sil", role: .destructive) { book.clear() }
                            .disabled(book.items.isEmpty)
                    }
                }
            }
        }
    }

    private var voiceStatusText: String {
        if voice.isListening { return "Dinleniyor…" }
        if isThinking { return "Düşünüyor…" }
        if voice.isSpeaking { return "Yanıt okunuyor…" }
        if wakeEnabled && wake.isListening { return "Ortam sesi dinleniyor…" }
        return wakeEnabled ? "Dinleme duraklatıldı" : "Hazır"
    }

    /// Dinleme sırasında hareket eden dört çubuk. Hareket azaltma açıkken durur.
    private struct SoundBars: View {
        let active: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            TimelineView(.animation(minimumInterval: 0.25, paused: !active || reduceMotion)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                HStack(alignment: .center, spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        let wave = 0.5 + 0.5 * sin(t * 4 + Double(index) * 1.1)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(DSColor.accent)
                            .frame(width: 4, height: active ? 10 + 14 * wave : 8)
                    }
                }
                .frame(height: 32)
            }
            .accessibilityHidden(true)
        }
    }

    /// Mikrofonu açar; konuşma bitince metin otomatik sorulur ve yanıt sesli okunur.
    /// Kullanıcı yazmak zorunda değil. Bu sürümde sorgular salt okunur olduğu için
    /// otomatik gönderim güvenlidir; eylem yolları onay kapısından geçer.
    private func toggleDictation() {
        if voice.isListening {
            voice.stopListening()
            return
        }
        // Toggy dinleyicisi mikrofonu tutuyorsa dikte boş ses alır: önce durdur.
        wake.stop()
        voice.dictationHandler = { text in
            answerQuestion(text)
        }
        voice.begin()
    }

    /// Sorulan soruyu yanıtlar: düşünme, yanıt, geçmiş ve sesli okuma.
    private func answerQuestion(_ text: String) {
        guard !text.isEmpty else {
            answer = "Sesi anlayamadım. Tekrar dene."
            return
        }
        lastQuestion = text
        isThinking = true
        Task { @MainActor in
            // Kısa bir düşünme süresi: Toggy yanıtı hazırlıyormuş gibi görünsün.
            try? await Task.sleep(nanoseconds: 250_000_000)
            let route = AssistantRouter().route(text)
            var reply: String
            var followUpUsed = false
            // Kısa devam cümleleri ("peki ya", "tekrar söyle") son bağlamla çözülür.
            if case .clarify(reason: .unknown) = route, !isSpecialQuery(text),
               let follow = AssistantFollowUp.resolve(text, context: context) {
                followUpUsed = true
                switch follow {
                case .repeatLast:
                    reply = context.lastAnswer ?? ""
                case .sameTopic(let topic):
                    reply = statusReply(topic)
                    context.recordTopic(topic, answer: reply)
                }
            } else {
                reply = respond(to: text)
            }
            // Deterministik yönlendirici anlayamadıysa, dil modeli yalnızca salt okunur bir
            // durum konusu önerebilir; komut yolu hiçbir zaman buradan açılmaz.
            // Daha önce öğrenilmiş bir yanıt varsa yedek modele gitmeden onu kullanır.
            var fromGeneral = false
            let learnedReply = (!followUpUsed && !isSpecialQuery(text)
                                && AssistantIntentFallback.shouldAttempt(route: route))
                ? learnedAnswers.answer(for: text) : nil
            if let learnedReply {
                reply = learnedReply
            } else if #available(iOS 26.0, *), !followUpUsed, !isSpecialQuery(text),
                      AssistantIntentFallback.shouldAttempt(route: route) {
                if let topic = await IntentFallbackModel.statusTopic(for: text) {
                    reply = statusReply(topic)
                } else {
                    reply = await generalReply(for: text)
                    fromGeneral = reply != AssistantFallbackPlan.honestFallback
                }
            }
            if fromGeneral {
                learnedAnswers.learn(question: text, answer: reply)
            }
            if !followUpUsed {
                context.record(route: route, answer: reply)
            }
            answer = reply
            showReaction(ToggyReactionPicker.reaction(forAnswer: reply))
            history.add(question: text, answer: reply)
            // VoiceOver açıksa kendi okuyucusu duyurur; çift okumayı önlemek için TTS atlanır.
            if UIAccessibility.isVoiceOverRunning {
                UIAccessibility.post(notification: .announcement, argument: reply)
            } else {
                voice.speak(reply)
            }
            if AssistantDetailQuery.isDetailQuery(text), #available(iOS 26.0, *) {
                narrateDetail(for: text, fallback: reply)
            } else {
                isThinking = false
            }
        }
    }

    /// Tepkiyi gösterir ve süre dolunca, bu arada yeni bir tepki gelmediyse söndürür.
    private func showReaction(_ picked: ToggyReaction?) {
        reaction = picked
        guard let picked else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(picked.holdSeconds * 1_000_000_000))
            if reaction == picked { reaction = nil }
        }
    }

    /// Genel soru zinciri: cihaz içi model → (sağlayıcı varsa) web özeti → dürüst yanıt.
    /// Sorgu önce temizlenir; dış servise yalnızca temizlenmiş metin gider.
    @available(iOS 26.0, *)
    private func generalReply(for text: String) async -> String {
        let query = AssistantQueryScrubber.scrub(text)
        let modelAnswer = await IntentFallbackModel.generalAnswer(for: query)
        let webAnswer = AssistantFallbackPlan.isUsable(modelAnswer)
            ? nil
            : await webSearch.summary(for: query)
        return AssistantFallbackPlan.choose(modelAnswer: modelAnswer, webAnswer: webAnswer)
    }

    /// Toggy dinleme durumunu koşullara göre eşitler: açık rıza, ön plan, ve
    /// kullanıcı konuşmuyor / yanıt okunmuyor / düşünmüyor.
    private func syncWakeListener() {
        let shouldListen = wakeEnabled && scenePhase == .active
            && !voice.isListening && !voice.isSpeaking && !isThinking
        if shouldListen {
            Task { await wake.start() }
        } else {
            wake.stop()
        }
    }

    private func handleWake(remainder: String) {
        if remainder.isEmpty {
            // Yalnızca "Merhaba Toggy" dendi: hemen selamlar, selamlama bitince dinlemeye geçer.
            voice.dictationHandler = { text in answerQuestion(text) }
            voice.speak("Merhaba, nasılsın? Seni dinliyorum.")
            Task { @MainActor in
                // Konuşma durumu takılı kalırsa bile en fazla 8 saniye beklenir.
                let deadline = Date().addingTimeInterval(8)
                while voice.isSpeaking, Date() < deadline {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                }
                voice.begin()
            }
        } else {
            answerQuestion(remainder)
        }
    }

    /// Haftalık özet, plan, ayar ve detay sorguları kendi yollarıyla yanıtlanır; yedeğe girmez.
    private func isSpecialQuery(_ text: String) -> Bool {
        AssistantWeeklyQuery.isWeeklyQuery(text) || AssistantPlanQuery.isPlanQuery(text)
            || AssistantSettingsParser.parse(text) != nil || AssistantDetailQuery.isDetailQuery(text)
    }

    /// Dil modeliyle doğal anlatım üretir. Model yoksa ya da kapıdan geçmezse
    /// kural tabanlı yanıt kalır. Sonuç yalnızca hâlâ aynı soru ekrandaysa uygulanır.
    @available(iOS 26.0, *)
    private func narrateDetail(for question: String, fallback: String) {
        let currentFacts = facts()
        Task { @MainActor in
            defer { isThinking = false }
            guard let narrated = await VehicleNarrator.narrate(currentFacts),
                  lastQuestion == question, answer == fallback else { return }
            answer = narrated
            voice.speak(narrated)
        }
    }

    /// Yanıtı üretir: haftalık özet, şarj planı, durum sorguları (sesli asistanla
    /// aynı kaynak) ya da yönlendirme metni.
    private func respond(to text: String) -> String {
        if let setting = AssistantSettingsParser.parse(text) {
            return AssistantSettingsApply.apply(setting)
        }
        if AssistantDetailQuery.isDetailQuery(text) {
            return VehicleDetailSummary.text(facts())
        }
        if AssistantWeeklyQuery.isWeeklyQuery(text) {
            return AssistantWeekly.answer(vin: vin)
        }
        if AssistantPlanQuery.isPlanQuery(text) {
            return AssistantPlanner.answer(for: text)
        }
        return Self.answer(for: AssistantRouter().route(text), statusReply: statusReply, commandReply: commandReply)
    }

    /// Yönlendirme sonucunu kullanıcıya gösterilecek metne çevirir.
    static func answer(for route: AssistantRoute,
                       statusReply: (VoiceStatusTopic) -> String,
                       commandReply: (VoiceCommand) -> String) -> String {
        switch route {
        case .query(.status(let topic)):
            return statusReply(topic)
        case .query(.help):
            return VoiceCommandPolicy.helpText
        case .query:
            return "Bu bilgi Asistan'da henüz yok. Araç sekmesinden bakabilirsin."
        case .action(let command):
            // Yalnız araç komutları: kilit, bagaj, cam, klima. Ayar değiştiren
            // komutlar (oto kilit, oto kapanma) bu panelden çalıştırılmaz.
            switch command {
            case .lock, .unlock, .trunk, .windows, .climate:
                return commandReply(command)
            default:
                return "Bu komutu Asistan'dan veremiyorum. Sesli komut ekranını kullanabilirsin."
            }
        case .clarify(.multipleActions):
            return "Tek seferde bir işlem yapabilirim. Hangisini istersin?"
        case .clarify(.unknown):
            return "Bunu anlayamadım. Örnek: \"arabanın şarjı kaç\"."
        }
    }
}
