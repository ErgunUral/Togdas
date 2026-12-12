// Kilit / kilit açma görsel efekti kartı.
// Yalnız araç durumuyla doğrulanan kilit değişikliğinde oynar (ACK'de değil).
// Temsilîdir: araçtaki dörtlü/ayna/korna ölçülmez. Zamanlama Core/LockEffect.

import PhotosUI
import SwiftUI
import UIKit

struct LockEffectCard: View {
    /// `nil` = kilit durumu bilinmiyor.
    let locked: Bool?
    /// Bagaj açık mı (imzalı telemetri); nil = bilinmiyor.
    var trunkOpen: Bool? = nil
    let vin: String
    /// İşaretlenebilir görsel (kullanıcı fotoğrafı ya da sistem görseli).
    let markable: (image: UIImage, source: LockEffectMarkerStore.Source)?

    @AppStorage(StorageKeys.lockEffectHornSound) private var hornSound = false
    @ObservedObject private var trigger = LockEffectTrigger.shared
    @State private var showMarking = false
    @State private var pickVideo = false
    @State private var videoKind: LockEffect.Kind = .lock
    @State private var videoItem: PhotosPickerItem?
    @State private var videoNote: String?
    @State private var showVideos = false
    @State private var importedKind: LockEffect.Kind?

    private var hasVideos: Bool {
        _ = trigger.videosRevision
        return LockEffect.Kind.allCases.contains { LockEffectVideo.existing(kind: $0, vin: vin) != nil }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: trigger.request == nil)) { context in
                CarTopView(frame: currentFrame(at: context.date),
                           kind: trigger.request?.kind ?? (locked == true ? .lock : .unlock))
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
                    Button("Kilitleme efektini göster") { trigger.fire(.lock, preview: true) }
                    Button("Açma efektini göster") { trigger.fire(.unlock, preview: true) }
                    Button("Bagaj açma efektini göster") { trigger.fire(.trunkOpen, preview: true) }
                    Button("Bagaj kapama efektini göster") { trigger.fire(.trunkClose, preview: true) }
                    if markable != nil {
                        Divider()
                        Button("Fotoğrafta far ve aynaları işaretle") { showMarking = true }
                    }
                    Divider()
                    Button("Kilitleme videosu seç…") { videoKind = .lock; pickVideo = true }
                    Button("Açma videosu seç…") { videoKind = .unlock; pickVideo = true }
                    Button("Bagaj açma videosu seç…") { videoKind = .trunkOpen; pickVideo = true }
                    Button("Bagaj kapama videosu seç…") { videoKind = .trunkClose; pickVideo = true }
                    if hasVideos {
                        Button("Videoları görüntüle") { importedKind = nil; showVideos = true }
                    }
                } label: {
                    Label("Önizle · ayarla", systemImage: "play.circle")
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .foregroundStyle(DSColor.info)
                        .frame(minHeight: 44)
                }
                .accessibilityHint("Araca komut göndermez; yalnız efekti gösterir")
                if let videoNote {
                    Text(videoNote)
                        .font(.caption2).foregroundStyle(DSColor.info)
                }
                if hasVideos {
                    Button {
                        importedKind = nil
                        showVideos = true
                    } label: {
                        Label(LockEffectVideo.identical(vin: vin) ? "İki video aynı · kontrol et" : "Video efekti açık · videoları gör",
                              systemImage: LockEffectVideo.identical(vin: vin) ? "exclamationmark.triangle.fill" : "film")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(LockEffectVideo.identical(vin: vin) ? DSColor.warning : DSColor.info)
                            .frame(minHeight: 32)
                    }
                    .buttonStyle(.plain)
                }
                Text(LockEffect.note)
                    .font(.caption2).foregroundStyle(DSColor.muted)
            }
        }
        .padding(20)
        .dsCard()
        .accessibilityElement(children: .contain)
        .onAppear {
            trigger.currentVIN = vin
            trigger.viewerAppeared()
            #if DEBUG
            // Geliştirme: `-lockEffectDemo lock|unlock` ile açılışta önizleme
            // (araca komut gitmez). Cihazda ekran kontrolü için.
            if let demo = UserDefaults.standard.string(forKey: "lockEffectDemo") {
                let kind: LockEffect.Kind = ["unlock": .unlock, "trunkOpen": .trunkOpen,
                                             "trunkClose": .trunkClose][demo] ?? .lock
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                    trigger.fire(kind, preview: true)
                }
            }
            #endif
        }
        .onDisappear { trigger.viewerDisappeared() }
        .photosPicker(isPresented: $pickVideo, selection: $videoItem, matching: .videos)
        .onChange(of: videoItem) { item in
            guard let item else { return }
            let kind = videoKind
            videoNote = "Video yükleniyor…"
            Task { @MainActor in
                let result = await LockEffectVideoFile.importVideo(item, kind: kind, vin: vin)
                videoItem = nil
                if LockEffectVideo.existing(kind: kind, vin: vin) != nil, result.hasSuffix("kaydedildi.") {
                    videoNote = nil
                    importedKind = kind
                    showVideos = true
                } else {
                    videoNote = result
                }
            }
        }
        .sheet(isPresented: $showVideos) {
            LockEffectVideosSheet(vin: vin, justImported: importedKind)
        }
        .sheet(isPresented: $showMarking) {
            if let markable {
                LockEffectMarkingSheet(image: markable.image, vin: vin, source: markable.source)
            }
        }
    }

    private var statusText: String {
        if let request = trigger.request {
            if request.preview { return "Önizleme · \(request.kind.title.lowercased())" }
            let base = "\(request.kind.eventText) · araç bildirdi"
            if let age = LockEffectPending.ageText(occurredAt: request.occurredAt, now: request.startedAt) {
                return base + " · " + age
            }
            return base
        }
        switch locked {
        case true: return "Kilitli"
        case false: return "Kilit açık"
        case nil: return "Kilit durumu —"
        }
    }

    private var statusColor: Color {
        if let request = trigger.request { return request.kind.effectColor }
        switch locked {
        case true: return LockEffect.Kind.lock.effectColor
        case false: return LockEffect.Kind.unlock.effectColor
        case nil: return DSColor.muted
        }
    }

    private func currentFrame(at date: Date) -> LockEffect.Frame {
        var rest = LockEffect.resting(locked: locked)
        rest.trunkOpen = trunkOpen == true ? 1 : 0
        guard let request = trigger.request else { return rest }
        var f = request.frame(at: date)
        if !f.affectsMirrors { f.mirrorFold = rest.mirrorFold }
        if !request.kind.isTrunk { f.trunkOpen = rest.trunkOpen }
        return f
    }
}

