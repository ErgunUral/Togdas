// Toggy: Asistan'ın sanal yüzü. Tüm çizim SwiftUI şekilleriyle yapılır (görsel
// varlık yok). Konuşurken ağız hareket eder, düşünürken kafa eğilir ve baloncuk
// belirir, dinlerken gözler açılır. Azaltılmış hareket açıkken salınım durur.

import SwiftUI

struct ToggyView: View {
    let mood: ToggyMood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            face(at: t)
        }
        .frame(width: 150, height: 150)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mood.statusText)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func face(at t: TimeInterval) -> some View {
        let blinking = t.truncatingRemainder(dividingBy: 4.0) < 0.12
        let eyeHeight: CGFloat = blinking ? 2 : (mood == .listening ? 20 : 14)
        let eyeOffsetY: CGFloat = mood == .thinking ? -6 : 0
        let mouthOpen: CGFloat = mood == .speaking ? CGFloat(0.5 + 0.5 * sin(t * 14)) : 0
        let mouthHeight: CGFloat = 4 + 16 * mouthOpen
        let bob: CGFloat = reduceMotion ? 0 : (mood == .speaking ? CGFloat(sin(t * 6)) * 3 : CGFloat(sin(t * 2)) * 2)
        let tilt: Double = mood == .thinking ? -8 : 0
        let dotPhase = Int(t * 2.5) % 3

        return ZStack {
            // Baş
            Circle()
                .fill(LinearGradient(colors: [DSColor.accent, DSColor.accentSoft],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 120, height: 120)
                .shadow(color: DSColor.accent.opacity(0.35), radius: 12)

            // Gözler
            HStack(spacing: 26) {
                Capsule().fill(Color.black.opacity(0.85)).frame(width: 12, height: eyeHeight)
                Capsule().fill(Color.black.opacity(0.85)).frame(width: 12, height: eyeHeight)
            }
            .offset(y: -10 + eyeOffsetY)

            // Ağız
            Capsule()
                .fill(Color.black.opacity(0.85))
                .frame(width: mood == .speaking ? 30 : 22, height: mouthHeight)
                .offset(y: 20)

            // Düşünme baloncuğu
            if mood == .thinking {
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(DSColor.accent)
                            .frame(width: 7, height: 7)
                            .opacity(index == dotPhase ? 1 : 0.3)
                    }
                }
                .padding(8)
                .background(Capsule().fill(DSColor.surfaceVariant))
                .offset(x: 62, y: -62)
            }
        }
        .rotationEffect(.degrees(tilt))
        .offset(y: bob)
        .frame(width: 150, height: 150)
    }
}
