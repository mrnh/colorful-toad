import Foundation
import SwiftUI

// MARK: - Options (what a weather component shows)

/// Where the weather is for: the iPhone's current location, or a fixed place picked by search.
struct WeatherLocation: Codable, Hashable, Sendable {
    var isCurrent: Bool
    /// Place name, e.g. "Berlin, Germany". Empty for the current location.
    var name: String
    var latitude: Double
    var longitude: Double

    static let current = WeatherLocation(isCurrent: true, name: "", latitude: 0, longitude: 0)

    static func fixed(name: String, latitude: Double, longitude: Double) -> WeatherLocation {
        WeatherLocation(isCurrent: false, name: name, latitude: latitude, longitude: longitude)
    }

    /// Key of this location's forecast in the cache.
    var key: String {
        isCurrent ? "current" : String(format: "%.3f,%.3f", latitude, longitude)
    }

    var displayName: String { isCurrent ? "Current location" : name }
}

/// Which moment the weather is shown for.
enum WeatherTimeframe: String, Codable, CaseIterable, Identifiable, Sendable {
    case now, in1Hour, in3Hours, in6Hours, in12Hours, today, tomorrow, dayAfterTomorrow

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .now: "Now"
        case .in1Hour: "In 1 hour"
        case .in3Hours: "In 3 hours"
        case .in6Hours: "In 6 hours"
        case .in12Hours: "In 12 hours"
        case .today: "Today"
        case .tomorrow: "Tomorrow"
        case .dayAfterTomorrow: "Day after tomorrow"
        }
    }

    /// Hours ahead for the hour-based choices.
    var hoursAhead: Int? {
        switch self {
        case .now: 0
        case .in1Hour: 1
        case .in3Hours: 3
        case .in6Hours: 6
        case .in12Hours: 12
        case .today, .tomorrow, .dayAfterTomorrow: nil
        }
    }

    /// Days ahead for the whole-day choices.
    var daysAhead: Int? {
        switch self {
        case .today: 0
        case .tomorrow: 1
        case .dayAfterTomorrow: 2
        default: nil
        }
    }
}

/// How the weather is written. Examples are for 10 °C, rainy, low 8°, high 14°.
enum WeatherTextFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case temperature              // 10°
    case temperatureUnit          // 10 °C
    case temperatureCondition     // 10 °C, rainy
    case condition                // rainy
    case lowHigh                  // 8° / 14°
    case lowHighCondition         // 8° / 14°, rainy
    case feelsLike                // feels like 7°
    case temperatureFeelsLike     // 10° (feels like 7°)
    case rainChance               // 40% rain
    case temperatureRainChance    // 10°, 40% rain
    case wind                     // 12 km/h
    case temperatureWind          // 10°, 12 km/h

    var id: String { rawValue }
}

/// Where the weather icon sits.
enum WeatherIconPosition: String, Codable, CaseIterable, Identifiable, Sendable {
    case leading, top, iconOnly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leading: "Left of text"
        case .top: "Above text"
        case .iconOnly: "Icon only"
        }
    }
}

/// Everything a weather component can be set to, besides the text style.
struct WeatherOptions: Codable, Hashable, Sendable {
    static let iconScaleRange: ClosedRange<Double> = 0.5...4

    var location: WeatherLocation = .current
    var timeframe: WeatherTimeframe = .now
    var format: WeatherTextFormat = .temperatureCondition
    var showsIcon = true
    var iconPosition: WeatherIconPosition = .leading
    /// Icon size as a multiple of the text size.
    var iconScale: Double = 1.3
    /// "#RRGGBB", or empty for Apple's multicolor look.
    var iconColorHex = ""
    /// A thin outline around the icon, so light parts (white clouds) show on light backgrounds.
    var showsIconOutline = true

    init() {}

    private enum CodingKeys: String, CodingKey {
        case location, timeframe, format, showsIcon, iconPosition, iconScale, iconColorHex, showsIconOutline
    }

