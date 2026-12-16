// Tek mikrofon sahibi. Dikte kaydı ve Toggy dinleyicisi bu servise abone olur; oturum
// kurulumu, motor ve rota yönetimi burada tek yerde yapılır. Abone kalmayınca mikrofon
// ve ses oturumu kapanır. Ses tamponları gerçek zamanlı iş parçacığında, kilitli bir
// dağıtıcı üzerinden abonelere iletilir.

import AVFoundation
import Foundation

enum AudioCaptureError: Error {
    case inputUnavailable
}

@MainActor
final class AudioCapture {
    static let shared = AudioCapture()
    typealias Consumer = @Sendable (AVAudioPCMBuffer) -> Void

    private let engine = AVAudioEngine()
    private let hub = AudioTapHub()
    private var running = false

    var isRunning: Bool { running }

    /// Aboneliği ekler; ilk abonede motoru başlatır. Dönen kimlikle `unsubscribe` çağrılır.
    func subscribe(_ consumer: @escaping Consumer) throws -> UUID {
        let id = UUID()
        hub.add(id, consumer)
        if !running {
            do {
                try start()
            } catch {
                hub.remove(id)
                throw error
            }
        }
        return id
    }

    func unsubscribe(_ id: UUID) {
        hub.remove(id)
        if hub.isEmpty { stop() }
    }

    private func start() throws {
        let session = AVAudioSession.sharedInstance()
        // Ölçüm modu: giriş rotası kayıt boyunca dolu kalır (konsol kayıtlarıyla doğrulandı).
        try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
        try session.setActive(true, options: [])

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw AudioCaptureError.inputUnavailable
        }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: format, block: Self.tapBlock(hub: hub))
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw error
        }
        running = true
    }

    private func stop() {
        guard running else { return }
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        running = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated static func tapBlock(hub: AudioTapHub) -> AVAudioNodeTapBlock {
        { buffer, _ in
            hub.dispatch(buffer)
        }
    }
}

/// Ses iş parçacığından abonelere tampon dağıtır. Kilitli olduğu için iki iş parçacığı
/// arasında güvenlidir.
final class AudioTapHub: @unchecked Sendable {
    private let lock = NSLock()
    private var consumers: [UUID: AudioCapture.Consumer] = [:]

    var isEmpty: Bool {
        lock.lock(); defer { lock.unlock() }
        return consumers.isEmpty
    }

    func add(_ id: UUID, _ consumer: @escaping AudioCapture.Consumer) {
        lock.lock(); defer { lock.unlock() }
        consumers[id] = consumer
    }

    func remove(_ id: UUID) {
        lock.lock(); defer { lock.unlock() }
        consumers[id] = nil
    }

    func dispatch(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        let current = Array(consumers.values)
        lock.unlock()
        for consumer in current {
            consumer(buffer)
        }
    }
}

/// Dikte kaydını bir dosyaya yazar. Biçim ilk tamponda belirlenir.
final class CaptureFileWriter: @unchecked Sendable {
    private let lock = NSLock()
    private let url: URL
    private var file: AVAudioFile?

    init(url: URL) { self.url = url }

    func write(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); defer { lock.unlock() }
        guard let file = file ?? makeFile(for: buffer.format) else { return }
        try? file.write(from: buffer)
    }

    /// Dosyayı kapatır (AVAudioFile yıkımı yazmayı tamamlar).
    func close() {
        lock.lock(); defer { lock.unlock() }
        file = nil
    }

    private func makeFile(for format: AVAudioFormat) -> AVAudioFile? {
        let created = try? AVAudioFile(forWriting: url, settings: format.settings)
        file = created
        return created
    }
}

/// Kayıt sırasında konuşmanın başlangıç ve son ses anını izler. Ses iş parçacığından
/// beslenir; okuma ana iş parçacığında yapılır (kilitli).
final class VoiceActivityMeter: @unchecked Sendable {
    /// Bu seviyenin üstü konuşma sayılır (ortam gürültüsü ~0.002, konuşma ~0.04+).
    static let threshold: Float = 0.01
    private let lock = NSLock()
    private var first: Date?
    private var last: Date?

    var firstVoiceAt: Date? { lock.lock(); defer { lock.unlock() }; return first }
    var lastVoiceAt: Date? { lock.lock(); defer { lock.unlock() }; return last }

    func feed(_ buffer: AVAudioPCMBuffer, now: Date = Date()) {
        guard let data = buffer.floatChannelData?[0] else { return }
        var peak: Float = 0
        for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(data[i])) }
        guard peak >= Self.threshold else { return }
        lock.lock(); defer { lock.unlock() }
        if first == nil { first = now }
        last = now
    }
}
