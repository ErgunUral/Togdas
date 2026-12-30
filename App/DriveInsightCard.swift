import SwiftUI

/// Yolculuk ekranında yapay zekâ yorumu (Claude veya Gemini). Anahtar Keychain'de; veri yalnızca günlük km ve yüzdeler.
struct DriveInsightCard: View {
    let vin: String

    @State private var keyInput = ""
    @State private var provider: InsightProvider = .claude
    @State private var hasKey = false
    @State private var output: String?
    @State private var error: String?
    @State private var busy = false
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            providerPicker
            if hasKey { actions } else { keyEntry }
            if busy { ShimmerBar(reduceMotion: reduceMotion) }
            if let output {
                outputText(output)
                    .id(output)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            }
            if let error { errorText(error) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(DSColor.surfaceVariant.opacity(0.6)))
        .onAppear { refreshKeyState() }
        .onChange(of: provider) { _, _ in
            output = nil
            error = nil
            keyInput = ""
            refreshKeyState()
        }
    }

    private var providerPicker: some View {
        Picker("Sağlayıcı", selection: $provider) {
            ForEach(InsightProvider.allCases) { p in
                Text(p.title).tag(p)
            }
        }
        .pickerStyle(.segmented)
        .disabled(busy)
    }

    private func refreshKeyState() {
        hasKey = ClaudeKeychain.load(account: provider.keychainAccount) != nil
    }

    private var header: some View {
        HStack {
            Text("\(provider.title) yorumu")
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer()
            AIOrb(active: busy, reduceMotion: reduceMotion)
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 6) {
        // TOQ-007: veri dışarı gittiği için kullanıcı göndermeden önce bilgilendirilir.
        Text("Yorum için günlük km ve batarya yüzdeleri seçtiğin yapay zekâ servisine (\(provider.title)) gönderilir. VIN ve konum gönderilmez.")
            .font(.caption2)
            .foregroundStyle(DSColor.muted)
        HStack(spacing: 8) {
            Button("Yorumla") { Task { await run(Self.overviewPrompt) } }
                .buttonStyle(.borderedProminent)
            Button("Öneri iste") { Task { await run(Self.tipsPrompt) } }
                .buttonStyle(.bordered)
            Spacer()
            Button("Anahtarı sil", role: .destructive) {
                ClaudeKeychain.delete(account: provider.keychainAccount)
                hasKey = false
                output = nil
            }
            .font(.caption)
        }
        .disabled(busy)
        }
    }

    private var keyEntry: some View {
        VStack(alignment: .leading, spacing: 8) {
            SecureField(provider.keyPlaceholder, text: $keyInput)
                .textContentType(.password)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(DSColor.surfaceVariant))
            Button("Kaydet", action: saveKey)
                .buttonStyle(.borderedProminent)
                .disabled(keyInput.trimmingCharacters(in: .whitespaces).isEmpty)
            Text("Anahtar yalnızca bu cihazın Keychain'inde saklanır. \(provider.title)'a yalnızca günlük km ve batarya yüzdeleri gider.")
                .font(.caption)
                .foregroundStyle(DSColor.muted)
        }
    }

    private func outputText(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }

    private func errorText(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(DSColor.warning)
    }

    private func saveKey() {
        if ClaudeKeychain.save(keyInput, account: provider.keychainAccount) {
            keyInput = ""
            hasKey = true
            error = nil
        } else {
            error = "Anahtar kaydedilemedi."
        }
    }

    private static let overviewPrompt = "Verideki en önemli üç bulguyu tek cümlelik maddeler halinde yaz, sonra kısa bir genel değerlendirme ekle."
    private static let tipsPrompt = "Tüketimi düşürmek için bu veriye dayanan üç somut öneri yaz. Her önerinin hangi güne veya veriye dayandığını belirt."

    private func run(_ prompt: String) async {
        guard let key = ClaudeKeychain.load(account: provider.keychainAccount) else {
            hasKey = false
            return
        }
        busy = true
        error = nil
        defer { busy = false }
        let days = DrivingStatsStore(vin: vin).dailySummaries()
        guard !days.isEmpty else {
            error = "Henüz sürüş verisi yok."
            return
        }
        do {
            let request = try provider.request(apiKey: key, prompt: prompt, days: days)
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw ClaudeInsight.Failure.http(http.statusCode)
            }
            let text = try provider.parse(data)
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.5)) { output = text }
        } catch ClaudeInsight.Failure.http(let code) where code == 401 {
            error = "Anahtar geçersiz (401). Anahtarı silip yeniden girin."
        } catch ClaudeInsight.Failure.http(let code) where code == 429 {
            error = "Çok sık istek gönderildi. Biraz sonra tekrar deneyin."
        } catch ClaudeInsight.Failure.http(let code) {
            error = "\(provider.title) yanıt vermedi (HTTP \(code))."
        } catch ClaudeInsight.Failure.empty {
            error = "Boş yanıt geldi."
        } catch let failure {
            self.error = "Yorum alınamadı: \(failure.localizedDescription)"
        }
    }
}


/// Yapay zekâ simgesi: bekleme sırasında nabız atar ve döner.
private struct AIOrb: View {
    let active: Bool
    let reduceMotion: Bool
    @State private var pulse = false
    @State private var spin = false

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: [DSColor.accent, .purple, DSColor.accent], center: .center))
                .opacity(0.35)
                .scaleEffect(pulse ? 1.25 : 0.9)
            Circle()
                .stroke(DSColor.accent, lineWidth: 2)
                .rotationEffect(.degrees(spin ? 360 : 0))
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(DSColor.accent)
        }
        .onAppear { startIfNeeded() }
        .onChange(of: active) { _, _ in startIfNeeded() }
    }

    private func startIfNeeded() {
        guard !reduceMotion, active else {
            pulse = false
            spin = false
            return
        }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) { spin = true }
    }
}

/// Yanıt beklenirken kayan ışıltı çubuğu.
private struct ShimmerBar: View {
    let reduceMotion: Bool
    @State private var phase: CGFloat = -1

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Claude düşünüyor…")
                .font(.caption)
                .foregroundStyle(DSColor.muted)
            RoundedRectangle(cornerRadius: 6)
                .fill(DSColor.surfaceVariant)
                .frame(height: 14)
                .overlay(
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, DSColor.accent.opacity(0.55), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.45)
                            .offset(x: phase * geo.size.width)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                )
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) { phase = 1 }
        }
    }
}