/// Aracın üstten basit çizimi: gövde, cam, dört köşe sinyal, iki ayna, korna dalgası.
private struct CarTopView: View {
    let frame: LockEffect.Frame
    let kind: LockEffect.Kind

    private var amber: Color { LockEffect.signalColor }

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

                // Ön farlar: aracın önüne (üst) düşen beyaz ışık konisi
                if frame.headlights > 0 {
                    ForEach([-1.0, 1.0], id: \.self) { side in
                        Ellipse()
                            .fill(RadialGradient(colors: [Color.white.opacity(0.75 * frame.headlights), .clear],
                                                 center: .bottom, startRadius: 0, endRadius: h * 0.32))
                            .frame(width: w * 0.55, height: h * 0.34)
                            .blur(radius: 4)
                            .position(x: cx + side * w * 0.28, y: cy - h / 2 - h * 0.12)
                    }
                }

                // Araç altı aydınlatma (gövdenin çevresinde zemin ışığı)
                if frame.underglow > 0 {
                    RoundedRectangle(cornerRadius: w * 0.4, style: .continuous)
                        .fill(kind.effectColor.opacity(0.7 * frame.underglow))
                        .frame(width: w * 1.3, height: h * 1.06)
                        .blur(radius: 14)
                        .position(x: cx, y: cy)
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

                // Bagaj kapağı: açıldıkça arkaya doğru taşar (üstten görünüm)
                if frame.trunkOpen > 0 {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(DSColor.surfaceVariant)
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(LockEffect.Kind.trunkOpen.effectColor, lineWidth: 1.5))
                        .frame(width: w * 0.8, height: h * (0.14 + 0.14 * frame.trunkOpen))
                        .position(x: cx, y: cy + h * 0.36 + h * 0.08 * frame.trunkOpen)
                }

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

                // Far lambaları (ön köşelerin içinde, beyaz)
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Circle()
                        .fill(Color.white.opacity(0.25 + 0.75 * frame.headlights))
                        .frame(width: 7, height: 7)
                        .shadow(color: .white.opacity(frame.headlights), radius: 6)
                        .position(x: cx + side * w * 0.2, y: cy - h * 0.44)
                }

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
                    Image(systemName: kind.iconName)
                        .font(.system(size: w * 0.28, weight: .bold))
                        .foregroundStyle(kind.effectColor)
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