    /// Missing or unknown values fall back to the defaults, so later additions stay readable.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = WeatherOptions()
        location = (try? c.decodeIfPresent(WeatherLocation.self, forKey: .location)) ?? defaults.location
        timeframe = (try? c.decodeIfPresent(WeatherTimeframe.self, forKey: .timeframe)) ?? defaults.timeframe
        format = (try? c.decodeIfPresent(WeatherTextFormat.self, forKey: .format)) ?? defaults.format
        showsIcon = (try? c.decodeIfPresent(Bool.self, forKey: .showsIcon)) ?? defaults.showsIcon
        iconPosition = (try? c.decodeIfPresent(WeatherIconPosition.self, forKey: .iconPosition)) ?? defaults.iconPosition
        iconScale = (try? c.decodeIfPresent(Double.self, forKey: .iconScale)) ?? defaults.iconScale
        iconColorHex = (try? c.decodeIfPresent(String.self, forKey: .iconColorHex)) ?? defaults.iconColorHex
        showsIconOutline = (try? c.decodeIfPresent(Bool.self, forKey: .showsIconOutline)) ?? defaults.showsIconOutline
    }

    /// Stored on the SwiftData model as JSON; empty or broken JSON gives the defaults.
    static func decoded(from json: String) -> WeatherOptions {
        guard let data = json.data(using: .utf8),
              let options = try? JSONDecoder().decode(WeatherOptions.self, from: data) else { return WeatherOptions() }
        return options
    }

    var json: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

// MARK: - Forecast data

/// The weather at one moment (current or one hour).
struct WeatherPoint: Codable, Equatable, Sendable {
    var time: Date
    var temperature: Double
    var apparentTemperature: Double?
    /// WMO weather code, as Open-Meteo returns it.
    var code: Int
    var isDay: Bool
    /// km/h
    var windSpeed: Double?
    /// 0–100
    var rainChance: Double?
}

/// One day of the forecast. `start` is midnight at the place.
struct WeatherDay: Codable, Equatable, Sendable {
    var start: Date
    var low: Double
    var high: Double
    var code: Int
    var windSpeed: Double?
    var rainChance: Double?
}

/// What Open-Meteo returned for one place, cached in the App Group.
struct WeatherForecast: Codable, Equatable, Sendable {
    var fetchedAt: Date
    var latitude: Double
    var longitude: Double
    var current: WeatherPoint
    var hours: [WeatherPoint]
    var days: [WeatherDay]

    /// The weather to show for `timeframe`, seen from `date`. `nil` if the forecast doesn't
    /// reach that far (e.g. it is very old).
    func reading(for timeframe: WeatherTimeframe, at date: Date) -> WeatherReading? {
        if let daysAhead = timeframe.daysAhead {
            guard let index = dayIndex(containing: date), days.indices.contains(index + daysAhead) else { return nil }
            let day = days[index + daysAhead]
            return WeatherReading(
                temperature: day.high, apparentTemperature: nil, low: day.low, high: day.high,
                code: day.code, isDay: true, windSpeed: day.windSpeed, rainChance: day.rainChance
            )
        }
        let hoursAhead = timeframe.hoursAhead ?? 0
        let target = date.addingTimeInterval(TimeInterval(hoursAhead * 3600))
        let point: WeatherPoint
        if hoursAhead == 0, abs(current.time.timeIntervalSince(target)) < 3600 {
            point = mergedCurrent(at: target)
        } else if let hour = hour(containing: target) {
            point = hour
        } else {
            return nil
        }
        let day = dayIndex(containing: point.time).map { days[$0] }
        return WeatherReading(
            temperature: point.temperature, apparentTemperature: point.apparentTemperature,
            low: day?.low, high: day?.high, code: point.code, isDay: point.isDay,
            windSpeed: point.windSpeed, rainChance: point.rainChance
        )
    }

    /// The current conditions, with the rain chance of the current hour (Open-Meteo has
    /// none for "current").
    private func mergedCurrent(at date: Date) -> WeatherPoint {
        var point = current
        if point.rainChance == nil { point.rainChance = hour(containing: date)?.rainChance }
        return point
    }

    /// The last hour that starts at or before `date`, if `date` is within the forecast.
    func hour(containing date: Date) -> WeatherPoint? {
        guard let last = hours.last(where: { $0.time <= date }),
              date.timeIntervalSince(last.time) < 3600 else { return nil }
        return last
    }

