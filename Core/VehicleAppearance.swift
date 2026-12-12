import Foundation

/// Araç görünümü: boya rengi ve paketlenen resmî renk render'ının seçimi.
///
/// Resmî uygulama görseli sunucudan fotoğraf olarak almıyor. Öncelik:
/// araç listesindeki boya adı (`Gemlik`, `color4`, `edition`), en son
/// `VehicleInfo.color`.
/// `VehicleInfo.color` kaba bir kod olabiliyor (`BLUE`) ve gerçek boyayla
/// uyuşmayabiliyor; liste rengi onu ezer.
struct VehicleAppearance: Equatable, Codable {
    let model: String?
    /// Çözüm için kullanılan ham renk. Liste rengi varsa o, yoksa info.
    let color: String?
    let manufacture: String?
    let edition: String?
    /// Araç listesinden gelen boya adı. Varsa `VehicleInfo.color`'ı ezer.
    let listColor: String?
    /// `VehicleInfo` kök `color` değeri. Liste varken görsele bağlanmaz.
    let infoColor: String?
    let colorSource: String?

    init(
        model: String?,
        color: String?,
        manufacture: String?,
        edition: String? = nil,
        listColor: String? = nil,
        infoColor: String? = nil,
        colorSource: String? = nil
    ) {
        self.model = model
        self.color = color
        self.manufacture = manufacture
        self.edition = edition
        self.listColor = listColor
        self.infoColor = infoColor
        self.colorSource = colorSource
    }

    var isEmpty: Bool { model == nil && color == nil && manufacture == nil && listColor == nil }

    /// `VehicleInfo` kökünden (telemetry dışı) model/renk/üretici okur.
    /// Değerler PII değildir; VIN okunmaz.
    static func parse(vehicleInfo data: Data) -> VehicleAppearance? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        func text(_ key: String) -> String? {
            let raw: String?
            if let value = root[key] as? String {
                raw = value
            } else if let value = root[key] as? NSNumber {
                raw = value.stringValue
            } else {
                raw = nil
            }
            guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !trimmed.isEmpty else { return nil }
            return trimmed
        }
        let appearance = VehicleAppearance(
            model: text("model"),
            color: text("color"),
            manufacture: text("manufacture"),
            edition: text("edition"),
            infoColor: text("color")
        )
        return appearance.isEmpty ? nil : appearance
    }

    /// Kayıtlı liste dururken `VehicleInfo` alanlarını işler.
    /// Liste rengi korunur; info yalnız boşluğu doldurur.
    static func merging(saved: VehicleAppearance?, info: VehicleAppearance) -> VehicleAppearance {
        let listColor = saved?.listColor
        let edition = saved?.edition ?? info.edition
        let model = info.model ?? saved?.model
        let resolved = listColor ?? info.color ?? saved?.color
        let source: String?
        if listColor != nil {
            source = "list"
        } else if info.color != nil {
            source = "info"
        } else {
            source = saved?.colorSource
        }
        return VehicleAppearance(
            model: model,
            color: resolved,
            manufacture: info.manufacture ?? saved?.manufacture,
            edition: edition,
            listColor: listColor,
            infoColor: info.color ?? saved?.infoColor,
            colorSource: source
        )
    }

    /// Paketteki görsel dosyasının uzantısız adı.
    /// Öncelik: araç listesindeki boya > info rengi. Eşleşmeyen koda
    /// rastgele görsel bağlanmaz (yanlış renk, renk yokluğundan kötüdür).
    var imageName: String? {
        for candidate in [listColor, color] {
            guard let candidate,
                  let file = Self.file(color: candidate, model: model, edition: edition),
                  Self.knownImageNames.contains(file) else { continue }
            return file
        }
        return nil
    }

    /// Kart üstündeki kısa boya adı ("Gemlik · Mavi"). Gövde tipi kodu yazılmaz.
    var caption: String? {
        guard let imageName else { return nil }
        return Self.displayName(imageName)
    }

    // MARK: - Eşleme

    /// Pakette bulunan 18 renk görseli (resmî uygulamadan alınan adlar).
    static let knownImageNames: [String] = [
        "beige", "black", "blue", "green", "grey", "new_white", "white", "red",
        "obsidian_black", "obsidian_green", "obsidian_grey", "obsidian_new_white", "obsidian_red",
        "t10f_black", "t10f_blue", "t10f_green", "t10f_seyhan", "t10f_urla"
    ]

    /// Kart menüsünde seçilebilen T10X boyaları. Dosya adı + Türkçe etiket.
    static let colorChoices: [(file: String, title: String)] = [
        ("blue", "Gemlik · Mavi"),
        ("black", "Oltu · Siyah"),
        ("white", "Pamukkale · Beyaz"),
        ("new_white", "Urla · Beyaz"),
        ("grey", "Kula · Gri"),
        ("beige", "Kapadokya · Bej"),
        ("red", "Anadolu · Kırmızı"),
        ("green", "Ayder · Yeşil"),
        ("obsidian_black", "Obsidyen · Siyah"),
        ("obsidian_grey", "Obsidyen · Gri"),
        ("obsidian_red", "Obsidyen · Kırmızı"),
        ("obsidian_green", "Obsidyen · Yeşil"),
        ("obsidian_new_white", "Obsidyen · Beyaz")
    ]

    static func displayName(_ file: String) -> String {
        colorChoices.first { $0.file == file }?.title ?? prettified(file)
    }

    /// Resmî uygulamanın boya adı → dosya eşlemesi.
    /// Türkçe adlar, `color1`…`color11` kodları ve Obsidyen sürümü.
    static func file(color colorStr: String?, model: String? = nil, edition editionStr: String? = nil) -> String? {
        guard let colorStr else { return nil }
        let trimmed = colorStr.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let t10f = t10fFile(trimmed) { return t10f }

        // Türkçe yerelde "I" → "ı" olur; ASCII boya kodları (OBSIDIAN_RED)
        // bu yüzden eşleşmez. Noktasız ı açıkça i'ye çevrilir.
        let folded = trimmed
            .lowercased(with: Locale(identifier: "tr_TR"))
            .replacingOccurrences(of: "ı", with: "i")
            .replacingOccurrences(of: "ğ", with: "g")
            .replacingOccurrences(of: "ü", with: "u")
            .replacingOccurrences(of: "ş", with: "s")
            .replacingOccurrences(of: "ö", with: "o")
            .replacingOccurrences(of: "ç", with: "c")
        let aliases: [String: String] = [
            "pamukkale": "white",
            "gemlik": "blue",
            "anadolu": "red",
            "bej": "beige",
            "gri": "grey",
            "kula": "grey",
            "mavi": "blue",
            "oltu": "black",
            "urla": "new white",
            "ayder": "green",
            "beyaz": "white",
            "siyah": "black",
            "yesil": "green",
            "kapadokya": "beige",
            "kirmizi": "red",
            "color1": "white",
            "color2": "beige",
            "color3": "grey",
            "color4": "black",
            "color5": "blue",
            "color6": "red",
            "color11": "new white"
        ]
        let mapped = aliases[folded] ?? folded.replacingOccurrences(of: "_", with: " ")
        guard let base = baseFile(mapped) else { return nil }
        let edition = editionStr?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if edition.compare("obsidian", options: .caseInsensitive) == .orderedSame
            || edition.compare("BLACK EDITION", options: .caseInsensitive) == .orderedSame {
            let variant = baseFile("obsidian " + base.replacingOccurrences(of: "_", with: " "))
            if let variant, knownImageNames.contains(variant) { return variant }
        }
        _ = model
        return knownImageNames.contains(base) ? base : nil
    }

    private static func t10fFile(_ raw: String) -> String? {
        let normalized = raw
            .lowercased(with: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "-", with: "_")
        let names = ["t10f_black", "t10f_blue", "t10f_green", "t10f_seyhan", "t10f_urla"]
        return names.contains(normalized) ? normalized : nil
    }

    private static func baseFile(_ color: String) -> String? {
        let normalized = color
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "_", with: " ")
        let valid: Set<String> = [
            "black", "blue", "beige", "grey", "red", "white", "green", "new white",
            "obsidian black", "obsidian red", "obsidian grey", "obsidian green", "obsidian new white"
        ]
        guard valid.contains(normalized) else { return nil }
        return normalized.replacingOccurrences(of: " ", with: "_")
    }

    /// "t10f_blue" → "T10F Blue". Yalnız bilinen etiketi olmayan dosyalar için.
    static func prettified(_ raw: String) -> String {
        raw.split(separator: "_").map { word -> String in
            let lower = word.lowercased(with: Locale(identifier: "en_US_POSIX"))
            if lower.hasPrefix("t10f") { return "T10F" }
            return word.prefix(1).uppercased(with: Locale(identifier: "tr_TR")) + word.dropFirst().lowercased()
        }.joined(separator: " ")
    }
}

