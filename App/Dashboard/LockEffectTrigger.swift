// Kilit efektinin tek tetikleyicisi: çizim kartı ve araç fotoğrafı aynı
// oynatmayı izler; titreşim/korna yalnız burada bir kez çalar.

import AVFoundation
import CoreTransferable
import PhotosUI
import SwiftUI
import UIKit

@MainActor
final class LockEffectTrigger: ObservableObject {
    static let shared = LockEffectTrigger()

    struct Request: Equatable {
        let id: Int
        let kind: LockEffect.Kind
        let preview: Bool
        let startedAt: Date
        /// Değişikliğin gerçekleştiği an (bekletilip sonra oynatıldıysa daha eski).
        let occurredAt: Date
        let reduceMotion: Bool

        func frame(at date: Date) -> LockEffect.Frame {
            LockEffect.frame(kind, at: date.timeIntervalSince(startedAt), reduceMotion: reduceMotion)
        }
    }

    @Published private(set) var request: Request?
    /// İşaretler kaydedilince fotoğraf katmanı yeniden okur.
    @Published var markersRevision = 0
    /// Video eklenince/kaldırılınca kart ve katman yeniden okur.
    @Published var videosRevision = 0
    private var counter = 0
    /// Efekti gösterebilen görünür kart sayısı (Araç sekmesi).
    private var viewers = 0
    /// Görülemeyen anda olan son değişiklik.
    private var pending: (kind: LockEffect.Kind, at: Date)?
    private var decider = LockEffectDecider()
    private var trunkDecider = LockEffectDecider()

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                               object: nil, queue: .main) { _ in
            Task { @MainActor in LockEffectTrigger.shared.playPendingIfVisible() }
        }
    }

    /// İmzalı telemetrideki kilit durumu. Gerçek değişiklikte efekt oynar
    /// (ya da görülemiyorsa bekletilir).
    func observe(locked: Bool?, at date: Date) {
        guard let kind = decider.observe(locked: locked, at: date) else { return }
        if canShowNow {
            play(kind, preview: false, occurredAt: date)
        } else {
            pending = (kind, date)
        }
    }

    /// İmzalı telemetrideki bagaj durumu (true = açık). Gerçek değişiklikte
    /// bagaj efekti oynar (ya da bekletilir).
    func observe(trunkOpen: Bool?, at date: Date) {
        guard let kind = trunkDecider.observeTrunk(open: trunkOpen, at: date) else { return }
        if canShowNow {
            play(kind, preview: false, occurredAt: date)
        } else {
            pending = (kind, date)
        }
    }

    /// Önizleme: araca komut göndermez.
    func fire(_ kind: LockEffect.Kind, preview: Bool) {
        play(kind, preview: preview, occurredAt: Date())
    }

    func viewerAppeared() {
        viewers += 1
        playPendingIfVisible()
    }

    func viewerDisappeared() {
        viewers = max(0, viewers - 1)
    }

    private var canShowNow: Bool {
        viewers > 0 && UIApplication.shared.applicationState == .active
    }

    private func playPendingIfVisible() {
        guard canShowNow, let pending else { return }
        self.pending = nil
        guard LockEffectPending.playable(occurredAt: pending.at, now: Date()) else { return }
        play(pending.kind, preview: false, occurredAt: pending.at)
    }

    private func play(_ kind: LockEffect.Kind, preview: Bool, occurredAt: Date) {
        counter += 1
        let id = counter
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        request = Request(id: id, kind: kind, preview: preview, startedAt: Date(),
                          occurredAt: occurredAt, reduceMotion: reduceMotion)
        if LockEffect.honks(kind) {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: UInt64(LockEffect.hornAt * 1_000_000_000))
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                if UserDefaults.standard.bool(forKey: StorageKeys.lockEffectHornSound) {
                    LockConfirmationSound.playHorn()
                }
            }
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        // Video varsa en az video süresi kadar "oynuyor" kalır (durum satırı).
        var duration = LockEffect.duration(kind, reduceMotion: reduceMotion)
        if LockEffectVideo.existing(kind: kind, vin: currentVIN) != nil { duration = max(duration, 3.6) }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64((duration + 0.3) * 1_000_000_000))
            guard self.request?.id == id else { return }
            self.request = nil
        }
    }

    /// Video süresi için hangi aracın videosuna bakılacağı (kart ayarlar).
    var currentVIN = ""
}