    func dayIndex(containing date: Date) -> Int? {
        guard let index = days.lastIndex(where: { $0.start <= date }),
              date.timeIntervalSince(days[index].start) < 86_400 else { return nil }
        return index
    }

    /// Hour starts after `date` (up to `limit`), when "now" and "in X hours" change.
    func hourStarts(after date: Date, until end: Date) -> [Date] {
        hours.map(\.time).filter { $0 > date && $0 <= end }
    }
}

/// The values one weather tile shows.
struct WeatherReading: Equatable, Sendable {
    var temperature: Double
    var apparentTemperature: Double?
    var low: Double?
    var high: Double?
    var code: Int
    var isDay: Bool
    var windSpeed: Double?
    var rainChance: Double?

    /// For examples in the editor: 10 °C, rainy, 8° / 14°.
    static let sample = WeatherReading(
        temperature: 10, apparentTemperature: 7, low: 8, high: 14, code: 61, isDay: true, windSpeed: 12, rainChance: 40
    )
}

// MARK: - Words and icons

/// The language of the weather words: German on German iPhones, English otherwise.
enum WeatherLanguage: Sendable {
    case english, german

    init(locale: Locale) {
        self = locale.language.languageCode?.identifier == "de" ? .german : .english
    }
}

/// Turns WMO weather codes into words and SF Symbols.
enum WeatherCondition {
    /// The SF Symbol for a WMO code.
    static func symbolName(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51, 53, 55: "cloud.drizzle.fill"
        case 56, 57, 66, 67: "cloud.sleet.fill"
        case 61, 63: "cloud.rain.fill"
        case 65: "cloud.heavyrain.fill"
        case 71, 73, 75, 77, 85, 86: "cloud.snow.fill"
        case 80, 81: isDay ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"
        case 82: "cloud.heavyrain.fill"
        case 95, 96, 99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }

    /// The same symbol without fill, drawn on top as an outline ("cloud.rain.fill" → "cloud.rain").
    static func outlineSymbolName(code: Int, isDay: Bool) -> String {
        let name = symbolName(code: code, isDay: isDay)
        return name.hasSuffix(".fill") ? String(name.dropLast(5)) : name
    }

    /// A short description, e.g. "rainy" / "regnerisch".
    static func words(code: Int, isDay: Bool, language: WeatherLanguage) -> String {
        let german = language == .german
        switch code {
        case 0: return isDay ? (german ? "sonnig" : "sunny") : (german ? "klar" : "clear")
        case 1: return isDay ? (german ? "überwiegend sonnig" : "mostly sunny") : (german ? "überwiegend klar" : "mostly clear")
        case 2: return german ? "teils bewölkt" : "partly cloudy"
        case 3: return german ? "bewölkt" : "cloudy"
        case 45, 48: return german ? "neblig" : "foggy"
        case 51, 53, 55: return german ? "Nieselregen" : "drizzle"
        case 56, 57, 66, 67: return german ? "gefrierender Regen" : "freezing rain"
        case 61, 63: return german ? "regnerisch" : "rainy"
        case 65: return german ? "starker Regen" : "heavy rain"
        case 71, 73, 77: return german ? "Schnee" : "snowy"
        case 75: return german ? "starker Schneefall" : "heavy snow"
        case 80, 81: return german ? "Schauer" : "showers"
        case 82: return german ? "starke Schauer" : "heavy showers"
        case 85, 86: return german ? "Schneeschauer" : "snow showers"
        case 95, 96, 99: return german ? "Gewitter" : "thunderstorm"
        default: return german ? "bewölkt" : "cloudy"
        }
    }
}

/// Writes a reading in the chosen format. Temperatures in °C, wind in km/h.
enum WeatherText {
    static let missing = "–"