/// VIN başına son bilinen araç görünümü. Ağ yokken de kart doğru görseli
/// gösterir. VIN anahtar adındadır, değer olarak yazılmaz.
struct VehicleAppearanceStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func key(_ vin: String) -> String { "toqdas.appearance.\(vin)" }

    /// Kullanıcının Ayarlar'dan elle seçtiği boya (görsel dosya adı). Sunucu
    /// rengine üstün gelir; nil = otomatik (sunucu/liste rengi).
    static func overrideKey(_ vin: String) -> String { "toqdas.appearance.override.\(vin)" }

    func loadOverride(vin: String) -> String? {
        guard let file = defaults.string(forKey: Self.overrideKey(vin)),
              VehicleAppearance.knownImageNames.contains(file) else { return nil }
        return file
    }

    func saveOverride(_ file: String?, vin: String) {
        if let file, VehicleAppearance.knownImageNames.contains(file) {
            defaults.set(file, forKey: Self.overrideKey(vin))
        } else {
            defaults.removeObject(forKey: Self.overrideKey(vin))
        }
    }

    func load(vin: String) -> VehicleAppearance? {
        guard let data = defaults.data(forKey: Self.key(vin)) else { return nil }
        return try? JSONDecoder().decode(VehicleAppearance.self, from: data)
    }

    func save(_ appearance: VehicleAppearance, vin: String) {
        guard let data = try? JSONEncoder().encode(appearance) else { return }
        defaults.set(data, forKey: Self.key(vin))
    }

    func clear(vin: String) {
        defaults.removeObject(forKey: Self.key(vin))
    }

    /// Araç listesindeki boya/sürüm bilgisini kaydeder.
    /// `color` boşsa `vehicleColor` kullanılır.
    func applyListMetadata(_ vehicle: Vehicle) {
        func nonempty(_ raw: String) -> String? {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        let listColor = nonempty(vehicle.color) ?? nonempty(vehicle.vehicleColor)
        let edition = nonempty(vehicle.edition)
        let model = nonempty(vehicle.model)
        guard listColor != nil || edition != nil || model != nil else { return }
        let saved = load(vin: vehicle.vin)
        save(
            VehicleAppearance(
                model: model ?? saved?.model,
                color: listColor ?? saved?.color,
                manufacture: saved?.manufacture,
                edition: edition ?? saved?.edition,
                listColor: listColor ?? saved?.listColor,
                infoColor: saved?.infoColor,
                colorSource: listColor != nil ? "list" : saved?.colorSource
            ),
            vin: vehicle.vin
        )
    }
}
