// Günlük özet kartı (Araç sekmesi). Özet cihaz üstünde Apple Intelligence
// (Foundation Models) ile üretilir; metin dışarı gönderilmez. iOS 26+ ve
// Apple Intelligence açık cihazlarda görünür; diğerlerinde kart yer kaplamaz.
// Girdi hazırlama ve temizlik Core/DailySummaryInput.swift'tedir.

import FoundationModels
import SwiftUI

@available(iOS 26.0, *)
struct DailySummaryCard: View {
    /// Bugünkü tanı olayları (App katmanı BLEDiagnosticStore'dan okur).
    let entries: [DailySummaryInput.Entry]

    @State private var phase: Phase = .idle

    private enum Phase: Equatable {
        case idle
        case working
        case done(String)
        case empty
        case failed
        case unavailable
    }

    var body: some View {
        switch phase {
        case .unavailable:
            EmptyView()
        default:
            card
                .task { await generate() }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Günlük özet", systemImage: "text.quote")
                    .font(ToggTheme.text(.lead, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    Task { await generate() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(DSColor.accent)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .disabled(phase == .working)
                .accessibilityLabel("Özeti yenile")
            }

            switch phase {
            case .idle, .working:
                HStack(spacing: 8) {
                    ProgressView().tint(DSColor.accent)
                    Text("Özet hazırlanıyor…")
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.muted)
                }
            case .done(let text):
                Text(text)
                    .font(ToggTheme.text(.body))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            case .empty:
                Text("Bugün için özetlenecek olay yok.")
                    .font(ToggTheme.text(.caption))
                    .foregroundStyle(DSColor.muted)
            case .failed:
                Text("Özet üretilemedi. Yenilemeyi dene.")
                    .font(ToggTheme.text(.caption))
                    .foregroundStyle(DSColor.warning)
            case .unavailable:
                EmptyView()
            }

            Text("Özet bu cihazda üretilir; veri dışarı gönderilmez.")
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
        }
        .padding(DSSpace.md)
        .dsCard()
        .accessibilityElement(children: .contain)
    }

    @MainActor
    private func generate() async {
        guard case .available = SystemLanguageModel.default.availability else {
            phase = .unavailable
            return
        }
        let built = DailySummaryInput.build(entries, now: Date())
        if built.isEmpty {
            phase = .empty
            return
        }
        phase = .working
        do {
            let session = LanguageModelSession(instructions: DailySummaryInput.instructions)
            let response = try await session.respond(to: DailySummaryInput.prompt(for: built))
            phase = .done(response.content)
        } catch {
            phase = .failed
        }
    }
}
