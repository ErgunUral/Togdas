import Foundation

/// Sürüş günlüğü ve tüketim (özellik #6) — bulut örneklerinden türetilir.
///
/// Ardışık iki örnek (kilometre, batarya %) arasında km artıp batarya
/// düştüyse **sürüş aralığı**dır: km ve yüzde düşüşü tüketime girer. Batarya
/// arttıysa arada şarj olmuştur: km sayılır ama tüketime girmez (sahte
/// negatif tüketim yok). Kilometre geri giderse ya da veri eksikse aralık
/// yok sayılır. Değerler tahmindir; kWh iddiası yoktur.
struct DrivingLog: Codable, Equatable {
    struct Sample: Codable, Equatable {
        let odometerKM: Double
        let batteryPercent: Double
        let at: Date
    }

    struct Day: Codable, Equatable {
        let day: String
        var km: Double = 0
        /// Tüketim hesabına giren (şarjsız) km ve yüzde düşüşü.
        var consumptionKM: Double = 0
        var consumptionDrop: Double = 0
        var temperatureSum: Double = 0
        var temperatureCount = 0

        /// %/100 km; en az `minimumKM` şarjsız sürüş yoksa nil.
        var percentPer100KM: Double? {
            guard consumptionKM >= DrivingLog.minimumKM else { return nil }
            return consumptionDrop / consumptionKM * 100
        }

        var averageTemperature: Double? {
            temperatureCount > 0 ? temperatureSum / Double(temperatureCount) : nil
        }
    }

    static let maxDays = 30
    static let minimumKM: Double = 10
    /// Tek aralıkta bundan büyük sıçrama (veri hatası) yok sayılır.
    static let maxSegmentKM: Double = 1_500

    private(set) var last: Sample?
    private(set) var days: [Day] = []

    mutating func record(odometerKM: Double?, batteryPercent: Double?, outsideC: Double?,
                         at date: Date, calendar: Calendar = .current) {
        guard let odo = odometerKM, odo.isFinite, odo >= 0,
              let battery = batteryPercent, battery.isFinite, (0...100).contains(battery) else { return }
        let sample = Sample(odometerKM: odo, batteryPercent: battery, at: date)
        defer { if last.map({ $0.at <= date }) ?? true { last = sample } }
        let key = Self.dayKey(date, calendar: calendar)
        var day = days.first(where: { $0.day == key }) ?? Day(day: key)
        if let outsideC, outsideC.isFinite {
            day.temperatureSum += outsideC
            day.temperatureCount += 1
        }
        if let prev = last, prev.at < date {
            let km = odo - prev.odometerKM
            if km > 0, km <= Self.maxSegmentKM {
                day.km += km
                if battery <= prev.batteryPercent {
                    day.consumptionKM += km
                    day.consumptionDrop += prev.batteryPercent - battery
                }
            }
        }
        upsert(day)
    }

    private mutating func upsert(_ day: Day) {
        if let i = days.firstIndex(where: { $0.day == day.day }) { days[i] = day } else { days.append(day) }
        days.sort { $0.day < $1.day }
        if days.count > Self.maxDays { days.removeFirst(days.count - Self.maxDays) }
    }

    func day(_ date: Date, calendar: Calendar = .current) -> Day? {
        let key = Self.dayKey(date, calendar: calendar)
        return days.first { $0.day == key }
    }

    /// Son `count` günün toplamı (bugün dahil).
    func summary(lastDays count: Int, today: Date, calendar: Calendar = .current) -> Day {
        guard let start = calendar.date(byAdding: .day, value: -(count - 1), to: today) else { return Day(day: "") }
        let startKey = Self.dayKey(start, calendar: calendar)
        return days.filter { $0.day >= startKey }.reduce(into: Day(day: "toplam")) { acc, d in
            acc.km += d.km
            acc.consumptionKM += d.consumptionKM
            acc.consumptionDrop += d.consumptionDrop
            acc.temperatureSum += d.temperatureSum
            acc.temperatureCount += d.temperatureCount
        }
    }

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: Gösterim

    static func kmText(_ km: Double) -> String {
        km < 0.5 ? "0 km" : "\(Int(km.rounded())) km"
    }

    static func consumptionText(_ day: Day) -> String {
        guard let value = day.percentPer100KM else { return "—" }
        return "%" + String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",") + " /100 km"
    }
}

/// VIN başına kalıcı depo (yalnız km/yüzde/sıcaklık toplamları).
struct DrivingLogStore {
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    static func key(vin: String) -> String { "toqdas.drivinglog.v1.\(vin.uppercased())" }

    func load(vin: String) -> DrivingLog {
        guard let data = defaults.data(forKey: Self.key(vin: vin)),
              let log = try? JSONDecoder().decode(DrivingLog.self, from: data) else { return DrivingLog() }
        return log
    }

    func save(_ log: DrivingLog, vin: String) {
        guard !vin.isEmpty, let data = try? JSONEncoder().encode(log) else { return }
        defaults.set(data, forKey: Self.key(vin: vin))
    }
}
