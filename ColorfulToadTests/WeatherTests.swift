import Foundation
import Testing
import UIKit
@testable import ColorfulToad

/// The Weather component: Open-Meteo parsing, picking the right hour/day, and the texts.
struct WeatherTests {
    /// Monday 21 December 2026, 00:00 UTC (the sample place is in UTC).
    let midnight: Double = 1_797_811_200

    /// Open-Meteo's answer with `timeformat=unixtime`, shortened: 3 hours, 3 days.
    var sampleJSON: Data {
        let m = midnight
        let json = """
        {"latitude":52.52,"longitude":13.42,"utc_offset_seconds":0,
         "current":{"time":\(m + 36_000),"interval":900,"temperature_2m":9.6,"apparent_temperature":6.8,
                    "weather_code":61,"is_day":1,"wind_speed_10m":12.4},
         "hourly":{"time":[\(m + 36_000),\(m + 39_600),\(m + 46_800)],
                   "temperature_2m":[9.6,10.4,-0.3],"apparent_temperature":[6.8,7.5,-3.0],
                   "weather_code":[61,3,0],"is_day":[1,1,0],"wind_speed_10m":[12.4,14.0,5.0],
                   "precipitation_probability":[40,20,null]},
         "daily":{"time":[\(m),\(m + 86_400),\(m + 172_800)],
                  "weather_code":[61,71,0],"temperature_2m_max":[14.2,3.0,5.5],"temperature_2m_min":[7.6,-2.4,-4.0],
                  "precipitation_probability_max":[80,60,0],"wind_speed_10m_max":[20.0,15.0,8.0]}}
        """
        return Data(json.utf8)
    }

    let english = Locale(identifier: "en_US")
    let german = Locale(identifier: "de_DE")

    private func forecast() throws -> WeatherForecast {
        try WeatherService.parseForecast(sampleJSON, fetchedAt: Date(timeIntervalSince1970: midnight + 36_000))
    }

    private func at(_ seconds: Double) -> Date { Date(timeIntervalSince1970: midnight + seconds) }

    @Test func parsesOpenMeteo() throws {
        let f = try forecast()
        #expect(f.current.temperature == 9.6)
        #expect(f.current.code == 61)
        #expect(f.hours.count == 3)
        #expect(f.hours[2].rainChance == nil)
        #expect(f.days.count == 3)
        #expect(f.days[1].low == -2.4)
    }

    @Test func nowUsesCurrentWithTheHoursRainChance() throws {
        let reading = try #require(try forecast().reading(for: .now, at: at(36_600)))
        #expect(reading.temperature == 9.6)
        #expect(reading.rainChance == 40)
        #expect(reading.low == 7.6 && reading.high == 14.2)
    }

    @Test func hoursAheadPickTheRightHour() throws {
        let f = try forecast()
        #expect(f.reading(for: .in1Hour, at: at(36_600))?.temperature == 10.4)
        #expect(f.reading(for: .in3Hours, at: at(36_000))?.temperature == -0.3)
        // Beyond the forecast: nothing, so the tile shows "–".
        #expect(f.reading(for: .in12Hours, at: at(36_000)) == nil)
    }

    @Test func daysUseLowAndHigh() throws {
        let f = try forecast()
        let tomorrow = try #require(f.reading(for: .tomorrow, at: at(36_000)))
        #expect(tomorrow.low == -2.4 && tomorrow.high == 3.0 && tomorrow.code == 71)
        #expect(f.reading(for: .dayAfterTomorrow, at: at(36_000))?.high == 5.5)
        #expect(f.reading(for: .today, at: at(36_000))?.temperature == 14.2)
        // On Tuesday, "day after tomorrow" would be Thursday, which isn't in the sample.
        #expect(f.reading(for: .dayAfterTomorrow, at: at(86_400 + 3600)) == nil)
    }

    @Test func formatsInEnglish() {
        let r = WeatherReading.sample
        #expect(WeatherText.text(r, format: .temperature, locale: english) == "10°")
        #expect(WeatherText.text(r, format: .temperatureUnit, locale: english) == "10 °C")
        #expect(WeatherText.text(r, format: .temperatureCondition, locale: english) == "10 °C, rainy")
        #expect(WeatherText.text(r, format: .condition, locale: english) == "rainy")
        #expect(WeatherText.text(r, format: .lowHigh, locale: english) == "8° / 14°")
        #expect(WeatherText.text(r, format: .lowHighCondition, locale: english) == "8° / 14°, rainy")
        #expect(WeatherText.text(r, format: .feelsLike, locale: english) == "feels like 7°")
        #expect(WeatherText.text(r, format: .temperatureRainChance, locale: english) == "10°, 40% rain")
        #expect(WeatherText.text(r, format: .wind, locale: english) == "12 km/h")
    }