    static func text(_ reading: WeatherReading?, format: WeatherTextFormat, locale: Locale = .current) -> String {
        guard let r = reading else { return missing }
        let language = WeatherLanguage(locale: locale)
        let german = language == .german
        let condition = WeatherCondition.words(code: r.code, isDay: r.isDay, language: language)
        let temp = degrees(r.temperature)
        let lowHigh = "\(degrees(r.low ?? r.temperature)) / \(degrees(r.high ?? r.temperature))"
        let feels = degrees(r.apparentTemperature ?? r.temperature)
        let percent = Int((r.rainChance ?? 0).rounded())
        let rain = german ? "\(percent) %" : "\(percent)%"
        let rainText = german ? "\(rain) Regen" : "\(rain) rain"
        let wind = "\(Int((r.windSpeed ?? 0).rounded())) km/h"
        switch format {
        case .temperature: return temp
        case .temperatureUnit: return "\(number(r.temperature)) °C"
        case .temperatureCondition: return "\(number(r.temperature)) °C, \(condition)"
        case .condition: return condition
        case .lowHigh: return lowHigh
        case .lowHighCondition: return "\(lowHigh), \(condition)"
        case .feelsLike: return german ? "gefühlt \(feels)" : "feels like \(feels)"
        case .temperatureFeelsLike: return german ? "\(temp) (gefühlt \(feels))" : "\(temp) (feels like \(feels))"
        case .rainChance: return rainText
        case .temperatureRainChance: return "\(temp), \(rainText)"
        case .wind: return wind
        case .temperatureWind: return "\(temp), \(wind)"
        }
    }

    /// "10°"; never "-0°".
    static func degrees(_ value: Double) -> String { "\(number(value))°" }

    static func number(_ value: Double) -> Int {
        let rounded = Int(value.rounded())
        return rounded == 0 ? 0 : rounded
    }
}

// MARK: - Settings shared by app and widget

enum WeatherSettings {
    static let refreshKey = "weatherRefreshMinutes"
    static let refreshChoices = [15, 30, 60, 120]
    static let defaultRefreshMinutes = 30
    private static let latitudeKey = "currentLatitude"
    private static let longitudeKey = "currentLongitude"

    static var sharedDefaults: UserDefaults? { UserDefaults(suiteName: WidgetDesignStorage.appGroupID) }

    static func refreshMinutes(from defaults: UserDefaults? = sharedDefaults) -> Int {
        let value = defaults?.integer(forKey: refreshKey) ?? 0
        return refreshChoices.contains(value) ? value : defaultRefreshMinutes
    }

    /// The last known position of the iPhone (saved by the app, or by the widget if allowed).
    static func currentCoordinates(from defaults: UserDefaults? = sharedDefaults) -> (latitude: Double, longitude: Double)? {
        guard let defaults, defaults.object(forKey: latitudeKey) != nil else { return nil }
        return (defaults.double(forKey: latitudeKey), defaults.double(forKey: longitudeKey))
    }

    static func saveCurrentCoordinates(latitude: Double, longitude: Double, to defaults: UserDefaults? = sharedDefaults) {
        defaults?.set(latitude, forKey: latitudeKey)
        defaults?.set(longitude, forKey: longitudeKey)
    }
}

/// The cached forecasts, one JSON file in the App Group, by `WeatherLocation.key`.
enum WeatherStorage {
    static let fileName = "weather.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [String: WeatherForecast] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: WeatherForecast].self, from: data)) ?? [:]
    }

    static func save(_ forecasts: [String: WeatherForecast], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(forecasts).write(to: url, options: .atomic)
    }
}

// MARK: - Open-Meteo

