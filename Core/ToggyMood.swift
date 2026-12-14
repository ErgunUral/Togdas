// Toggy sanal asistanın ruh hali (saf mantık). Görünüm bu durumu çizer.
// Öncelik: konuşma > düşünme > dinleme > bekleme.

import Foundation

enum ToggyMood: Equatable {
    case idle
    case listening
    case thinking
    case speaking

    /// Ekranda okunacak durum metni (VoiceOver için de kullanılır).
    var statusText: String {
        switch self {
        case .idle: return "Toggy hazır"
        case .listening: return "Toggy dinliyor"
        case .thinking: return "Toggy düşünüyor"
        case .speaking: return "Toggy konuşuyor"
        }
    }
}

enum ToggyStateMapper {
    static func mood(isListening: Bool, isThinking: Bool, isSpeaking: Bool) -> ToggyMood {
        if isSpeaking { return .speaking }
        if isThinking { return .thinking }
        if isListening { return .listening }
        return .idle
    }
}
