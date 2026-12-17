import Foundation
import SwiftUI
import AppKit

// MARK: - Theme

enum Theme {
    // Neutral surfaces: true greys, as on odo's site. Adapts to light / dark.
    static let background = dynamic(light: 0xF4F4F4, dark: 0x0B0B0B)
    static let card = dynamic(light: 0xE9E9E9, dark: 0x181818)
    static let cardRaised = dynamic(light: 0xFCFCFC, dark: 0x242424)
    /// Base ink colour; use with opacity for secondary text, hairlines and tracks
    static let ink = dynamic(light: 0x0B0B0B, dark: 0xF4F4F4)
    static let hairline = ink.opacity(0.07)

    // Brand colours, fixed in both appearances: lime only ever sits on black
    static let brandLime = Color(nsColor: NSColor(srgbRed: 0xDC / 255.0, green: 1, blue: 0x50 / 255.0, alpha: 1))
    static let brandBlack = Color(nsColor: NSColor(srgbRed: 0x0B / 255.0, green: 0x0B / 255.0, blue: 0x0B / 255.0, alpha: 1))

    /// The Monochrome colour scheme: the accent colours below swap lime for
    /// ink. Set from AppSettings; views rebuild on change (`.id` on the roots).
    static var monochrome = false

    // The one accent, reserved for data (current year, progress, markers).
    // Brand lime for fills in both appearances; on light grey a thin lime line
    // or lime text won't read, so light mode draws those in black.
    /// Fills: bars, progress, day dots and switches
    static let accent = accented(light: 0xC3E62E, dark: 0xDCFF50, monoLight: 0x0B0B0B, monoDark: 0xF4F4F4)
    /// Icons and text drawn on an accent fill
    static let onAccent = accented(light: 0x0B0B0B, dark: 0x0B0B0B, monoLight: 0xF4F4F4, monoDark: 0x0B0B0B)
    /// Chart lines and their dots: a deeper lime, so a 2pt line holds up on light grey
    static let accentInk = accented(light: 0x7FAA00, dark: 0xDCFF50, monoLight: 0x0B0B0B, monoDark: 0xF4F4F4)
    /// The "you are here" tick at the end of a lime fill
    static let progressTick = accented(light: 0x0B0B0B, dark: 0xDCFF50, monoLight: 0x0B0B0B, monoDark: 0xF4F4F4)
    /// Soft fill under a line chart, solid so it reads the same on any card
    static let accentWash = accented(light: 0xDDEDA6, dark: 0x3C4220, monoLight: 0xD2D2D2, monoDark: 0x343434)
    /// Ahead of pace, up on last year: lime, deepened in light mode to read as text
    static let positive = accented(light: 0x4D7A00, dark: 0xDCFF50, monoLight: 0x0B0B0B, monoDark: 0xF4F4F4)
    /// The lap in the mark on its black tile
    static let markLap = accented(light: 0xDCFF50, dark: 0xDCFF50, monoLight: 0xF4F4F4, monoDark: 0xF4F4F4)
    /// Behind pace or down on last year: plain ink, so the minus sign does the
    /// work and red stays for things that are actually wrong
    static let behind = ink
    /// Errors and warnings only
    static let negative = dynamic(light: 0xC83A32, dark: 0xFF6B5F)
    static let gold = dynamic(light: 0xA66A11, dark: 0xE8B44A)
    static let silver = dynamic(light: 0x8A9099, dark: 0xC4CAD3)
    static let bronze = dynamic(light: 0x9A5B2E, dark: 0xC98A5A)

    static let textPrimary = ink
    static let textSecondary = ink.opacity(0.55)
    static let textTertiary = ink.opacity(0.35)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        accented(light: light, dark: dark, monoLight: light, monoDark: dark)
    }

    /// A colour that follows both the appearance and the colour scheme
    private static func accented(light: UInt32, dark: UInt32, monoLight: UInt32, monoDark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = monochrome ? (isDark ? monoDark : monoLight) : (isDark ? dark : light)
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

// MARK: - Strava API Response Models

struct StravaTokenResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Int
    let athlete: StravaAthlete?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresAt = "expires_at"
        case athlete
    }
}

struct StravaAthlete: Codable {
    let id: Int
    let firstname: String?
    let lastname: String?
}

