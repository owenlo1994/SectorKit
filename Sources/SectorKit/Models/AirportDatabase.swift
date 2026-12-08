import Foundation

struct AirportInfo: Identifiable, Hashable, Codable, Sendable {
    let iata: String
    let icao: String
    let city: String
    let name: String
    let latitude: Double
    let longitude: Double
    let timeZoneID: String
    let elevationFeet: Int
    let primaryRunwayHeading: Int

    var id: String { icao }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? TimeZone(secondsFromGMT: 0)!
    }

    var displayCode: String {
        "\(iata) / \(icao)"
    }
}

enum AirportDatabase {
    static let all: [AirportInfo] = [
        AirportInfo(iata: "HKG", icao: "VHHH", city: "Hong Kong", name: "Hong Kong International", latitude: 22.3089, longitude: 113.9146, timeZoneID: "Asia/Hong_Kong", elevationFeet: 28, primaryRunwayHeading: 70),
        AirportInfo(iata: "KIX", icao: "RJBB", city: "Osaka (Kansai)", name: "Kansai International", latitude: 34.4347, longitude: 135.2442, timeZoneID: "Asia/Tokyo", elevationFeet: 26, primaryRunwayHeading: 60),
        AirportInfo(iata: "NRT", icao: "RJAA", city: "Tokyo (Narita)", name: "Narita International", latitude: 35.7647, longitude: 140.3864, timeZoneID: "Asia/Tokyo", elevationFeet: 141, primaryRunwayHeading: 160),
        AirportInfo(iata: "HND", icao: "RJTT", city: "Tokyo (Haneda)", name: "Tokyo Haneda", latitude: 35.5523, longitude: 139.7797, timeZoneID: "Asia/Tokyo", elevationFeet: 35, primaryRunwayHeading: 160),
        AirportInfo(iata: "CTS", icao: "RJCC", city: "Sapporo (New Chitose)", name: "New Chitose", latitude: 42.7752, longitude: 141.6922, timeZoneID: "Asia/Tokyo", elevationFeet: 82, primaryRunwayHeading: 10),
        AirportInfo(iata: "FUK", icao: "RJFF", city: "Fukuoka", name: "Fukuoka Airport", latitude: 33.5859, longitude: 130.4510, timeZoneID: "Asia/Tokyo", elevationFeet: 30, primaryRunwayHeading: 160),
        AirportInfo(iata: "NGO", icao: "RJGG", city: "Nagoya (Chubu)", name: "Chubu Centrair", latitude: 34.8584, longitude: 136.8054, timeZoneID: "Asia/Tokyo", elevationFeet: 15, primaryRunwayHeading: 180),
        AirportInfo(iata: "OKA", icao: "ROAH", city: "Okinawa (Naha)", name: "Naha Airport", latitude: 26.1958, longitude: 127.6458, timeZoneID: "Asia/Tokyo", elevationFeet: 12, primaryRunwayHeading: 180),
        AirportInfo(iata: "TPE", icao: "RCTP", city: "Taipei (Taoyuan)", name: "Taiwan Taoyuan", latitude: 25.0777, longitude: 121.2328, timeZoneID: "Asia/Taipei", elevationFeet: 106, primaryRunwayHeading: 50),
        AirportInfo(iata: "ICN", icao: "RKSI", city: "Seoul (Incheon)", name: "Incheon International", latitude: 37.4602, longitude: 126.4407, timeZoneID: "Asia/Seoul", elevationFeet: 23, primaryRunwayHeading: 150),
        AirportInfo(iata: "SIN", icao: "WSSS", city: "Singapore", name: "Singapore Changi", latitude: 1.3502, longitude: 103.9944, timeZoneID: "Asia/Singapore", elevationFeet: 22, primaryRunwayHeading: 20),
        AirportInfo(iata: "BKK", icao: "VTBS", city: "Bangkok (Suvarnabhumi)", name: "Suvarnabhumi", latitude: 13.6811, longitude: 100.7473, timeZoneID: "Asia/Bangkok", elevationFeet: 5, primaryRunwayHeading: 10),
        AirportInfo(iata: "KUL", icao: "WMKK", city: "Kuala Lumpur", name: "Kuala Lumpur International", latitude: 2.7456, longitude: 101.7099, timeZoneID: "Asia/Kuala_Lumpur", elevationFeet: 69, primaryRunwayHeading: 140),
        AirportInfo(iata: "MNL", icao: "RPLL", city: "Manila", name: "Ninoy Aquino International", latitude: 14.5086, longitude: 121.0194, timeZoneID: "Asia/Manila", elevationFeet: 75, primaryRunwayHeading: 60),
        AirportInfo(iata: "PVG", icao: "ZSPD", city: "Shanghai (Pudong)", name: "Shanghai Pudong", latitude: 31.1434, longitude: 121.8052, timeZoneID: "Asia/Shanghai", elevationFeet: 13, primaryRunwayHeading: 170),
        AirportInfo(iata: "PEK", icao: "ZBAA", city: "Beijing (Capital)", name: "Beijing Capital", latitude: 40.0801, longitude: 116.5846, timeZoneID: "Asia/Shanghai", elevationFeet: 116, primaryRunwayHeading: 180),
        AirportInfo(iata: "CAN", icao: "ZGGG", city: "Guangzhou", name: "Guangzhou Baiyun", latitude: 23.3924, longitude: 113.2988, timeZoneID: "Asia/Shanghai", elevationFeet: 50, primaryRunwayHeading: 20),
        AirportInfo(iata: "SGN", icao: "VVTS", city: "Ho Chi Minh City", name: "Tan Son Nhat", latitude: 10.8188, longitude: 106.6519, timeZoneID: "Asia/Ho_Chi_Minh", elevationFeet: 33, primaryRunwayHeading: 70),
        AirportInfo(iata: "HAN", icao: "VVNB", city: "Hanoi", name: "Noi Bai International", latitude: 21.2212, longitude: 105.8072, timeZoneID: "Asia/Bangkok", elevationFeet: 39, primaryRunwayHeading: 110),
        AirportInfo(iata: "DEL", icao: "VIDP", city: "Delhi", name: "Indira Gandhi International", latitude: 28.5665, longitude: 77.1031, timeZoneID: "Asia/Kolkata", elevationFeet: 777, primaryRunwayHeading: 290),
        AirportInfo(iata: "BOM", icao: "VABB", city: "Mumbai", name: "Chhatrapati Shivaji", latitude: 19.0887, longitude: 72.8679, timeZoneID: "Asia/Kolkata", elevationFeet: 39, primaryRunwayHeading: 270),
        AirportInfo(iata: "DXB", icao: "OMDB", city: "Dubai", name: "Dubai International", latitude: 25.2528, longitude: 55.3644, timeZoneID: "Asia/Dubai", elevationFeet: 62, primaryRunwayHeading: 120),
        AirportInfo(iata: "AUH", icao: "OMAA", city: "Abu Dhabi", name: "Zayed International", latitude: 24.4330, longitude: 54.6511, timeZoneID: "Asia/Dubai", elevationFeet: 88, primaryRunwayHeading: 130),
        AirportInfo(iata: "DOH", icao: "OTHH", city: "Doha", name: "Hamad International", latitude: 25.2731, longitude: 51.6081, timeZoneID: "Asia/Qatar", elevationFeet: 13, primaryRunwayHeading: 160),
        AirportInfo(iata: "LHR", icao: "EGLL", city: "London (Heathrow)", name: "London Heathrow", latitude: 51.4706, longitude: -0.4619, timeZoneID: "Europe/London", elevationFeet: 83, primaryRunwayHeading: 270),
        AirportInfo(iata: "LGW", icao: "EGKK", city: "London (Gatwick)", name: "London Gatwick", latitude: 51.1481, longitude: -0.1903, timeZoneID: "Europe/London", elevationFeet: 202, primaryRunwayHeading: 260),
        AirportInfo(iata: "MAN", icao: "EGCC", city: "Manchester", name: "Manchester Airport", latitude: 53.3537, longitude: -2.2750, timeZoneID: "Europe/London", elevationFeet: 257, primaryRunwayHeading: 230),
        AirportInfo(iata: "CDG", icao: "LFPG", city: "Paris (Charles de Gaulle)", name: "Paris CDG", latitude: 49.0097, longitude: 2.5479, timeZoneID: "Europe/Paris", elevationFeet: 392, primaryRunwayHeading: 270),
        AirportInfo(iata: "FRA", icao: "EDDF", city: "Frankfurt", name: "Frankfurt am Main", latitude: 50.0333, longitude: 8.5706, timeZoneID: "Europe/Berlin", elevationFeet: 364, primaryRunwayHeading: 250),
        AirportInfo(iata: "MUC", icao: "EDDM", city: "Munich", name: "Munich Airport", latitude: 48.3538, longitude: 11.7861, timeZoneID: "Europe/Berlin", elevationFeet: 1487, primaryRunwayHeading: 260),
        AirportInfo(iata: "AMS", icao: "EHAM", city: "Amsterdam", name: "Amsterdam Schiphol", latitude: 52.3086, longitude: 4.7639, timeZoneID: "Europe/Amsterdam", elevationFeet: -11, primaryRunwayHeading: 180),
        AirportInfo(iata: "ZRH", icao: "LSZH", city: "Zurich", name: "Zurich Airport", latitude: 47.4647, longitude: 8.5492, timeZoneID: "Europe/Zurich", elevationFeet: 1416, primaryRunwayHeading: 160),
        AirportInfo(iata: "MAD", icao: "LEMD", city: "Madrid", name: "Adolfo Suarez Madrid-Barajas", latitude: 40.4719, longitude: -3.5626, timeZoneID: "Europe/Madrid", elevationFeet: 2000, primaryRunwayHeading: 320),
        AirportInfo(iata: "BCN", icao: "LEBL", city: "Barcelona", name: "Barcelona-El Prat", latitude: 41.2971, longitude: 2.0785, timeZoneID: "Europe/Madrid", elevationFeet: 14, primaryRunwayHeading: 250),
        AirportInfo(iata: "FCO", icao: "LIRF", city: "Rome (Fiumicino)", name: "Leonardo da Vinci", latitude: 41.8003, longitude: 12.2389, timeZoneID: "Europe/Rome", elevationFeet: 15, primaryRunwayHeading: 160),
        AirportInfo(iata: "MXP", icao: "LIMC", city: "Milan (Malpensa)", name: "Milan Malpensa", latitude: 45.6306, longitude: 8.7281, timeZoneID: "Europe/Rome", elevationFeet: 767, primaryRunwayHeading: 350),
        AirportInfo(iata: "IST", icao: "LTFM", city: "Istanbul", name: "Istanbul Airport", latitude: 41.2753, longitude: 28.7519, timeZoneID: "Europe/Istanbul", elevationFeet: 325, primaryRunwayHeading: 350),
        AirportInfo(iata: "JFK", icao: "KJFK", city: "New York (JFK)", name: "John F. Kennedy", latitude: 40.6398, longitude: -73.7789, timeZoneID: "America/New_York", elevationFeet: 13, primaryRunwayHeading: 220),
        AirportInfo(iata: "EWR", icao: "KEWR", city: "Newark", name: "Newark Liberty", latitude: 40.6925, longitude: -74.1687, timeZoneID: "America/New_York", elevationFeet: 18, primaryRunwayHeading: 220),
        AirportInfo(iata: "BOS", icao: "KBOS", city: "Boston", name: "Logan International", latitude: 42.3643, longitude: -71.0052, timeZoneID: "America/New_York", elevationFeet: 20, primaryRunwayHeading: 220),
        AirportInfo(iata: "IAD", icao: "KIAD", city: "Washington (Dulles)", name: "Washington Dulles", latitude: 38.9445, longitude: -77.4558, timeZoneID: "America/New_York", elevationFeet: 313, primaryRunwayHeading: 190),
        AirportInfo(iata: "MIA", icao: "KMIA", city: "Miami", name: "Miami International", latitude: 25.7932, longitude: -80.2906, timeZoneID: "America/New_York", elevationFeet: 8, primaryRunwayHeading: 90),
        AirportInfo(iata: "ATL", icao: "KATL", city: "Atlanta", name: "Hartsfield-Jackson", latitude: 33.6367, longitude: -84.4281, timeZoneID: "America/New_York", elevationFeet: 1026, primaryRunwayHeading: 270),
        AirportInfo(iata: "ORD", icao: "KORD", city: "Chicago (O'Hare)", name: "Chicago O'Hare", latitude: 41.9786, longitude: -87.9048, timeZoneID: "America/Chicago", elevationFeet: 680, primaryRunwayHeading: 270),
        AirportInfo(iata: "DFW", icao: "KDFW", city: "Dallas / Fort Worth", name: "Dallas/Fort Worth", latitude: 32.8968, longitude: -97.0380, timeZoneID: "America/Chicago", elevationFeet: 607, primaryRunwayHeading: 180),
        AirportInfo(iata: "LAX", icao: "KLAX", city: "Los Angeles", name: "Los Angeles International", latitude: 33.9425, longitude: -118.4081, timeZoneID: "America/Los_Angeles", elevationFeet: 128, primaryRunwayHeading: 250),
        AirportInfo(iata: "SFO", icao: "KSFO", city: "San Francisco", name: "San Francisco International", latitude: 37.6189, longitude: -122.3750, timeZoneID: "America/Los_Angeles", elevationFeet: 13, primaryRunwayHeading: 280),
        AirportInfo(iata: "SEA", icao: "KSEA", city: "Seattle", name: "Seattle-Tacoma", latitude: 47.4490, longitude: -122.3093, timeZoneID: "America/Los_Angeles", elevationFeet: 433, primaryRunwayHeading: 160),
        AirportInfo(iata: "YVR", icao: "CYVR", city: "Vancouver", name: "Vancouver International", latitude: 49.1939, longitude: -123.1844, timeZoneID: "America/Vancouver", elevationFeet: 14, primaryRunwayHeading: 260),
        AirportInfo(iata: "YYZ", icao: "CYYZ", city: "Toronto", name: "Toronto Pearson", latitude: 43.6777, longitude: -79.6248, timeZoneID: "America/Toronto", elevationFeet: 569, primaryRunwayHeading: 230),
        AirportInfo(iata: "SYD", icao: "YSSY", city: "Sydney", name: "Sydney Kingsford Smith", latitude: -33.9461, longitude: 151.1772, timeZoneID: "Australia/Sydney", elevationFeet: 21, primaryRunwayHeading: 160),
        AirportInfo(iata: "MEL", icao: "YMML", city: "Melbourne", name: "Melbourne Airport", latitude: -37.6733, longitude: 144.8433, timeZoneID: "Australia/Melbourne", elevationFeet: 434, primaryRunwayHeading: 160),
        AirportInfo(iata: "BNE", icao: "YBBN", city: "Brisbane", name: "Brisbane Airport", latitude: -27.3842, longitude: 153.1175, timeZoneID: "Australia/Brisbane", elevationFeet: 13, primaryRunwayHeading: 10),
        AirportInfo(iata: "PER", icao: "YPPH", city: "Perth", name: "Perth Airport", latitude: -31.9403, longitude: 115.9672, timeZoneID: "Australia/Perth", elevationFeet: 67, primaryRunwayHeading: 210),
        AirportInfo(iata: "AKL", icao: "NZAA", city: "Auckland", name: "Auckland Airport", latitude: -37.0081, longitude: 174.7917, timeZoneID: "Pacific/Auckland", elevationFeet: 23, primaryRunwayHeading: 230),
        AirportInfo(iata: "JNB", icao: "FAOR", city: "Johannesburg", name: "O. R. Tambo", latitude: -26.1392, longitude: 28.2460, timeZoneID: "Africa/Johannesburg", elevationFeet: 5558, primaryRunwayHeading: 30),
        AirportInfo(iata: "HNL", icao: "PHNL", city: "Honolulu", name: "Daniel K. Inouye", latitude: 21.3187, longitude: -157.9225, timeZoneID: "Pacific/Honolulu", elevationFeet: 13, primaryRunwayHeading: 80),
        AirportInfo(iata: "ANC", icao: "PANC", city: "Anchorage", name: "Ted Stevens Anchorage", latitude: 61.1744, longitude: -149.9964, timeZoneID: "America/Anchorage", elevationFeet: 152, primaryRunwayHeading: 150),
        AirportInfo(iata: "DEN", icao: "KDEN", city: "Denver", name: "Denver International", latitude: 39.8617, longitude: -104.6731, timeZoneID: "America/Denver", elevationFeet: 5434, primaryRunwayHeading: 160)
    ]

    private static let byCode: [String: AirportInfo] = {
        var map: [String: AirportInfo] = [:]
        for airport in all {
            map[airport.iata.uppercased()] = airport
            map[airport.icao.uppercased()] = airport
        }
        return map
    }()

    static func lookup(_ code: String) -> AirportInfo? {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return byCode[normalized]
    }

    static func search(_ query: String) -> [AirportInfo] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return all }
        return all.filter {
            $0.iata.lowercased().contains(q)
                || $0.icao.lowercased().contains(q)
                || $0.city.lowercased().contains(q)
                || $0.name.lowercased().contains(q)
        }
    }

    static func plainCityName(for code: String) -> String {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return lookup(normalized)?.city ?? normalized
    }

    static func icaoCode(for code: String) -> String {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return lookup(normalized)?.icao ?? normalized
    }

    static func iataCode(for code: String) -> String {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return lookup(normalized)?.iata ?? normalized
    }
}
