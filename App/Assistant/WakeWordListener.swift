// "Toggy" uyandırma dinleyicisi. Yalnızca uygulama ön plandayken ve kullanıcı açtığında
// çalışır. Tanıma cihaz üstünde yapılır; ses dışarı gönderilmez ve kaydedilmez.
// Uyandırma sözcüğü duyulunca dinleyici durur ve çağırana bildirir.

import AVFoundation
import Foundation
import Speech

@MainActor
final class WakeWordListener: ObservableObject {
    @Published private(set) var isListening = false
    /// Uyandırma sözcüğü duyulduğunda; kalan soru metni (boş olabilir) ile çağrılır.
    var onWake: ((String) -> Void)?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "tr-TR"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var wantsListening = false
    private var restartTask: Task<Void, Never>?

    /// İzin ister ve dinlemeyi başlatır. İzin yoksa sessizce durur.
    func start() async {
        wantsListening = true
        guard !isListening else { return }
        guard await VoiceAssistant.requestSpeechAuthorization() == .authorized,
              await VoiceAssistant.requestMicrophonePermission(),
              let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            wantsListening = false
            return
        }
        beginSession()
    }

    func stop() {
        wantsListening = false
        restartTask?.cancel()
        restartTask = nil
        endSession()
    }

    private func beginSession() {
        guard wantsListening, let recognizer, recognizer.isAvailable else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        self.request = request

        let input = engine.inputNode
        input.removeTap(onBus: 0)
        let format = input.outputFormat(forBus: 0)
        // Giriş rotası boşken biçim geçersiz olur (örnekleme hızı 0); tap kurmak Objective-C
        // istisnası fırlatır ve uygulamayı kapatır. Bu durumda dinleme sonra yeniden denenir.
        guard format.sampleRate > 0, format.channelCount > 0 else {
            request.endAudio()
            self.request = nil
            scheduleRestart()
            return
        }
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.tapBlock(for: request))
        do {
            try AVAudioSession.sharedInstance().setCategory(.record, mode: .measurement, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
            engine.prepare()
            try engine.start()
        } catch {
            endSession()
            return
        }
        isListening = true

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let finished = (result?.isFinal ?? false) || error != nil
            Task { @MainActor in
                self?.handle(text: text, finished: finished)
            }
        }
    }

    private func handle(text: String?, finished: Bool) {
        guard isListening else { return }
        if let text, let remainder = WakeWordMatcher.remainder(after: text) {
            endSession()
            onWake?(remainder)
            return
        }
        if finished {
            endSession()
            scheduleRestart()
        }
    }

    /// Tanıma oturumları kendiliğinden kapanır; dinleme isteniyorsa yeniden başlar.
    private func scheduleRestart() {
        guard wantsListening else { return }
        restartTask?.cancel()
        restartTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard let self, !Task.isCancelled, self.wantsListening else { return }
            self.beginSession()
        }
    }

    // Ses tamponu geri çağrısı gerçek zamanlı ses iş parçacığında çalışır. Sınıf
    // @MainActor olduğu için closure burada yazılırsa ana aktöre bağlanır ve Swift 6
    // çalışma zamanı SIGTRAP ile çöker. Bu yüzden tampon bloğu nonisolated üretilir.
    nonisolated static func tapBlock(for request: SFSpeechAudioBufferRecognitionRequest) -> AVAudioNodeTapBlock {
        var count = 0
        return { buffer, _ in
            request.append(buffer)
            count += 1
            // Teşhis: motor tamponlarının gerçekten ses taşıyıp taşımadığını konsola yazar.
            if count % 40 == 1, let data = buffer.floatChannelData?[0] {
                var peak: Float = 0
                for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(data[i])) }
                print("[Wake] tampon \(count): tepe \(String(format: "%.4f", peak))")
            }
        }
    }

    private func endSession() {
        task?.cancel()
        task = nil
        request?.endAudio()
        request = nil
        if engine.isRunning {
            engine.stop()
        }
        engine.inputNode.removeTap(onBus: 0)
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