struct StravaActivity: Codable {
    let id: Int
    let name: String
    let distance: Double
    let totalElevationGain: Double
    let sportType: String
    let startDate: String
    let movingTime: Int
    let commute: Bool?
    /// Strava workout_type: 1/11 race, 2 long run, 3/12 workout (run/ride)
    let workoutType: Int?
    // For training load (Fitness tab). Strava leaves these out when there's no data
    let averageHeartrate: Double?
    let maxHeartrate: Double?
    let sufferScore: Double?
    let weightedAverageWatts: Double?

    /// Strava sport type, used for type filtering within a sport
    var subType: String { sportType }

    /// Cross-cutting tags (an activity can be a Ride *and* a Commute or Race)
    var tags: [String] {
        var tags: [String] = []
        if commute == true { tags.append("Commute") }
        switch workoutType {
        case 1, 11: tags.append("Race")
        case 2: tags.append("Long Run")
        case 3, 12: tags.append("Workout")
        default: break
        }
        return tags
    }

    enum CodingKeys: String, CodingKey {
        case id, name, distance, commute
        case workoutType = "workout_type"
        case totalElevationGain = "total_elevation_gain"
        case sportType = "sport_type"
        case startDate = "start_date"
        case movingTime = "moving_time"
        case averageHeartrate = "average_heartrate"
        case maxHeartrate = "max_heartrate"
        case sufferScore = "suffer_score"
        case weightedAverageWatts = "weighted_average_watts"
    }
}

// MARK: - Sport Categories

enum SportCategory: Identifiable, Hashable {
    /// Every sport that isn't hidden, each with its own filters applied
    case all
    case sport(String) // Dynamic, derived from activity data

    var id: String { rawValue }

    /// Key for goals and settings
    var rawValue: String {
        switch self {
        case .all: return "All"
        case .sport(let name): return name
        }
    }

    var displayName: String {
        self == .all ? "All sports" : rawValue
    }

    // Maps Strava sport_type strings to a display name
    private static let sportTypeMap: [String: String] = [
        "Ride": "Cycling",
        "MountainBikeRide": "Cycling",
        "GravelRide": "Cycling",
        "EBikeRide": "Cycling",
        "VirtualRide": "Cycling",
        "Handcycle": "Cycling",
        "Velomobile": "Cycling",
        "EMountainBikeRide": "Cycling",
        "Run": "Running",
        "TrailRun": "Running",
        "VirtualRun": "Running",
        "Walk": "Walking",
        "Hike": "Walking",
        "Swim": "Swimming",
        "NordicSki": "Nordic Ski",
        "AlpineSki": "Alpine Ski",
        "BackcountrySki": "Backcountry Ski",
        "Snowboard": "Snowboard",
        "Kayaking": "Kayaking",
        "Rowing": "Rowing",
        "VirtualRow": "Rowing",
        "StandUpPaddling": "SUP",
        "Surfing": "Surfing",
        "Kitesurf": "Kitesurf",
        "Windsurf": "Windsurf",
        "RockClimbing": "Climbing",
        "IceSkate": "Ice Skating",
        "InlineSkate": "Inline Skating",
        "Skateboard": "Skateboard",
        "Crossfit": "Crossfit",
        "WeightTraining": "Weights",
        "Yoga": "Yoga",
        "Pilates": "Pilates",
        "Elliptical": "Elliptical",
        "StairStepper": "Stair Stepper",
        "Wheelchair": "Wheelchair",
        "Golf": "Golf",
        "Soccer": "Soccer",
        "Tennis": "Tennis",
        "TableTennis": "Table Tennis",
        "Pickleball": "Pickleball",
        "Racquetball": "Racquetball",
        "Squash": "Squash",
        "Badminton": "Badminton",
        "Sail": "Sailing",
        "Snowshoe": "Snowshoe",
        "Workout": "Workout",
        "HighIntensityIntervalTraining": "HIIT",
        "RollerSki": "Roller Ski",
        "Canoeing": "Canoeing",
    ]

