// Toqq Asistan sekmesi (Faz 1, salt okunur). Metni AssistantRouter'a verir;
// sorgulara son araç önbelleğinden yanıt verir. Komut göndermez: eylem
// yönlendirmeleri bu sürümde yalnız bilgi amaçlı gösterilir.

import SwiftUI

extension DashboardView {
    var assistantTab: some View {
        // Durum yanıtları sesli asistanla aynı kaynaktan gelir (canlı telemetri);
        // böylece iki yüzey aynı soruya aynı cevabı verir.
        AssistantPanel(vin: vehicle.vin, statusReply: { voiceStatusResponse($0) })
    }
}

struct AssistantPanel: View {
    let vin: String
    let statusReply: (VoiceStatusTopic) -> String
    @StateObject private var voice = VoiceAssistant()
    @State private var answer: String?
    /// Son sorulan soru (sesle anlaşılan metin); yanıtın üstünde gösterilir.
    @State private var lastQuestion: String?
    @State private var showTariff = false

    private let router = AssistantRouter()

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Asistan")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text("Sesle sor. Bu sürümde yalnız okuma yapılır; komut gönderilmez.")
                .font(.footnote)
                .foregroundStyle(DSColor.muted)

            Button(action: toggleDictation) {
                Label(voice.isListening ? "Dinliyorum… (bitirmek için dokun)" : "Konuşmak için dokun",
                      systemImage: voice.isListening ? "stop.circle.fill" : "mic.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.borderedProminent)
            .tint(DSColor.accent)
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

            Button("Şarj ayarları") { showTariff = true }
                .font(.footnote)
                .accessibilityIdentifier("assistant.tariff")
        }
        .padding(DSSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
        .sheet(isPresented: $showTariff) { TariffSettingsView() }
    }

    /// Mikrofonu açar; konuşma bitince metin otomatik sorulur ve yanıt sesli okunur.
    /// Kullanıcı yazmak zorunda değil. Bu sürümde sorgular salt okunur olduğu için
    /// otomatik gönderim güvenlidir; eylem yolları onay kapısından geçer.
    private func toggleDictation() {
        if voice.isListening {
            voice.stopListening()
            return
        }
        voice.dictationHandler = { text in
            guard !text.isEmpty else {
                answer = "Sesi anlayamadım. Tekrar dene."
                return
            }
            lastQuestion = text
            answer = respond(to: text)
            voice.speak(answer ?? "")
        }
        voice.begin()
    }

    /// Yanıtı üretir: haftalık özet, şarj planı, durum sorguları (sesli asistanla
    /// aynı kaynak) ya da yönlendirme metni.
    private func respond(to text: String) -> String {
        if AssistantWeeklyQuery.isWeeklyQuery(text) {
            return AssistantWeekly.answer(vin: vin)
        }
        if AssistantPlanQuery.isPlanQuery(text) {
            return AssistantPlanner.answer(for: text)
        }
        return Self.answer(for: AssistantRouter().route(text), statusReply: statusReply)
    }

    /// Yönlendirme sonucunu kullanıcıya gösterilecek metne çevirir.
    static func answer(for route: AssistantRoute, statusReply: (VoiceStatusTopic) -> String) -> String {
        switch route {
        case .query(.status(let topic)):
            return statusReply(topic)
        case .query(.help):
            return VoiceCommandPolicy.helpText
        case .query:
            return "Bu bilgi Asistan'da henüz yok. Araç sekmesinden bakabilirsin."
        case .action(let command):
            return "Bu sürümde komut gönderilmez (\(describe(command)))."
        case .clarify(.multipleActions):
            return "Tek seferde bir işlem yapabilirim. Hangisini istersin?"
        case .clarify(.unknown):
            return "Bunu anlayamadım. Örnek: \"arabanın şarjı kaç\"."
        }
    }

    private static func describe(_ command: VoiceCommand) -> String {
        switch command {
        case .lock: return "kilitle"
        case .unlock: return "kilidi aç"
        case .trunk(let open): return open ? "bagajı aç" : "bagajı kapat"
        case .windows(let open): return open ? "camları aç" : "camları kapat"
        case .climate: return "klima"
        default: return "işlem"
        }
    }
}
