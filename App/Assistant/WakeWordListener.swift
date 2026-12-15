// "Toggy" uyandırma dinleyicisi. Yalnızca uygulama ön plandayken ve kullanıcı açtığında
// çalışır. Mikrofonu kendisi açmaz: ortak AudioCapture servisine abone olur. Tanıma cihaz
// üstünde yapılır; ses dışarı gönderilmez ve kaydedilmez.

import AVFoundation
import Foundation
import Speech

/// Tanıma isteğini ses iş parçacığından kullanmak için kutu (istek nesnesi Sendable değil).
private final class RecognitionRequestBox: @unchecked Sendable {
    let request: SFSpeechAudioBufferRecognitionRequest
    init(_ request: SFSpeechAudioBufferRecognitionRequest) { self.request = request }
}

@MainActor
final class WakeWordListener: ObservableObject {
    @Published private(set) var isListening = false
    /// Uyandırma sözcüğü duyulduğunda; kalan soru metni (boş olabilir) ile çağrılır.
    var onWake: ((String) -> Void)?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "tr-TR"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var subscription: UUID?
    private var wantsListening = false
    private var restartTask: Task<Void, Never>?
    /// Tanıma oturumunu periyodik olarak yeniler: sessizlikte sonuç üretmeyen oturum
    /// kendiliğinden kapanmayabiliyordu (günlükte dinleme başladı ama sonuç gelmedi).
    private var rotateTask: Task<Void, Never>?

    /// İzin ister ve dinlemeyi başlatır. İzin yoksa sessizce durur.
    func start() async {
        wantsListening = true
        guard !isListening else { return }
        let speechStatus = await VoiceAssistant.requestSpeechAuthorization()
        let micOK = await VoiceAssistant.requestMicrophonePermission()
        guard speechStatus == .authorized, micOK, let recognizer, recognizer.isAvailable,
              recognizer.supportsOnDeviceRecognition else {
            VoiceLog.debug("wake: başlatılamadı (konuşma izni=\(speechStatus.rawValue), mikrofon=\(micOK), tanıyıcı=\(recognizer?.isAvailable ?? false))")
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
        guard wantsListening, let recognizer, recognizer.isAvailable else {
            VoiceLog.debug("wake: oturum açılmadı (tanıyıcı hazır değil)")
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        self.request = request

        let box = RecognitionRequestBox(request)
        do {
            subscription = try AudioCapture.shared.subscribe { buffer in
                box.request.append(buffer)
            }
        } catch {
            VoiceLog.debug("wake: mikrofon aboneliği başarısız: \(error.localizedDescription)")
            // Giriş kullanılamıyor (örn. rota boş): çökme yerine kısa süre sonra yeniden dene.
            self.request = nil
            scheduleRestart()
            return
        }
        isListening = true
        VoiceLog.debug("wake: dinleme başladı")
        rotateTask?.cancel()
        rotateTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard let self, !Task.isCancelled, self.wantsListening, self.isListening else { return }
            VoiceLog.debug("wake: oturum yenileniyor")
            self.endSession()
            self.scheduleRestart()
        }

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
        if let text { VoiceLog.debug("wake: duyulan \"\(text)\" final=\(finished)") }
        if let text, let remainder = WakeWordMatcher.remainder(after: text) {
            VoiceLog.debug("wake: uyandı, soru: \"\(remainder)\"")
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

    private func endSession() {
        rotateTask?.cancel()
        rotateTask = nil
        task?.cancel()
        task = nil
        request?.endAudio()
        request = nil
        if let id = subscription {
            AudioCapture.shared.unsubscribe(id)
            subscription = nil
        }
        isListening = false
    }
}
