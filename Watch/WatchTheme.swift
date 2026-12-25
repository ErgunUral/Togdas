import SwiftUI

/// Watch uygulaması görsel token'ları. iPhone "Kurumsal" paletiyle
/// (DashboardTheme.corporate) hizalı; watchOS'ta SwiftUI semantik stiller
/// sınırlı olduğundan değerler burada tek kaynakta tutulur. Tüm watch
/// view'ları bu token'ları kullanmalıdır (hardcoded renk/boşluk/yarıçap yasak).
///
/// Tipografi: iOS `ToggText` ölçeğinin watch karşılığı — Dynamic Type
/// desteği için semantik `.system(.style, ...)` tabanlıdır. Yalnız kadran
/// saati (64) ve değer fontu gibi tasarım kritik roller sabit kalır.
enum WatchTheme {
    // MARK: - Renkler (iPhone kurumsal paletiyle birebir)
    /// Premium vurgu: yumuşak champagne gold.
    static let accent = Color(red: 0xD9 / 255, green: 0xB2 / 255, blue: 0x6F / 255)
    static let positive = Color(red: 0x00 / 255, green: 0xE6 / 255, blue: 0x76 / 255)
    static let warning = Color(red: 0xFF / 255, green: 0x91 / 255, blue: 0x00 / 255)
    static let negative = Color(red: 0xFF / 255, green: 0x3D / 255, blue: 0x00 / 255)
    static let info = Color(red: 0x00 / 255, green: 0xA3 / 255, blue: 0xFF / 255)
    /// Nötr metin: kurumsal muted #A7B4C6.
    static let muted = Color(red: 0xA7 / 255, green: 0xB4 / 255, blue: 0xC6 / 255)
    static let primary = Color.white
    /// Premium siyah zemin.
    static let background = Color(red: 0x06 / 255, green: 0x07 / 255, blue: 0x08 / 255)
    /// Graphite kart yüzeyi.
    static let surface = Color(red: 0x11 / 255, green: 0x13 / 255, blue: 0x15 / 255)
    /// İkincil graphite yüzey.
    static let surfaceVariant = Color(red: 0x1A / 255, green: 0x1D / 255, blue: 0x20 / 255)
    /// Yükseltilmiş premium yüzey.
    static let surfaceElevated = Color(red: 0x23 / 255, green: 0x27 / 255, blue: 0x2B / 255)
    /// İnce graphite kenarlık.
    static let outline = Color(red: 0x34 / 255, green: 0x38 / 255, blue: 0x3D / 255)
    /// Yumuşak ayırıcı.
    static let outlineSubtle = Color(red: 0x26 / 255, green: 0x29 / 255, blue: 0x2D / 255)

    // MARK: - Boşluk token'ları
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let sm: CGFloat = 6
    static let md: CGFloat = 8
    static let lg: CGFloat = 12

    // MARK: - Yarıçap token'ları
    static let row: CGFloat = 8
    static let card: CGFloat = 18
    static let sheet: CGFloat = 22

    // MARK: - İkon / tasarım ölçüleri
    static let iconSmall: CGFloat = 10
    static let iconMedium: CGFloat = 14
    static let iconLarge: CGFloat = 28
    /// Hero kilit halkası çapı (tasarım değeri).
    static let heroRing: CGFloat = 68
    /// Komut karosu asgari yüksekliği (dokunma hedefi ≥ 44 pt).
    static let commandTileHeight: CGFloat = 76
    /// Birincil buton yüksekliği.
    static let primaryButtonHeight: CGFloat = 44

    // MARK: - Tipografi rolleri (ToggText ölçeğinin watch karşılığı)
    /// Kadran saati: tasarım kritik sabit değer.
    static let fontDisplay = Font.system(size: 64, weight: .bold, design: .rounded)
    /// Kart başlığı / ana durum (ToggText.headline → body / weight bold).
    static let fontHeadline = Font.system(.headline, weight: .bold)
    /// Hero ikonu (ToggText.title → title3).
    static let fontTitle = Font.system(.title, weight: .semibold)
    /// Komut karo ikonu.
    static let fontTitle2 = Font.system(.title2)
    /// Metrik karo değeri: tasarım kritik rounded değer (15 → subheadline).
    static let fontValue = Font.system(.subheadline, design: .rounded, weight: .semibold)
    /// Bölüm başlığı / küçük semibold etiket (micro).
    static let fontSection = Font.system(.caption2, weight: .semibold)
    /// Mikro rozet (bold).
    static let fontMicro = Font.system(.caption2, weight: .semibold)
    /// Küçük etiket (medium).
    static let fontLabel = Font.system(.caption2, weight: .medium)
    /// Açıklama satırı (regular).
    static let fontDetail = Font.system(.caption2)
    /// Yardımcı metin (caption → footnote).
    static let fontCaption = Font.system(.caption)
    /// Semibold yardımcı metin.
    static let fontCaptionSemibold = Font.system(.caption, weight: .semibold)
    /// Alt başlık semibold (footnote).
    static let fontFootnoteSemibold = Font.system(.footnote, weight: .semibold)
    /// Alt başlık bold (durum satırı).
    static let fontFootnoteBold = Font.system(.footnote, weight: .bold)
}
