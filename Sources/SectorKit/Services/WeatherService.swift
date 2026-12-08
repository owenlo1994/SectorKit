import Foundation
import Observation

struct PilotAirportWeather: Codable, Equatable, Sendable {
    let icao: String
    let rawMETAR: String
    let rawTAF: String
    let decodedMETAR: DecodedWeatherReport
    let fetchedAt: Date
}

struct CabinHourlySlot: Codable, Equatable, Sendable {
    let label: String
    let tempC: Int
    let feelsLikeC: Int
    let rainPercent: Int
    let symbolName: String
    let packingCue: String
}

struct CabinCityWeather: Codable, Equatable, Sendable {
    let airportCode: String
    let cityName: String
    let primarySlot: CabinHourlySlot
    let secondarySlot: CabinHourlySlot?
    let fetchedAt: Date
}

enum WindyLinks {
    static func radarURL(for airport: AirportInfo) -> URL {
        URL(string: String(format: "https://www.windy.com/?%.4f,%.4f,9", airport.latitude, airport.longitude))!
    }

    static func webcamsURL(for airport: AirportInfo) -> URL {
        URL(string: String(format: "https://www.windy.com/webcams?%.4f,%.4f,9", airport.latitude, airport.longitude))!
    }
}

private struct WeatherDiskCache: Codable {
    var pilot: [String: PilotAirportWeather]
    var cabin: [String: CabinCityWeather]
}

@MainActor
@Observable
final class WeatherService {
    var pilotWeatherByICAO: [String: PilotAirportWeather] = [:]
    var cabinWeatherByCode: [String: CabinCityWeather] = [:]
    var isRefreshing: Bool = false
    var lastError: String?

    private let cacheURL: URL
    private let session: URLSession

