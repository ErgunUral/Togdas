// "Toggy" uyandırma sözcüğü eşleştirmesi (saf mantık). Yanlış uyandırmayı azaltmak
// için kısa denemeler ("togg" gibi) kabul edilmez; yalnızca beş harfli ve daha uzun
// yakın yazılışlar kabul edilir.

import Foundation

enum WakeWordMatcher {
    static let wake = "toggy"
    /// Türkçe konuşma tanımanın sık ürettiği yazılışlar.
    static let knownVariants: Set<String> = ["toggy", "toggi", "togy", "toggie", "togi", "dogg", "doggy", "doggie", "dogi"]

    /// Metinde uyandırma sözcüğü var mı?
    static func detects(_ raw: String) -> Bool {
        wakeIndex(in: tokens(raw)) != nil
    }

    /// Uyandırma sözcüğünden sonraki soru metni (normalize edilmiş). Yoksa nil.
    static func remainder(after raw: String) -> String? {
        let words = tokens(raw)
        guard let index = wakeIndex(in: words) else { return nil }
        return words[(index + 1)...].joined(separator: " ")
    }

    private static func tokens(_ raw: String) -> [String] {
        VoiceCommandParser.normalize(raw)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    private static func wakeIndex(in words: [String]) -> Int? {
        words.firstIndex { word in
            if knownVariants.contains(word) { return true }
            // Beş harf ve üzeri: en fazla bir harf farkı ("toggy" ↔ "toogy").
            return word.count >= 5 && levenshtein(word, wake) <= 1
        }
    }

    static func levenshtein(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            previous = current
        }
        return previous[b.count]
    }
}
