// Toqq Asistan sekmesi (Faz 1, salt okunur). Metni AssistantRouter'a verir;
// sorgulara son araç önbelleğinden yanıt verir. Komut göndermez: eylem
// yönlendirmeleri bu sürümde yalnız bilgi amaçlı gösterilir.

import SwiftUI

extension DashboardView {
    var assistantTab: some View {
        AssistantPanel(vin: vehicle.vin)
    }
}

struct AssistantPanel: View {
    let vin: String
    @StateObject private var voice = VoiceAssistant()
    @State private var input = ""
    @State private var answer: String?
    /// Soru sesle sorulduysa yanıt sesli okunur.
    @State private var questionWasDictated = false
    @State private var showTariff = false

    private let router = AssistantRouter()

    private var canSubmit: Bool {
        !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            Text("Asistan")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text("Araç hakkında soru sor. Bu sürümde yalnız okuma yapılır; komut gönderilmez.")
                .font(.footnote)
                .foregroundStyle(DSColor.muted)

            VStack(alignment: .leading, spacing: DSSpace.xs) {
                TextField("Örn: arabanın şarjı kaç", text: $input)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.send)
                    .onSubmit(submit)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("assistant.input")
                HStack {
                    Button(voice.isListening ? "Dinlemeyi bitir" : "Konuş", action: toggleDictation)
                        .accessibilityIdentifier("assistant.dictate")
                    Spacer()
                    Button("Sor", action: submit)
                        .disabled(!canSubmit)
                        .accessibilityIdentifier("assistant.submit")
                }
                if case .failed(let message) = voice.phase {
                    Text(message).font(.footnote).foregroundStyle(DSColor.negative)
                } else if case .denied(let message) = voice.phase {
                    Text(message).font(.footnote).foregroundStyle(DSColor.negative)
                }
            }

            Button("Şarj ayarları") { showTariff = true }
                .font(.footnote)
                .accessibilityIdentifier("assistant.tariff")

            if let answer {
                Text(answer)
                    .font(.body)
                    .accessibilityIdentifier("assistant.answer")
                Button {
                    voice.speak(answer)
                } label: {
                    Label("Sesli dinle", systemImage: "speaker.wave.2.fill")
                }
                .font(.footnote)
                .accessibilityIdentifier("assistant.speak")
            }
        }
        .padding(DSSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dsCard()
        .sheet(isPresented: $showTariff) { TariffSettingsView() }
    }

    /// Konuşulan metni giriş alanına yazar; kullanıcı kontrol edip "Sor"a basar.
    /// Metin otomatik gönderilmez.
    private func toggleDictation() {
        if voice.isListening {
            voice.stopListening()
            return
        }
        voice.dictationHandler = { text in
            if !text.isEmpty {
                input = text
                questionWasDictated = true
            }
        }
        voice.begin()
    }

    private func submit() {
        guard canSubmit else { return }
        if AssistantWeeklyQuery.isWeeklyQuery(input) {
            answer = AssistantWeekly.answer(vin: vin)
        } else if AssistantPlanQuery.isPlanQuery(input) {
            answer = AssistantPlanner.answer(for: input)
        } else {
            answer = Self.answer(for: router.route(input))
        }
        if questionWasDictated, let answer {
            voice.speak(answer)
        }
        questionWasDictated = false
        input = ""
    }

    /// Yönlendirme sonucunu kullanıcıya gösterilecek metne çevirir.
    static func answer(for route: AssistantRoute) -> String {
        switch route {
        case .query(.status(let topic)) where [.battery, .range, .locks].contains(topic):
            return statusText(for: topic)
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

    private static func statusText(for topic: VoiceStatusTopic) -> String {
        guard let snapshot = VehicleWidgetSnapshotStore.load() else {
            return "Araç verisi yok. Toqdas'ı açıp bir kez yenileyin."
        }
        let age = Date().timeIntervalSince(snapshot.savedAt)
        let freshness: String
        if age < 120 {
            freshness = "Az önce güncellendi."
        } else if age < 3_600 {
            freshness = "\(Int(age / 60)) dakika önce güncellendi."
        } else {
            freshness = "Son güncelleme \(snapshot.savedAt.formatted(date: .abbreviated, time: .shortened)); güncel olmayabilir."
        }
        switch topic {
        case .battery: return "Pil \(snapshot.displayBattery). \(freshness)"
        case .range: return "Menzil \(snapshot.displayRange). \(freshness)"
        case .locks: return "Kilit \(snapshot.displayLock). \(freshness)"
        default: return freshness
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