    private static let iconMap: [String: String] = [
        "Cycling": "figure.outdoor.cycle",
        "Running": "figure.run",
        "Walking": "figure.walk",
        "Swimming": "figure.pool.swim",
        "Pilates": "figure.pilates",
        "Yoga": "figure.yoga",
        "Weights": "figure.strengthtraining.traditional",
        "Crossfit": "figure.cross.training",
        "HIIT": "figure.highintensity.intervaltraining",
        "Workout": "figure.mixed.cardio",
        "Elliptical": "figure.elliptical",
        "Stair Stepper": "figure.stair.stepper",
        "Rowing": "figure.rower",
        "Kayaking": "oar.2.crossed",
        "Canoeing": "oar.2.crossed",
        "SUP": "figure.surfing",
        "Surfing": "figure.surfing",
        "Kitesurf": "figure.surfing",
        "Windsurf": "figure.surfing",
        "Sailing": "sailboat",
        "Nordic Ski": "figure.skiing.crosscountry",
        "Roller Ski": "figure.skiing.crosscountry",
        "Backcountry Ski": "figure.skiing.crosscountry",
        "Alpine Ski": "figure.skiing.downhill",
        "Snowboard": "figure.snowboarding",
        "Snowshoe": "figure.hiking",
        "Climbing": "figure.climbing",
        "Ice Skating": "figure.skating",
        "Inline Skating": "figure.skating",
        "Skateboard": "figure.skateboarding",
        "Wheelchair": "figure.roll",
        "Golf": "figure.golf",
        "Soccer": "figure.soccer",
        "Tennis": "figure.tennis",
        "Table Tennis": "figure.table.tennis",
        "Badminton": "figure.badminton",
        "Squash": "figure.racquetball",
        "Racquetball": "figure.racquetball",
        "Pickleball": "figure.pickleball",
    ]

    /// SF Symbol for the sport, falling back to a generic figure if unavailable
    var icon: String {
        if self == .all { return "square.grid.2x2" }
        let name = Self.iconMap[rawValue] ?? "figure.mixed.cardio"
        return NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil ? name : "figure.mixed.cardio"
    }

    static func from(sportType: String) -> SportCategory {
        let name = sportTypeMap[sportType] ?? sportType
        return .sport(name)
    }

    /// Whether a given activity's sport type belongs to this category
    func matches(sportType: String) -> Bool {
        switch self {
        case .all: return true
        case .sport(let name): return Self.from(sportType: sportType) == .sport(name)
        }
    }
}

/// "VirtualRide" -> "Virtual Ride", "EBikeRide" -> "E-Bike Ride"
func subTypeDisplayName(_ subType: String) -> String {
    let special = ["EBikeRide": "E-Bike Ride", "EMountainBikeRide": "E-MTB Ride", "HighIntensityIntervalTraining": "HIIT"]
    if let name = special[subType] { return name }
    var result = ""
    for (i, ch) in subType.enumerated() {
        if i > 0 && ch.isUppercase { result.append(" ") }
        result.append(ch)
    }
    return result
}

/// How a tag (Commute, Race…) filters a sport's activities
enum TagMode: String {
    case any      // tag doesn't matter
    case exclude  // hide activities with this tag
    case only     // show only activities with this tag
}

// MARK: - Per-Sport Goals

struct SportGoal: Codable, Equatable {
    var distanceMiles: Double
    var elevationFeet: Double
    var timeHours: Double
    /// Goals switched off in Settings, keeping their numbers: "distance",
    /// "elevation", "time", and "week" for the This week card
    var off: Set<String> = []

    init(distanceMiles: Double, elevationFeet: Double, timeHours: Double = 0, off: Set<String> = []) {
        self.distanceMiles = distanceMiles
        self.elevationFeet = elevationFeet
        self.timeHours = timeHours
        self.off = off
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        distanceMiles = try c.decode(Double.self, forKey: .distanceMiles)
        elevationFeet = try c.decode(Double.self, forKey: .elevationFeet)
        timeHours = try c.decodeIfPresent(Double.self, forKey: .timeHours) ?? 0
        off = try c.decodeIfPresent(Set<String>.self, forKey: .off) ?? []
    }

    func isOn(_ key: String) -> Bool { !off.contains(key) }

    /// The goal as the popover sees it: switched-off goals read as 0
    var effective: SportGoal {
        SportGoal(distanceMiles: isOn("distance") ? distanceMiles : 0,
                  elevationFeet: isOn("elevation") ? elevationFeet : 0,
                  timeHours: isOn("time") ? timeHours : 0,
                  off: off)
    }
}

// MARK: - App Models

struct YearStats {
    let year: Int
    var totalDistance: Double = 0    // miles
    var totalElevation: Double = 0   // feet
    var totalTime: Double = 0        // hours
    var distanceToDate: Double = 0   // miles at current day-of-year
    var elevationToDate: Double = 0  // feet at current day-of-year
    var timeToDate: Double = 0       // hours at current day-of-year
    var activityCount: Int = 0
    var activityCountToDate: Int = 0
}

