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
    /// Son konu ve yanıt: takip sorularını ('peki ya', 'tekrar söyle') çözmek için.
    @State private var context = AssistantContext()

    private let router = AssistantRouter()

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Asistan")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: DSSpace.xxs) {
                ToggyView(mood: ToggyStateMapper.mood(isListening: voice.isListening,
                                                      isThinking: isThinking,
                                                      isSpeaking: voice.isSpeaking))
                Text("Toggy")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
            Text("Sesle sor veya komut ver. Kilit, bagaj ve klima komutları onay ister.")
                .font(.footnote)
                .foregroundStyle(DSColor.muted)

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

            if !history.items.isEmpty {
                VStack(alignment: .leading, spacing: DSSpace.xs) {
                    Text("Son sorular")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    ForEach(history.items) { item in
                        Button {
                            voice.speak(item.answer)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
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
            }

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
        .sheet(isPresented: $showTariff) { TariffSettingsView() }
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
            try? await Task.sleep(nanoseconds: 700_000_000)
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
            if #available(iOS 26.0, *), !followUpUsed, !isSpecialQuery(text),
               AssistantIntentFallback.shouldAttempt(route: route),
               let topic = await IntentFallbackModel.statusTopic(for: text) {
                reply = statusReply(topic)
            }
            if !followUpUsed {
                context.record(route: route, answer: reply)
            }
            answer = reply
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

    /// Toggy dinleme durumunu koşullara göre eşitler: açık rıza, ön plan, ve
    /// kullanıcı konuşmuyor / yanıt okunmuyor / düşünmüyor.
    private func syncWakeListener() {
        let shouldListen = wakeEnabled && scenePhase == .active
            && !voice.isListening && !voice.isSpeaking && !isThinking
        VoiceLog.debug("wake: koşul ayık=\(wakeEnabled) ön_plan=\(scenePhase == .active) dinliyor=\(voice.isListening) konuşuyor=\(voice.isSpeaking) düşünüyor=\(isThinking) wake=\(wake.isListening) → \(shouldListen)")
        if shouldListen {
            Task { await wake.start() }
        } else {
            wake.stop()
        }
    }

    private func handleWake(remainder: String) {
        if remainder.isEmpty {
            // Yalnızca "Toggy" dendi: soru sormasını bekle.
            voice.dictationHandler = { text in answerQuestion(text) }
            voice.begin()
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