/// Fetches forecasts and searches places at Open-Meteo (free, no API key; credit in Settings).
enum WeatherService {
    static func forecastURL(latitude: Double, longitude: Double) -> URL {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,precipitation_probability"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,wind_speed_10m_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "forecast_days", value: "4"),
        ]
        return components.url!
    }

    static func fetchForecast(latitude: Double, longitude: Double, session: URLSession = .shared) async throws -> WeatherForecast {
        var request = URLRequest(url: forecastURL(latitude: latitude, longitude: longitude))
        request.timeoutInterval = 15
        let (data, _) = try await session.data(for: request)
        return try parseForecast(data, fetchedAt: .now)
    }

    /// Reads Open-Meteo's JSON (with `timeformat=unixtime`).
    static func parseForecast(_ data: Data, fetchedAt: Date) throws -> WeatherForecast {
        let r = try JSONDecoder().decode(ForecastResponse.self, from: data)
        let current = WeatherPoint(
            time: Date(timeIntervalSince1970: r.current.time), temperature: r.current.temperature_2m,
            apparentTemperature: r.current.apparent_temperature, code: Int(r.current.weather_code ?? 3),
            isDay: (r.current.is_day ?? 1) != 0, windSpeed: r.current.wind_speed_10m, rainChance: nil
        )
        let h = r.hourly
        let hours: [WeatherPoint] = h.time.indices.compactMap { i in
            guard let temperature = h.temperature_2m[safe: i] ?? nil else { return nil }
            return WeatherPoint(
                time: Date(timeIntervalSince1970: h.time[i]), temperature: temperature,
                apparentTemperature: h.apparent_temperature?[safe: i] ?? nil,
                code: Int((h.weather_code[safe: i] ?? nil) ?? 3),
                isDay: ((h.is_day?[safe: i] ?? nil) ?? 1) != 0,
                windSpeed: h.wind_speed_10m?[safe: i] ?? nil,
                rainChance: h.precipitation_probability?[safe: i] ?? nil
            )
        }
        let d = r.daily
        let days: [WeatherDay] = d.time.indices.compactMap { i in
            guard let low = d.temperature_2m_min[safe: i] ?? nil, let high = d.temperature_2m_max[safe: i] ?? nil else { return nil }
            return WeatherDay(
                start: Date(timeIntervalSince1970: d.time[i]), low: low, high: high,
                code: Int((d.weather_code[safe: i] ?? nil) ?? 3),
                windSpeed: d.wind_speed_10m_max?[safe: i] ?? nil,
                rainChance: d.precipitation_probability_max?[safe: i] ?? nil
            )
        }
        return WeatherForecast(
            fetchedAt: fetchedAt, latitude: r.latitude, longitude: r.longitude,
            current: current, hours: hours, days: days
        )
    }

    /// Places matching `query`, named in the iPhone's language where Open-Meteo knows it.
    static func searchPlaces(_ query: String, locale: Locale = .current, session: URLSession = .shared) async throws -> [WeatherLocation] {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "10"),
            URLQueryItem(name: "language", value: locale.language.languageCode?.identifier ?? "en"),
            URLQueryItem(name: "format", value: "json"),
        ]
        var request = URLRequest(url: components.url!)
        request.timeoutInterval = 15
        let (data, _) = try await session.data(for: request)
        return try parsePlaces(data)
    }

    static func parsePlaces(_ data: Data) throws -> [WeatherLocation] {
        let response = try JSONDecoder().decode(PlacesResponse.self, from: data)
        return (response.results ?? []).map { place in
            let parts = [place.name, place.admin1, place.country].compactMap { $0 }.filter { !$0.isEmpty }
            var unique: [String] = []
            for part in parts where !unique.contains(part) { unique.append(part) }
            return .fixed(name: unique.joined(separator: ", "), latitude: place.latitude, longitude: place.longitude)
        }
    }

    // Open-Meteo's field names.
    private struct ForecastResponse: Decodable {
        let latitude: Double
        let longitude: Double
        let current: Current
        let hourly: Hourly
        let daily: Daily

        struct Current: Decodable {
            let time: Double
            let temperature_2m: Double
            let apparent_temperature: Double?
            let weather_code: Double?
            let is_day: Double?
            let wind_speed_10m: Double?
        }

        struct Hourly: Decodable {
            let time: [Double]
            let temperature_2m: [Double?]
            let apparent_temperature: [Double?]?
            let weather_code: [Double?]
            let is_day: [Double?]?
            let wind_speed_10m: [Double?]?
            let precipitation_probability: [Double?]?
        }

        struct Daily: Decodable {
            let time: [Double]
            let weather_code: [Double?]
            let temperature_2m_max: [Double?]
            let temperature_2m_min: [Double?]
            let precipitation_probability_max: [Double?]?
            let wind_speed_10m_max: [Double?]?
        }
    }

    private struct PlacesResponse: Decodable {
        let results: [Place]?

        struct Place: Decodable {
            let name: String
            let latitude: Double
            let longitude: Double
            let country: String?
            let admin1: String?
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

/// Decides which forecasts are out of date and fetches them. Used by the app and the widget.
enum WeatherUpdater {
    /// Coordinates to fetch for `location`; `nil` for the current location before it is known.
    static func coordinates(for location: WeatherLocation, current: (latitude: Double, longitude: Double)?) -> (latitude: Double, longitude: Double)? {
        location.isCurrent ? current : (location.latitude, location.longitude)
    }

    /// Whether `cached` should be fetched again: older than the refresh interval, or (for the
    /// current location) more than about 5 km away from where the iPhone is now.
    static func needsUpdate(
        _ cached: WeatherForecast?, latitude: Double, longitude: Double, now: Date, refreshMinutes: Int
    ) -> Bool {
        guard let cached else { return true }
        if now.timeIntervalSince(cached.fetchedAt) >= TimeInterval(refreshMinutes * 60) - 60 { return true }
        return abs(cached.latitude - latitude) > 0.05 || abs(cached.longitude - longitude) > 0.05
    }

    /// Fetches what's out of date (or everything with `force`); keeps old forecasts on errors.
    static func update(
        _ locations: [WeatherLocation], in cache: [String: WeatherForecast], force: Bool = false, now: Date = .now
    ) async -> [String: WeatherForecast] {
        var result = cache
        let minutes = WeatherSettings.refreshMinutes()
        let current = WeatherSettings.currentCoordinates()
        var seen = Set<String>()
        for location in locations where seen.insert(location.key).inserted {
            guard let point = coordinates(for: location, current: current) else { continue }
            guard force || needsUpdate(cache[location.key], latitude: point.latitude, longitude: point.longitude,
                                       now: now, refreshMinutes: minutes) else { continue }
            if var forecast = try? await WeatherService.fetchForecast(latitude: point.latitude, longitude: point.longitude) {
                // Remember where we asked for, so moving is noticed (Open-Meteo snaps to its grid).
                forecast.latitude = point.latitude
                forecast.longitude = point.longitude
                result[location.key] = forecast
            }
        }
        return result
    }
}

// MARK: - Tile

/// A weather component as drawn in a tile: icon and/or text, in the component's style.
struct WeatherTileContent: View {
    let text: TextSnapshot
    let date: Date
    @Environment(\.widgetComponents) private var components
    @Environment(\.widgetTextScale) private var textScale

    var body: some View {
        let options = text.weather ?? WeatherOptions()
        let reading = components.weather[options.location.key]?.reading(for: options.timeframe, at: date)
        var style = text.style
        style.text = WeatherText.text(reading, format: options.format)
        let icon = reading.map { iconView($0, options: options) }
        let showsIcon = icon != nil && (options.showsIcon || options.iconPosition == .iconOnly)

        return Group {
            if showsIcon, let icon {
                switch options.iconPosition {
                case .leading:
                    HStack(spacing: 4) {
                        icon
                        StyledText(style: style, lineLimit: 1)
                    }
                case .top:
                    VStack(alignment: text.alignment.horizontalAlignment, spacing: 2) {
                        icon
                        StyledText(style: style)
                    }
                case .iconOnly:
                    icon
                }
            } else {
                StyledText(style: style)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WeatherText.text(reading, format: .temperatureCondition))
    }

    private func iconView(_ reading: WeatherReading, options: WeatherOptions) -> some View {
        let size = text.textSize * options.iconScale * textScale
        let textColor = text.colorHex.isEmpty ? Color.primary : HexColor.color(from: text.colorHex)
        return Image(systemName: WeatherCondition.symbolName(code: reading.code, isDay: reading.isDay))
            .symbolRenderingMode(options.iconColorHex.isEmpty ? .multicolor : .monochrome)
            .foregroundStyle(options.iconColorHex.isEmpty ? textColor : HexColor.color(from: options.iconColorHex))
            .overlay {
                // The unfilled symbol traces the edges of the filled one, in the text color.
                if options.showsIconOutline {
                    Image(systemName: WeatherCondition.outlineSymbolName(code: reading.code, isDay: reading.isDay))
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(textColor.opacity(0.6))
                }
            }
            .font(.system(size: size))
    }
}