    init(cacheURL: URL? = nil, session: URLSession = .shared) {
        self.session = session
        if let cacheURL {
            self.cacheURL = cacheURL
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = support.appendingPathComponent("SectorKit", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.cacheURL = dir.appendingPathComponent("weather_cache.json")
        }
        loadCache()
    }

    func refreshForSector(_ sector: Sector) async {
        isRefreshing = true
        lastError = nil
        defer { isRefreshing = false }

        let depICAO = AirportDatabase.icaoCode(for: sector.departureCode)
        let arrICAO = AirportDatabase.icaoCode(for: sector.arrivalCode)
        await fetchPilotWeather(icaos: [depICAO, arrICAO])

        if let depAirport = sector.departureAirport {
            await fetchCabinWeather(for: depAirport, targetDate: sector.reportTime ?? sector.std, isArrival: false)
        }
        if let arrAirport = sector.arrivalAirport {
            await fetchCabinWeather(for: arrAirport, targetDate: sector.sta, isArrival: true)
        }
        saveCache()
    }

    func fetchPilotWeather(icaos: [String]) async {
        let unique = Array(Set(icaos.map { $0.uppercased() }.filter { $0.count == 4 }))
        guard !unique.isEmpty else { return }

        let idsParam = unique.joined(separator: ",")
        let metarURL = URL(string: "https://aviationweather.gov/api/data/metar?ids=\(idsParam)&format=json")!
        let tafURL = URL(string: "https://aviationweather.gov/api/data/taf?ids=\(idsParam)&format=json")!

        do {
            async let metarReq = fetchAWCRecords(url: metarURL)
            async let tafReq = fetchAWCRecords(url: tafURL)
            let (metars, tafs) = try await (metarReq, tafReq)

            for icao in unique {
                let rawM = metars.first(where: { ($0["icaoId"] as? String)?.uppercased() == icao })?["rawOb"] as? String ?? ""
                let rawT = tafs.first(where: { ($0["icaoId"] as? String)?.uppercased() == icao })?["rawTAF"] as? String ?? ""
                if !rawM.isEmpty || !rawT.isEmpty {
                    let sourceForDecode = rawM.isEmpty ? rawT : rawM
                    let decoded = METARParser.decode(sourceForDecode)
                    pilotWeatherByICAO[icao] = PilotAirportWeather(
                        icao: icao,
                        rawMETAR: rawM.isEmpty ? "METAR unavailable" : rawM,
                        rawTAF: rawT.isEmpty ? "TAF unavailable" : rawT,
                        decodedMETAR: decoded,
                        fetchedAt: Date()
                    )
                }
            }
        } catch {
            lastError = "Offline or weather service unavailable — showing cached data if available."
        }
    }

    func fetchCabinWeather(for airport: AirportInfo, targetDate: Date, isArrival: Bool) async {
        let urlStr = String(
            format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&hourly=temperature_2m,apparent_temperature,precipitation_probability,weather_code&timezone=auto&forecast_days=4",
            airport.latitude,
            airport.longitude
        )
        guard let url = URL(string: urlStr) else { return }

        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return
            }
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            let slot1 = buildCabinSlot(
                from: decoded.hourly,
                around: targetDate,
                timeZone: airport.timeZone,
                label: isArrival ? "Arrival" : "Report"
            )
            let slot2: CabinHourlySlot? = isArrival
                ? buildCabinSlot(
                    from: decoded.hourly,
                    around: targetDate.addingTimeInterval(5 * 3600),
                    timeZone: airport.timeZone,
                    label: "Evening"
                )
                : nil

            if let slot1 {
                cabinWeatherByCode[airport.iata.uppercased()] = CabinCityWeather(
                    airportCode: airport.iata.uppercased(),
                    cityName: airport.city,
                    primarySlot: slot1,
                    secondarySlot: slot2,
                    fetchedAt: Date()
                )
            }
        } catch {
            if lastError == nil {
                lastError = "Unable to refresh city forecast."
            }
        }
    }

    private func fetchAWCRecords(url: URL) async throws -> [[String: Any]] {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { return [] }
        if http.statusCode == 204 || data.isEmpty { return [] }
        guard (200...299).contains(http.statusCode) else { return [] }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return json
    }

    private func buildCabinSlot(
        from hourly: OpenMeteoHourly,
        around target: Date,
        timeZone: TimeZone,
        label: String
    ) -> CabinHourlySlot? {
        guard !hourly.time.isEmpty else { return nil }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = timeZone
        fmt.dateFormat = "yyyy-MM-dd'T'HH:mm"

        var bestIdx = 0
        var bestDiff = TimeInterval.greatestFiniteMagnitude
        for (idx, str) in hourly.time.enumerated() {
            if let d = fmt.date(from: str) {
                let diff = abs(d.timeIntervalSince(target))
                if diff < bestDiff {
                    bestDiff = diff
                    bestIdx = idx
                }
            }
        }

        let temp = Int(round(hourly.temperature_2m[safe: bestIdx] ?? 18.0))
        let feels = Int(round(hourly.apparent_temperature[safe: bestIdx] ?? Double(temp)))
        let rawRain = (hourly.precipitation_probability?[safe: bestIdx] ?? nil) ?? 0
        let rain = max(0, min(100, rawRain))
        let code = hourly.weather_code[safe: bestIdx] ?? 0
        let symbol = Self.symbolForWMO(code: code)
        let cue = Self.packingCue(tempC: temp, rainPercent: rain, wmoCode: code)

        return CabinHourlySlot(
            label: label,
            tempC: temp,
            feelsLikeC: feels,
            rainPercent: rain,
            symbolName: symbol,
            packingCue: cue
        )
    }

    static func symbolForWMO(code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.sun.fill"
        }
    }

    static func packingCue(tempC: Int, rainPercent: Int, wmoCode: Int) -> String {
        if (71...77).contains(wmoCode) || (85...86).contains(wmoCode) {
            return "Winter Coat"
        }
        if rainPercent >= 50 || (51...67).contains(wmoCode) || (80...82).contains(wmoCode) || wmoCode >= 95 {
            return tempC <= 14 ? "Rain Jacket" : "Umbrella"
        }
        if tempC <= 8 {
            return "Warm Coat"
        }
        if tempC <= 16 {
            return "Light Jacket"
        }
        if tempC >= 25 && rainPercent < 25 {
            return "Sunglasses"
        }
        return "Light Layer"
    }

    private func loadCache() {
        guard let data = try? Data(contentsOf: cacheURL),
              let decoded = try? JSONDecoder().decode(WeatherDiskCache.self, from: data) else {
            return
        }
        pilotWeatherByICAO = decoded.pilot
        cabinWeatherByCode = decoded.cabin
    }

    private func saveCache() {
        let payload = WeatherDiskCache(pilot: pilotWeatherByICAO, cabin: cabinWeatherByCode)
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    let hourly: OpenMeteoHourly
}

private struct OpenMeteoHourly: Decodable {
    let time: [String]
    let temperature_2m: [Double]
    let apparent_temperature: [Double]
    let precipitation_probability: [Int?]?
    let weather_code: [Int]
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