/// Araç fotoğrafı / sistem görseli üzerine binen efekt katmanı. İşaret yoksa
/// genel kenar parıltısı; varsa farlarda parıltı, aynalarda katlanma oku.
struct PhotoLockEffectOverlay: View {
    let imageSize: CGSize
    let vin: String
    let source: LockEffectMarkerStore.Source
    /// scaledToFill (kullanıcı fotoğrafı) mı, scaledToFit (sistem görseli) mi?
    let fill: Bool

    @ObservedObject private var trigger = LockEffectTrigger.shared

    var body: some View {
        if let request = trigger.request,
           LockEffectVideo.existing(kind: request.kind, vin: vin) == nil {
            let markers = LockEffectMarkerStore.valid(vin: vin, source: source, imageSize: imageSize)
            let _ = trigger.markersRevision
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                let frame = request.frame(at: context.date)
                GeometryReader { geo in
                    ZStack {
                        // Araç altı aydınlatma: görselin alt bandında zemin ışığı.
                        if frame.underglow > 0 {
                            Ellipse()
                                .fill(RadialGradient(colors: [request.kind.effectColor.opacity(0.85 * frame.underglow), .clear],
                                                     center: .center, startRadius: 0, endRadius: geo.size.width * 0.42))
                                .frame(width: geo.size.width * 0.9, height: geo.size.height * 0.24)
                                .blur(radius: 8)
                                .position(x: geo.size.width / 2, y: geo.size.height * 0.84)
                                .blendMode(.screen)
                        }
                        if let markers {
                            markerLayer(markers, frame: frame, kind: request.kind, size: geo.size)
                        } else {
                            genericLayer(frame: frame, size: geo.size, color: LockEffect.signalColor)
                        }
                        if let wave = frame.hornWave {
                            ForEach(0..<2, id: \.self) { i in
                                let p = min(1, wave + Double(i) * 0.25)
                                Circle()
                                    .stroke(Color.white.opacity((1 - p) * 0.8), lineWidth: 2)
                                    .frame(width: 40 + p * geo.size.width * 0.6, height: 40 + p * geo.size.width * 0.6)
                                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                            }
                        }
                        if frame.showsFinalIcon {
                            Image(systemName: request.kind.iconName)
                                .font(ToggTheme.text(.display, weight: .bold))
                                .foregroundStyle(request.kind.effectColor)
                                .padding(14)
                                .background(Circle().fill(.black.opacity(0.55)))
                                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func genericLayer(frame: LockEffect.Frame, size: CGSize, color amber: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous)
                .stroke(amber.opacity(frame.hazards ? 0.95 : 0), lineWidth: 5)
                .shadow(color: amber.opacity(frame.hazards ? 0.9 : 0), radius: 14)
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(RadialGradient(colors: [amber.opacity(frame.hazards ? 0.9 : 0), .clear],
                                         center: .center, startRadius: 0, endRadius: 34))
                    .frame(width: 68, height: 68)
                    .position(x: i % 2 == 0 ? 18 : size.width - 18, y: i < 2 ? 18 : size.height - 18)
            }
        }
    }

    private func markerLayer(_ markers: LockEffectMarkers, frame: LockEffect.Frame,
                             kind: LockEffect.Kind, size: CGSize) -> some View {
        let amber = LockEffect.signalColor
        return ZStack {
            ForEach(Array(markers.lights.enumerated()), id: \.offset) { _, p in
                if let v = LockEffectMarkers.viewPoint(p, imageSize: imageSize, viewSize: size, fill: fill) {
                    Circle()
                        .fill(RadialGradient(colors: [Color.white.opacity(frame.hazards ? 0.95 : 0),
                                                      amber.opacity(frame.hazards ? 0.85 : 0), .clear],
                                             center: .center, startRadius: 0, endRadius: 26))
                        .frame(width: 52, height: 52)
                        .position(v)
                }
            }
            ForEach(Array(markers.mirrors.enumerated()), id: \.offset) { _, p in
                if let v = LockEffectMarkers.viewPoint(p, imageSize: imageSize, viewSize: size, fill: fill),
                   frame.affectsMirrors, !frame.showsFinalIcon {
                    Image(systemName: kind == .lock ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .font(ToggTheme.text(.lead, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(Circle().fill(DSColor.info.opacity(0.85)))
                        .scaleEffect(0.8 + 0.3 * (kind == .lock ? frame.mirrorFold : 1 - frame.mirrorFold))
                        .position(v)
                }
            }
        }
    }
}

/// Fotoğrafta far/stop ve ayna noktalarını bir kez işaretleme ekranı.
struct LockEffectMarkingSheet: View {
    let image: UIImage
    let vin: String
    let source: LockEffectMarkerStore.Source

    @Environment(\.dismiss) private var dismiss
    @State private var markers: LockEffectMarkers
    @State private var mode: LockEffectMarkers.Kind = .light

    init(image: UIImage, vin: String, source: LockEffectMarkerStore.Source) {
        self.image = image
        self.vin = vin
        self.source = source
        let size = image.size
        _markers = State(initialValue: LockEffectMarkerStore.valid(vin: vin, source: source, imageSize: size)
                         ?? LockEffectMarkers(imageWidth: Double(size.width), imageHeight: Double(size.height)))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Picker("Nokta", selection: $mode) {
                    Text("Far / stop (\(markers.lights.count)/\(LockEffectMarkers.maxLights))").tag(LockEffectMarkers.Kind.light)
                    Text("Ayna (\(markers.mirrors.count)/\(LockEffectMarkers.maxMirrors))").tag(LockEffectMarkers.Kind.mirror)
                }
                .pickerStyle(.segmented)

                Text("Fotoğrafta farlara ve stoplara (en çok 4), aynalara (en çok 2) dokun. Aynı noktaya tekrar dokunmak siler.")
                    .font(.footnote).foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GeometryReader { geo in
                    ZStack {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                        ForEach(Array(markers.lights.enumerated()), id: \.offset) { _, p in
                            dot(p, color: Color(red: 1.0, green: 0.62, blue: 0.1), icon: "light.beacon.max.fill", size: geo.size)
                        }
                        ForEach(Array(markers.mirrors.enumerated()), id: \.offset) { _, p in
                            dot(p, color: DSColor.info, icon: "arrow.down.right.and.arrow.up.left", size: geo.size)
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(SpatialTapGesture().onEnded { value in
                        if let p = LockEffectMarkers.imagePoint(value.location, imageSize: image.size, viewSize: geo.size) {
                            markers.toggle(mode, at: p)
                        }
                    })
                }

                HStack {
                    Button("Temizle", role: .destructive) {
                        markers.lights.removeAll()
                        markers.mirrors.removeAll()
                    }
                    Spacer()
                    Button("Önizle") {
                        LockEffectMarkerStore.save(markers, vin: vin, source: source)
                        LockEffectTrigger.shared.markersRevision += 1
                        LockEffectTrigger.shared.fire(.lock, preview: true)
                    }
                }
                .frame(minHeight: 44)
            }
            .padding()
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle("Efekt noktaları")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        LockEffectMarkerStore.save(markers, vin: vin, source: source)
                        LockEffectTrigger.shared.markersRevision += 1
                        dismiss()
                    }
                }
            }
        }
    }

    private func dot(_ p: LockEffectMarkers.Point, color: Color, icon: String, size: CGSize) -> some View {
        Group {
            if let v = LockEffectMarkers.viewPoint(p, imageSize: image.size, viewSize: size, fill: false) {
                Image(systemName: icon)
                    .font(ToggTheme.text(.caption, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(color))
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .position(v)
            }
        }
    }
}

/// Kullanıcının içe aktardığı kilitleme/açma videosunu doğrulanan kilit
/// değişikliğinde bir kez, sessiz oynatır; bitince fotoğrafa döner.
struct LockEffectVideoOverlay: View {
    let vin: String
    let fill: Bool

    @ObservedObject private var trigger = LockEffectTrigger.shared
    @State private var player: AVPlayer?
    /// Bu katmanın başlattığı son istek (aynı istek iki kez oynamasın).
    @State private var startedID: Int?

    var body: some View {
        ZStack {
            if let player {
                PlayerLayerView(player: player, fill: fill)
                    .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger.request?.id) { _, _ in start() }
        // Katman, istek verildikten SONRA ekrana geldiyse (ör. bekletilen
        // efekt uygulama açılırken, kart henüz kurulmadan oynatıldı) onChange
        // tetiklenmez; görünür olunca etkin isteği kendisi başlatır.
        .onAppear { start() }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { note in
            guard let item = note.object as? AVPlayerItem, item === player?.currentItem else { return }
            withAnimation(.easeOut(duration: 0.4)) { player = nil }
        }
    }

    private func start() {
        guard let request = trigger.request, request.id != startedID,
              let url = LockEffectVideo.existing(kind: request.kind, vin: vin) else { return }
        startedID = request.id
        let p = AVPlayer(url: url)
        p.isMuted = true
        p.preventsDisplaySleepDuringVideoPlayback = false
        withAnimation(.easeIn(duration: 0.2)) { player = p }
        p.play()
    }
}

private struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    let fill: Bool

    final class LayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer? { layer as? AVPlayerLayer }
    }

    func makeUIView(context: Context) -> LayerView {
        let v = LayerView()
        v.backgroundColor = .clear
        v.playerLayer?.player = player
        v.playerLayer?.videoGravity = fill ? .resizeAspectFill : .resizeAspect
        return v
    }

    func updateUIView(_ uiView: LayerView, context: Context) {
        uiView.playerLayer?.player = player
    }
}

/// Fotoğraflar'dan seçilen videoyu geçici dosyaya kopyalar.
struct LockEffectVideoFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { file in
            SentTransferredFile(file.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let copy = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }

    /// Doğrular ve kalıcı yere kurar; kullanıcıya gösterilecek sonucu döner.
    @MainActor
    static func importVideo(_ item: PhotosPickerItem, kind: LockEffect.Kind, vin: String) async -> String {
        do {
            guard let file = try await item.loadTransferable(type: LockEffectVideoFile.self) else {
                return "Video alınamadı."
            }
            defer { try? FileManager.default.removeItem(at: file.url) }
            let asset = AVURLAsset(url: file.url)
            let duration = try? await asset.load(.duration).seconds
            let bytes = (try? FileManager.default.attributesOfItem(atPath: file.url.path)[.size] as? NSNumber)?.int64Value
            if let reason = LockEffectVideo.rejection(duration: duration, bytes: bytes) { return reason }
            try LockEffectVideo.install(from: file.url, kind: kind, vin: vin)
            LockEffectTrigger.shared.videosRevision += 1
            return "\(kind.title) videosu kaydedildi."
        } catch {
            return "Video kaydedilemedi: \(error.localizedDescription)"
        }
    }
}

/// Kaydedilen kilitleme/açma videolarını izleme, yer değiştirme ve kaldırma.
/// İçe aktarmadan hemen sonra açılır: kullanıcı doğru videoyu seçtiğini görür.
struct LockEffectVideosSheet: View {
    let vin: String
    /// Az önce kaydedilen tür (varsa üstte doğrulama notu gösterilir).
    var justImported: LockEffect.Kind? = nil

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var trigger = LockEffectTrigger.shared
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    let _ = trigger.videosRevision
                    if let justImported {
                        Text("\(justImported.title) videosu kaydedildi. Aşağıda izleyip doğru yere konduğunu kontrol et; yanlışsa \"Yer değiştir\"e dokun.")
                            .font(.footnote).foregroundStyle(DSColor.info)
                    }
                    if LockEffectVideo.identical(vin: vin) {
                        Label("İki video aynı. Kilitleme ve açma için farklı videolar seç.", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote.weight(.semibold)).foregroundStyle(DSColor.warning)
                    }
                    videoSection(.lock, title: "Kilitleme videosu", hint: "Kilit doğrulanınca oynar · sonunda kilitli görünmeli")
                    videoSection(.unlock, title: "Açma videosu", hint: "Kilit açılışı doğrulanınca oynar · sonunda açık görünmeli")
                    videoSection(.trunkOpen, title: "Bagaj açma videosu", hint: "Bagaj açıldığı bildirilince oynar")
                    videoSection(.trunkClose, title: "Bagaj kapama videosu", hint: "Bagaj kapandığı bildirilince oynar")
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(DSColor.negative)
                    }
                    HStack {
                        Button {
                            do {
                                try LockEffectVideo.swap(vin: vin)
                                trigger.videosRevision += 1
                            } catch {
                                errorText = "Yer değiştirilemedi: \(error.localizedDescription)"
                            }
                        } label: {
                            Label("Kilit videolarını yer değiştir", systemImage: "arrow.left.arrow.right")
                                .frame(minHeight: 44)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            LockEffectVideo.remove(vin: vin)
                            trigger.videosRevision += 1
                            dismiss()
                        } label: {
                            Label("Videoları kaldır", systemImage: "trash").frame(minHeight: 44)
                        }
                    }
                    Text("Videolar yalnız bu telefonda saklanır.")
                        .font(.caption2).foregroundStyle(DSColor.muted)
                }
                .padding()
            }
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle("Efekt videoları")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Tamam") { dismiss() } }
            }
        }
    }

    @ViewBuilder
    private func videoSection(_ kind: LockEffect.Kind, title: String, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: kind.iconName)
                    .foregroundStyle(kind.effectColor)
                Text(title).font(.headline).foregroundStyle(.white)
            }
            if let url = LockEffectVideo.existing(kind: kind, vin: vin) {
                LoopingVideoPreview(url: url)
                    .id("\(url.path)-\(trigger.videosRevision)")
                    .aspectRatio(16 / 9.5, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(hint).font(.caption2).foregroundStyle(DSColor.muted)
            } else {
                Text("Video yok — bu durumda fotoğraf parıltı efekti oynar.")
                    .font(.footnote).foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.surfaceVariant))
            }
        }
    }
}