func formatTime(_ hours: Double) -> String {
    let totalMinutes = Int(hours * 60)
    let h = totalMinutes / 60
    let m = totalMinutes % 60
    if h > 0 {
        return "\(h)h \(m)m"
    }
    return "\(m)m"
}

// MARK: - Sync Status

enum SyncStatus: Equatable {
    case idle
    /// Fetching `year`; `fetched` counts activities downloaded so far this sync
    case syncing(year: Int, fetched: Int)
    case rateLimited(until: Date)
    case done

    var isActive: Bool {
        if case .syncing = self { return true }
        return false
    }

    var description: String {
        switch self {
        case .idle: return ""
        case .syncing(let year, let fetched):
            return fetched > 0 ? "Syncing \(year) · \(fetched.formatted()) activities" : "Syncing \(year)…"
        case .rateLimited(let until):
            return "Strava limit hit · resumes \(until.shortTimeOrTomorrow)"
        case .done: return "Synced"
        }
    }
}

// MARK: - Helpers

extension Date {
    /// "14:45" today, "tomorrow 00:00" after midnight
    var shortTimeOrTomorrow: String {
        let time = formatted(date: .omitted, time: .shortened)
        return Calendar.current.isDateInToday(self) ? time : "tomorrow \(time)"
    }
}

let kMetersToMiles = 0.000621371
let kMetersToFeet = 3.28084

/// NumberFormatters are slow to make, so keep one per decimal count
private var numberFormatters: [Int: NumberFormatter] = [:]

func formatNumber(_ value: Double, decimals: Int = 1) -> String {
    let formatter: NumberFormatter
    if let cached = numberFormatters[decimals] {
        formatter = cached
    } else {
        formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals
        numberFormatters[decimals] = formatter
    }
    return formatter.string(from: NSNumber(value: value)) ?? "0"
}

/// DateFormatters are slow to make too; one per format string
private var dateFormatters: [String: DateFormatter] = [:]

func formatDate(_ date: Date, _ format: String) -> String {
    if let f = dateFormatters[format] { return f.string(from: date) }
    let f = DateFormatter()
    f.dateFormat = format
    dateFormatters[format] = f
    return f.string(from: date)
}

/// Strava's dates ("2026-11-23T07:30:00Z"), parsed by hand: an
/// ISO8601DateFormatter takes ~60µs a date, which adds up to most of a
/// second across a few thousand activities on every redraw.
enum StravaDate {
    private static let fallback: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let plain = ISO8601DateFormatter()

    static func parse(_ string: String) -> Date? {
        if let date = fast(string) { return date }
        return plain.date(from: string) ?? fallback.date(from: string)
    }

    /// yyyy-MM-ddTHH:mm:ss then Z (fractional seconds ignored); nil for anything else
    private static func fast(_ string: String) -> Date? {
        var utf8 = string.utf8.makeIterator()
        var bytes: [UInt8] = []
        bytes.reserveCapacity(20)
        while let b = utf8.next(), bytes.count < 20 { bytes.append(b) }
        guard bytes.count >= 20, bytes[4] == 45, bytes[7] == 45, bytes[10] == 84,
              bytes[13] == 58, bytes[16] == 58, bytes[19] == 90 || bytes[19] == 46 else { return nil }
        func n(_ from: Int, _ count: Int) -> Int? {
            var v = 0
            for i in from..<(from + count) {
                let d = Int(bytes[i]) - 48
                guard (0...9).contains(d) else { return nil }
                v = v * 10 + d
            }
            return v
        }
        guard let y = n(0, 4), let m = n(5, 2), let d = n(8, 2),
              let h = n(11, 2), let mi = n(14, 2), let sec = n(17, 2),
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        // Days since 1970-01-01 (Howard Hinnant's days_from_civil)
        let yy = m <= 2 ? y - 1 : y
        let era = (yy >= 0 ? yy : yy - 399) / 400
        let yoe = yy - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        let days = era * 146_097 + doe - 719_468
        return Date(timeIntervalSince1970: TimeInterval(days * 86_400 + h * 3600 + mi * 60 + sec))
    }
}

extension Date {
    func timeAgoDisplay() -> String {
        let seconds = -self.timeIntervalSinceNow
        if seconds < 60 { return "just now" }
        if seconds < 3600 { return "\(Int(seconds / 60)) min ago" }
        if seconds < 86400 { return "\(Int(seconds / 3600))h ago" }
        return "\(Int(seconds / 86400))d ago"
    }
}