    @Test func formatsInGerman() {
        let r = WeatherReading.sample
        #expect(WeatherText.text(r, format: .temperatureCondition, locale: german) == "10 °C, regnerisch")
        #expect(WeatherText.text(r, format: .feelsLike, locale: german) == "gefühlt 7°")
    }

    @Test func missingWeatherAndNegativeZero() {
        #expect(WeatherText.text(nil, format: .temperatureCondition) == "–")
        #expect(WeatherText.degrees(-0.3) == "0°")
        #expect(WeatherText.degrees(-2.6) == "-3°")
    }

    @Test func iconsForDayAndNight() {
        #expect(WeatherCondition.symbolName(code: 0, isDay: true) == "sun.max.fill")
        #expect(WeatherCondition.symbolName(code: 0, isDay: false) == "moon.stars.fill")
        #expect(WeatherCondition.symbolName(code: 61, isDay: true) == "cloud.rain.fill")
        #expect(WeatherCondition.symbolName(code: 95, isDay: true) == "cloud.bolt.rain.fill")
    }

    @Test func outlineIsTheUnfilledSymbol() {
        #expect(WeatherCondition.outlineSymbolName(code: 61, isDay: true) == "cloud.rain")
        #expect(WeatherCondition.outlineSymbolName(code: 0, isDay: false) == "moon.stars")
        // Every outline symbol exists, for every code and day/night.
        for code in [0, 1, 2, 3, 45, 51, 56, 61, 65, 71, 80, 82, 95] {
            for isDay in [true, false] {
                #expect(UIImage(systemName: WeatherCondition.outlineSymbolName(code: code, isDay: isDay)) != nil)
                #expect(UIImage(systemName: WeatherCondition.symbolName(code: code, isDay: isDay)) != nil)
            }
        }
    }

    @Test func oldOptionsGetAnOutline() {
        #expect(WeatherOptions.decoded(from: #"{"format":"lowHigh"}"#).showsIconOutline)
    }

    @Test func optionsSurviveJSONAndFillMissingValues() throws {
        var options = WeatherOptions()
        options.location = .fixed(name: "Berlin, Germany", latitude: 52.52, longitude: 13.41)
        options.timeframe = .tomorrow
        options.iconColorHex = "#FF0000"
        #expect(WeatherOptions.decoded(from: options.json) == options)
        #expect(WeatherOptions.decoded(from: "") == WeatherOptions())
        #expect(WeatherOptions.decoded(from: #"{"timeframe":"in3Hours"}"#).timeframe == .in3Hours)
        #expect(WeatherOptions.decoded(from: #"{"timeframe":"in3Hours"}"#).format == .temperatureCondition)
    }

    @Test func locationKeys() {
        #expect(WeatherLocation.current.key == "current")
        #expect(WeatherLocation.fixed(name: "B", latitude: 52.52, longitude: 13.41).key == "52.520,13.410")
    }

    @Test func refreshesWhenOldOrMoved() throws {
        let f = try forecast() // fetched at 10:00, asked for 52.52 / 13.42
        let tenPast = at(36_000 + 600)
        #expect(!WeatherUpdater.needsUpdate(f, latitude: 52.52, longitude: 13.42, now: tenPast, refreshMinutes: 30))
        #expect(WeatherUpdater.needsUpdate(f, latitude: 52.52, longitude: 13.42, now: at(36_000 + 1800), refreshMinutes: 30))
        #expect(WeatherUpdater.needsUpdate(f, latitude: 48.14, longitude: 11.58, now: tenPast, refreshMinutes: 30))
        #expect(WeatherUpdater.needsUpdate(nil, latitude: 0, longitude: 0, now: tenPast, refreshMinutes: 30))
    }

    @Test func parsesPlaces() throws {
        let json = #"{"results":[{"name":"Berlin","latitude":52.52,"longitude":13.41,"country":"Deutschland","admin1":"Berlin"}]}"#
        let places = try WeatherService.parsePlaces(Data(json.utf8))
        #expect(places.first?.name == "Berlin, Deutschland")
        #expect(places.first?.isCurrent == false)
        #expect(try WeatherService.parsePlaces(Data("{}".utf8)).isEmpty)
    }

    @Test func snapshotKeepsWeatherOptions() throws {
        var options = WeatherOptions()
        options.format = .lowHigh
        let snapshot = TextSnapshot(
            id: UUID(), name: "Weather", text: "", width: 3, height: 1, font: .standard, textSize: 17,
            colorHex: "", isBold: false, isItalic: false, alignment: .leading, kind: .weather, weather: options
        )
        let decoded = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(decoded.kind == .weather)
        #expect(decoded.weather?.format == .lowHigh)
    }
}