/// Sessiz, döngüde oynayan önizleme (kontrol çubuğu yok).
private struct LoopingVideoPreview: View {
    let url: URL
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?

    var body: some View {
        ZStack {
            Color.black
            if let player { PlayerLayerView(player: player, fill: false) }
        }
        .onAppear {
            let p = AVQueuePlayer()
            p.isMuted = true
            looper = AVPlayerLooper(player: p, templateItem: AVPlayerItem(url: url))
            player = p
            p.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
            looper = nil
        }
    }
}

extension LockEffect {
    /// Sinyal/dörtlü rengi: her iki yönde turuncu.
    static var signalColor: Color {
        Color(red: signalTint.red, green: signalTint.green, blue: signalTint.blue)
    }
}

extension LockEffect.Kind {
    /// Kullanıcıya görünen ad ("Kilitleme", "Bagaj açma"…).
    var title: String {
        switch self {
        case .lock: return "Kilitleme"
        case .unlock: return "Açma"
        case .trunkOpen: return "Bagaj açma"
        case .trunkClose: return "Bagaj kapama"
        }
    }

    /// Olay metni (durum satırı).
    var eventText: String {
        switch self {
        case .lock: return "Kilitlendi"
        case .unlock: return "Kilit açıldı"
        case .trunkOpen: return "Bagaj açıldı"
        case .trunkClose: return "Bagaj kapandı"
        }
    }

    /// Son durum ikonu (iOS 16 SF Symbols).
    var iconName: String {
        switch self {
        case .lock: return "lock.fill"
        case .unlock: return "lock.open.fill"
        case .trunkOpen: return "arrow.up.square.fill"
        case .trunkClose: return "arrow.down.square.fill"
        }
    }

    /// Efekt rengi: kilitleme kırmızı, açma yeşil (Core/LockEffect.tint).
    var effectColor: Color {
        let t = LockEffect.tint(self)
        return Color(red: t.red, green: t.green, blue: t.blue)
    }
}
