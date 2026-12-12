// Kilit / kilit açma görsel efekti kartı.
// Yalnız araç durumuyla doğrulanan kilit değişikliğinde oynar (ACK'de değil).
// Temsilîdir: araçtaki dörtlü/ayna/korna ölçülmez. Zamanlama Core/LockEffect.

import Combine
import SwiftUI
import UIKit

struct LockEffectCard: View {
    /// `nil` = kilit durumu bilinmiyor.
    let locked: Bool?
    /// Doğrulama metinleri buradan dinlenir (BleConnection.$lastEvent).
    let events: AnyPublisher<String, Never>

    @AppStorage(StorageKeys.lockEffectHornSound) private var hornSound = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var playing: LockEffect.Kind?
    @State private var startedAt: Date?
    @State private var isPreview = false
    @State private var token = 0

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: startedAt == nil)) { context in
                CarTopView(frame: currentFrame(at: context.date), kind: playing ?? (locked == true ? .lock : .unlock))
            }
            .frame(width: 92, height: 150)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Kilit efekti")
                        .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                    Spacer()
                    Button {
                        hornSound.toggle()
                    } label: {
                        Image(systemName: hornSound ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .foregroundStyle(hornSound ? DSColor.accent : DSColor.muted)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Korna sesi")
                    .accessibilityValue(hornSound ? "Açık" : "Kapalı")
                }
                Text(statusText)
                    .font(ToggTheme.text(.body, weight: .semibold))
                    .foregroundStyle(statusColor)
                Menu {
                    Button("Kilitleme efektini göster") { play(.lock, preview: true) }
                    Button("Açma efektini göster") { play(.unlock, preview: true) }
                } label: {
                    Label("Önizle", systemImage: "play.circle")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.info)
                        .frame(minHeight: 44)
                }
                .accessibilityHint("Araca komut göndermez; yalnız efekti gösterir")
                Text(LockEffect.note)
                    .font(.caption2).foregroundStyle(DSColor.muted)
            }
        }
        .padding(20)
        .dsCard()
        .accessibilityElement(children: .contain)
        .onReceive(events) { event in
            guard let kind = LockEffect.kind(forEvent: event) else { return }
            play(kind, preview: false)
        }
    }

    private var statusText: String {
        if let playing {
            let base = playing == .lock ? "Kilitlendi · doğrulandı" : "Kilit açıldı · doğrulandı"
            return isPreview ? (playing == .lock ? "Önizleme · kilitleme" : "Önizleme · açma") : base
        }
        switch locked {
        case true: return "Kilitli"
        case false: return "Kilit açık"
        case nil: return "Kilit durumu —"
        }
    }

    private var statusColor: Color {
        if playing != nil { return DSColor.warning }
        switch locked {
        case true: return DSColor.positive
        case false: return DSColor.negative
        case nil: return DSColor.muted
        }
    }

    private func currentFrame(at date: Date) -> LockEffect.Frame {
        guard let playing, let startedAt else { return LockEffect.resting(locked: locked) }
        return LockEffect.frame(playing, at: date.timeIntervalSince(startedAt), reduceMotion: reduceMotion)
    }

    private func play(_ kind: LockEffect.Kind, preview: Bool) {
        token += 1
        let current = token
        playing = kind
        isPreview = preview
        startedAt = Date()
        if LockEffect.honks(kind) {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: UInt64(LockEffect.hornAt * 1_000_000_000))
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                if hornSound { LockConfirmationSound.playHorn() }
            }
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        let duration = LockEffect.duration(kind, reduceMotion: reduceMotion)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64((duration + 0.3) * 1_000_000_000))
            guard token == current else { return }
            playing = nil
            startedAt = nil
            isPreview = false
        }
    }
}

/// Aracın üstten basit çizimi: gövde, cam, dört köşe sinyal, iki ayna, korna dalgası.
private struct CarTopView: View {
    let frame: LockEffect.Frame
    let kind: LockEffect.Kind

    private let amber = Color(red: 1.0, green: 0.62, blue: 0.1)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width * 0.62
            let h = geo.size.height * 0.86
            let cx = geo.size.width / 2
            let cy = geo.size.height / 2 + geo.size.height * 0.05
            ZStack {
                // Korna dalgası (aracın önünden yayılır)
                if let wave = frame.hornWave {
                    ForEach(0..<2, id: \.self) { i in
                        let p = min(1, wave + Double(i) * 0.25)
                        Circle()
                            .trim(from: 0.6, to: 0.9)
                            .stroke(DSColor.info.opacity(1 - p), lineWidth: 2)
                            .frame(width: w * (0.6 + p * 0.9), height: w * (0.6 + p * 0.9))
                            .position(x: cx, y: cy - h / 2 + w * 0.3)
                    }
                }

                // Aynalar (gövdeye göre katlanır)
                mirror(side: -1).position(x: cx - w / 2, y: cy - h * 0.18)
                mirror(side: 1).position(x: cx + w / 2, y: cy - h * 0.18)

                // Gövde
                RoundedRectangle(cornerRadius: w * 0.32, style: .continuous)
                    .fill(LinearGradient(colors: [DSColor.surfaceVariant, DSColor.surface], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.32, style: .continuous)
                        .stroke(DSColor.outline, lineWidth: 1.5))
                    .frame(width: w, height: h)
                    .position(x: cx, y: cy)

                // Ön cam + tavan + arka cam
                RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.18))
                    .frame(width: w * 0.74, height: h * 0.16)
                    .position(x: cx, y: cy - h * 0.2)
                RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.35))
                    .frame(width: w * 0.70, height: h * 0.34)
                    .position(x: cx, y: cy + h * 0.06)
                RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.12))
                    .frame(width: w * 0.66, height: h * 0.10)
                    .position(x: cx, y: cy + h * 0.31)

                // Dört köşe sinyal (dörtlüler)
                ForEach(0..<4, id: \.self) { i in
                    let x = cx + (i % 2 == 0 ? -1 : 1) * w * 0.36
                    let y = cy + (i < 2 ? -1 : 1) * h * 0.455
                    Capsule()
                        .fill(frame.hazards ? amber : DSColor.muted.opacity(0.35))
                        .frame(width: w * 0.22, height: 5)
                        .shadow(color: frame.hazards ? amber.opacity(0.9) : .clear, radius: 8)
                        .position(x: x, y: y)
                }

                // Son durum ikonu
                if frame.showsFinalIcon {
                    Image(systemName: kind == .lock ? "lock.fill" : "lock.open.fill")
                        .font(.system(size: w * 0.28, weight: .bold))
                        .foregroundStyle(kind == .lock ? DSColor.positive : DSColor.negative)
                        .position(x: cx, y: cy + h * 0.06)
                        .transition(.opacity)
                }
            }
        }
    }

    /// side: -1 sol, +1 sağ. Katlanınca ayna gövdeye doğru (geriye) döner.
    private func mirror(side: CGFloat) -> some View {
        Capsule()
            .fill(DSColor.outline)
            .frame(width: 16, height: 7)
            .offset(x: side * 8)
            .rotationEffect(.degrees(Double(side) * frame.mirrorFold * 70), anchor: .center)
    }
}
