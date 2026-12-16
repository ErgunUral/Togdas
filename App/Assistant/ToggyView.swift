// Toggy: Asistan'ın sanal yüzü. Tüm çizim SwiftUI şekilleriyle yapılır (görsel varlık yok).
// Duruma göre mimik değişir: bekleme (yumuşak gülümseme, ara sıra bakış ve göz kırpma),
// dinleme (kaşlar kalkık, gözler açık, kafa hafif öne), düşünme (bakış yukarı, kaşlar
// çatık, üç nokta), konuşma (ağız ses ritmiyle açılır, yanaklar hafif pembeleşir).
// Azaltılmış hareket açıkken salınım ve bakış hareketi durur.

import SwiftUI

struct ToggyView: View {
    let mood: ToggyMood
    /// Yanıta bağlı kısa tepki; nil ise yüz yalnızca duruma (mood) göre çizilir.
    var reaction: ToggyReaction? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { context in
            face(at: context.date.timeIntervalSinceReferenceDate)
        }
        .frame(width: 160, height: 160)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mood.statusText)
        .accessibilityAddTraits(.updatesFrequently)
    }

    // MARK: - Yüz

    private func face(at t: TimeInterval) -> some View {
        let motion = reduceMotion ? 0.0 : 1.0
        let breath = CGFloat(sin(t * 1.6)) * 1.5 * CGFloat(motion)
        let bob: CGFloat = mood == .speaking
            ? CGFloat(sin(t * 7)) * 2.5 * CGFloat(motion)
            : breath
        let tilt: Double = {
            if reaction == .confused { return 6 * motion }
            switch mood {
            case .thinking: return -7 * motion
            case .listening: return 3 * motion
            default: return 0
            }
        }()
        let scale: CGFloat = (mood == .listening || reaction == .attentive) ? 1.04 : 1.0
        let blinking = isBlinking(t)
        let gaze = gazeOffset(t)
        let mouth = mouthAmount(t)

        return ZStack {
            // Hafif dış parlama
            Circle()
                .fill(DSColor.accent.opacity(mood == .speaking ? 0.35 : 0.18))
                .frame(width: 150, height: 150)
                .blur(radius: 14)

            // Baş
            Circle()
                .fill(RadialGradient(colors: [DSColor.accentSoft, DSColor.accent],
                                     center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 4, endRadius: 80))
                .frame(width: 120, height: 120)
                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))

            // Yanaklar
            HStack(spacing: 54) {
                Circle().fill(Color.pink.opacity(cheekOpacity)).frame(width: 13, height: 9)
                Circle().fill(Color.pink.opacity(cheekOpacity)).frame(width: 13, height: 9)
            }
            .offset(y: 12)

            // Kaşlar
            HStack(spacing: 26) {
                brow(isLeft: true)
                brow(isLeft: false)
            }
            .offset(y: -28)

            // Gözler (parıltılı)
            HStack(spacing: 26) {
                eye(blinking: blinking)
                eye(blinking: blinking)
            }
            .offset(x: gaze.width, y: -9 + gaze.height)

            // Ağız
            mouthShape(amount: mouth)
                .offset(y: 22)
        }
        .scaleEffect(scale)
        .rotationEffect(.degrees(tilt))
        .offset(y: bob)
        .frame(width: 160, height: 160)
        .animation(.easeInOut(duration: 0.25), value: mood)
    }

    private var cheekOpacity: Double {
        switch mood {
        case .speaking: return 0.35
        case .listening: return 0.15
        default: return 0.22
        }
    }

    // MARK: - Parçalar

    private func eye(blinking: Bool) -> some View {
        let height: CGFloat
        if let reaction {
            switch reaction {
            case .happy: height = blinking ? 2 : 9
            case .sad: height = blinking ? 2 : 12
            case .attentive: height = blinking ? 2 : 24
            case .confused: height = blinking ? 2 : 14
            }
        } else {
            switch mood {
            case .listening: height = blinking ? 2 : 22
            case .thinking: height = blinking ? 2 : 13
            default: height = blinking ? 2 : 16
            }
        }
        return ZStack(alignment: .topLeading) {
            Capsule()
                .fill(Color.black.opacity(0.88))
                .frame(width: 13, height: height)
            if !blinking {
                Circle()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 4, height: 4)
                    .offset(x: 3, y: 3)
            }
        }
        .frame(width: 13, height: 22)
    }

    private func brow(isLeft: Bool) -> some View {
        var y: CGFloat = 0
        var angle: Double = 0
        if let reaction {
            (y, angle) = browPose(for: reaction, isLeft: isLeft)
        } else {
            switch mood {
            case .listening:
                y = -5
            case .thinking:
                // Bir kaş yukarı, diğeri çatık: düşünceli bakış.
                y = isLeft ? -4 : 1
                angle = isLeft ? -10 : 12
            case .speaking:
                y = -2
            case .idle:
                angle = 0
            }
        }
        return Capsule()
            .fill(Color.black.opacity(0.55))
            .frame(width: 16, height: 3.5)
            .rotationEffect(.degrees(angle))
            .offset(y: y)
    }

    /// Tepkiye göre kaş konumu (yukarı/aşağı) ve eğimi.
    private func browPose(for reaction: ToggyReaction, isLeft: Bool) -> (CGFloat, Double) {
        switch reaction {
        case .happy: return (-3, 0)
        case .confused: return isLeft ? (-5, -12) : (1, 8)
        case .sad: return (-1, isLeft ? 14 : -14)
        case .attentive: return (-9, 0)
        }
    }

    @ViewBuilder
    private func mouthShape(amount: CGFloat) -> some View {
        if let reaction {
            reactionMouth(reaction)
        } else {
            switch mood {
            case .idle:
                Smile(curve: 0.55)
                    .stroke(Color.black.opacity(0.85), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .frame(width: 30, height: 14)
            case .listening:
                Circle()
                    .stroke(Color.black.opacity(0.85), lineWidth: 3)
                    .frame(width: 12, height: 12)
            case .thinking:
                Capsule()
                    .fill(Color.black.opacity(0.75))
                    .frame(width: 12, height: 3)
                    .offset(x: 4)
            case .speaking:
                Capsule()
                    .fill(Color.black.opacity(0.88))
                    .frame(width: 26 + 6 * amount, height: 4 + 17 * amount)
            }
        }
    }

    @ViewBuilder
    private func reactionMouth(_ reaction: ToggyReaction) -> some View {
        switch reaction {
        case .happy:
            Smile(curve: 0.9)
                .stroke(Color.black.opacity(0.85), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 36, height: 16)
        case .confused:
            Capsule()
                .fill(Color.black.opacity(0.75))
                .frame(width: 12, height: 3)
                .rotationEffect(.degrees(-12))
                .offset(x: 4)
        case .sad:
            Smile(curve: -0.5)
                .stroke(Color.black.opacity(0.85), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .frame(width: 30, height: 14)
        case .attentive:
            Circle()
                .stroke(Color.black.opacity(0.85), lineWidth: 3)
                .frame(width: 14, height: 14)
        }
    }

    // MARK: - Hareket

    /// Göz kırpma: yaklaşık 4 saniyede bir, bazen çift kırpma. Duruma göre sıklık değişir.
    private func isBlinking(_ t: TimeInterval) -> Bool {
        let period: Double = mood == .listening ? 6.0 : 3.8
        let phase = t.truncatingRemainder(dividingBy: period)
        if phase < 0.12 { return true }
        // Çift kırpma: kısa bir gecikmeyle ikinci kırpma.
        return phase > 0.3 && phase < 0.4 && Int(t / period) % 3 == 0
    }

    /// Bakış: beklemede ara sıra sağa-sola, düşünürken yukarı-sola.
    private func gazeOffset(_ t: TimeInterval) -> CGSize {
        if reduceMotion { return mood == .thinking ? CGSize(width: -3, height: -4) : .zero }
        switch mood {
        case .thinking:
            return CGSize(width: -4, height: -4)
        case .idle:
            return CGSize(width: CGFloat(sin(t * 0.35)) * 3, height: 0)
        default:
            return .zero
        }
    }

    /// Konuşurken ağız açıklığı: birden çok sinüsün toplamı, gerçek konuşmaya benzer düzensizlikte.
    private func mouthAmount(_ t: TimeInterval) -> CGFloat {
        guard mood == .speaking else { return 0 }
        let wave = 0.5 + 0.25 * sin(t * 13) + 0.2 * sin(t * 21 + 1.3) + 0.1 * sin(t * 5.5)
        return CGFloat(min(1, max(0.1, wave)))
    }
}

/// Gülümseme eğrisi: curve > 0 gülümseme, < 0 somurtma.
private struct Smile: Shape {
    var curve: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let mid = rect.midY
        path.move(to: CGPoint(x: rect.minX, y: mid - rect.height * 0.25))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: mid - rect.height * 0.25),
                          control: CGPoint(x: rect.midX, y: mid + rect.height * curve))
        return path
    }
}
