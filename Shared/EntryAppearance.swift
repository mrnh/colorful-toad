import SwiftUI
import UIKit

/// Shape drawn behind an entry's icon.
enum EntryShape: String, CaseIterable, Identifiable, Codable {
    case circle, triangle, square, pentagon, hexagon

    var id: String { rawValue }

    /// The square became "Rectangle" once width and height could differ; the stored value stays "square".
    var displayName: String {
        switch self {
        case .square: "Rectangle"
        default: rawValue.capitalized
        }
    }

    /// Circle and rectangle can be stretched (ellipse, rectangle) with their own width and height.
    var isStretchable: Bool { self == .circle || self == .square }

    /// Shown directly in the editor; the others sit behind "More".
    static let primary: [EntryShape] = [.circle, .square]
    static let more: [EntryShape] = [.triangle, .pentagon, .hexagon]

    /// The shape filling a rectangle of any proportions (ellipse / rectangle).
    var stretchedShape: AnyShape {
        switch self {
        case .circle: AnyShape(Ellipse())
        case .square: AnyShape(Rectangle())
        default: shape
        }
    }

    /// Number of corners; `nil` for the circle.
    var sides: Int? {
        switch self {
        case .circle: nil
        case .triangle: 3
        case .square: 4
        case .pentagon: 5
        case .hexagon: 6
        }
    }

    var shape: AnyShape {
        if let sides { AnyShape(RegularPolygon(sides: sides)) } else { AnyShape(Circle()) }
    }
}

/// A regular polygon with one corner pointing up (the square sits flat).
struct RegularPolygon: Shape {
    let sides: Int

    func path(in rect: CGRect) -> Path {
        let points = Self.corners(sides: sides, in: rect)
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.closeSubpath()
        return path
    }

    static func corners(sides: Int, in rect: CGRect) -> [CGPoint] {
        guard sides >= 3 else { return [] }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        // Start at the top; rotate the square by 45° so it sits on an edge.
        let start = -Double.pi / 2 + (sides == 4 ? Double.pi / 4 : 0)
        return (0..<sides).map { index in
            let angle = start + Double(index) * 2 * .pi / Double(sides)
            return CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
        }
    }
}

/// Monochrome SF Symbols offered as entry icons.
enum EntryIcons {
    /// 250 symbols available since iOS 17. The first 30 were the original choice.
    static let all: [String] = [
        "star.fill", "heart.fill", "bolt.fill", "leaf.fill", "flame.fill", "drop.fill",
        "sun.max.fill", "moon.fill", "book.fill", "pencil", "dumbbell.fill", "figure.walk",
        "figure.run", "bicycle", "bed.double.fill", "cup.and.saucer.fill", "fork.knife", "pills.fill",
        "brain.head.profile", "music.note", "paintbrush.fill", "house.fill", "cart.fill", "phone.fill",
        "envelope.fill", "dollarsign.circle.fill", "graduationcap.fill", "pawprint.fill", "tree.fill", "checkmark",
        "figure.yoga", "figure.strengthtraining.traditional", "figure.pool.swim", "figure.hiking", "figure.mind.and.body", "figure.outdoor.cycle",
        "soccerball", "basketball.fill", "tennis.racket", "skateboard.fill", "trophy.fill", "medal.fill",
        "stopwatch.fill", "timer", "alarm.fill", "calendar", "checklist", "target",
        "flag.fill", "bell.fill", "lightbulb.fill", "gift.fill", "camera.fill", "film.fill",
        "tv.fill", "gamecontroller.fill", "headphones", "guitars.fill", "pianokeys", "mic.fill",
        "paintpalette.fill", "scissors", "hammer.fill", "wrench.and.screwdriver.fill", "laptopcomputer", "iphone",
        "globe.europe.africa.fill", "map.fill", "airplane", "car.fill", "tram.fill", "mountain.2.fill",
        "beach.umbrella.fill", "tent.fill", "snowflake", "cloud.sun.fill", "umbrella.fill", "carrot.fill",
        "birthday.cake.fill", "mug.fill", "wineglass.fill", "takeoutbag.and.cup.and.straw.fill", "cross.case.fill", "stethoscope",
        "bandage.fill", "lungs.fill", "eye.fill", "hands.clap.fill", "face.smiling", "person.2.fill",
        "message.fill", "creditcard.fill", "banknote.fill", "chart.line.uptrend.xyaxis", "briefcase.fill", "books.vertical.fill",
        "newspaper.fill", "doc.text.fill", "sparkles", "dog.fill", "heart.circle.fill", "star.circle.fill",
        "bolt.heart.fill", "leaf.circle.fill", "flame.circle.fill", "drop.circle.fill", "sun.min.fill", "sun.haze.fill",
        "sunset.fill", "moon.circle.fill", "cloud.fill", "cloud.rain.fill", "cloud.bolt.fill", "cloud.snow.fill",
        "wind", "tornado", "thermometer.sun.fill", "rainbow", "figure.cross.training", "figure.dance",
        "figure.boxing", "figure.climbing", "figure.rower", "figure.skiing.downhill", "figure.snowboarding", "figure.surfing",
        "figure.golf", "figure.archery", "figure.martial.arts", "figure.pilates", "figure.stairs", "figure.step.training",
        "figure.core.training", "figure.flexibility", "figure.highintensity.intervaltraining", "figure.jumprope", "figure.walk.motion", "figure.wave",
        "figure.stand", "baseball.fill", "football.fill", "volleyball.fill", "tennisball.fill", "hockey.puck.fill",
        "cricket.ball.fill", "dumbbell", "sportscourt.fill", "heart.text.square.fill", "waveform.path.ecg", "cross.fill",
        "syringe.fill", "pill.fill", "bed.double.circle.fill", "brain", "ear.fill", "nose.fill",
        "mouth.fill", "hand.raised.fill", "hand.thumbsup.fill", "apple.logo", "leaf.arrow.triangle.circlepath", "fish.circle.fill",
        "carrot", "birthday.cake", "cup.and.saucer", "wineglass", "popcorn.fill", "frying.pan.fill",
        "refrigerator.fill", "oven.fill", "house.circle.fill", "sofa.fill", "lamp.desk.fill", "bathtub.fill",
        "toilet.fill", "washer", "dishwasher.fill", "trash.circle.fill", "shippingbox.fill", "bag.fill",
        "basket.fill", "cart.circle.fill", "book.closed.fill", "text.book.closed.fill", "magazine.fill", "bookmark.fill",
        "graduationcap", "pencil.and.outline", "highlighter", "paperclip", "folder.fill", "tray.full.fill",
        "archivebox.fill", "note.text", "list.clipboard.fill", "calendar.circle.fill", "clock.arrow.circlepath", "alarm",
        "deskclock.fill", "hourglass.bottomhalf.filled", "music.note.list", "music.mic", "speaker.wave.2.fill", "radio.fill",
        "headphones.circle.fill", "play.circle.fill", "film.stack", "theatermasks.fill", "paintbrush.pointed.fill", "pencil.tip.crop.circle",
        "camera.aperture", "photo.on.rectangle.angled", "scribble.variable", "laptopcomputer.and.iphone", "desktopcomputer", "display",
        "applewatch", "keyboard", "printer.fill", "wifi", "antenna.radiowaves.left.and.right", "battery.100percent.bolt",
        "envelope.open.fill", "paperplane.fill", "phone.circle.fill", "video.fill", "bubble.left.fill", "quote.bubble.fill",
        "person.fill", "person.3.fill", "figure.and.child.holdinghands", "heart.circle", "dollarsign.square.fill", "eurosign.circle.fill",
        "chart.bar.fill", "chart.pie.fill", "percent", "bag.circle.fill", "tag.fill", "car.circle.fill",
        "bicycle.circle.fill", "airplane.circle.fill", "sailboat.fill", "ferry.fill", "train.side.front.car", "fuelpump.fill",
        "location.fill", "map.circle.fill", "globe.americas.fill", "pawprint.circle.fill",
    ]
    static let `default` = "star.fill"

    /// Icons whose name contains every word of `query` (e.g. "heart", "figure run").
    /// Dots and dashes in names count as spaces, so "arrow up" finds "arrow.up.circle.fill".
    static func matching(_ query: String, in icons: [String] = all) -> [String] {
        let words = query.lowercased().split(whereSeparator: { $0 == " " || $0 == "." }).map(String.init)
        guard !words.isEmpty else { return icons }
        return icons.filter { name in
            let searchable = name.replacingOccurrences(of: ".", with: " ")
            return words.allSatisfy { searchable.contains($0) }
        }
    }
}

/// Colors are stored as "#RRGGBB" so they survive app updates and are easy to read.
enum HexColor {
    static let `default` = "#34C759"

    /// Parses "#RRGGBB" (or "RRGGBB") into components 0…1.
    static func components(from hex: String) -> (red: Double, green: Double, blue: Double)? {
        var string = hex.trimmingCharacters(in: .whitespaces)
        if string.hasPrefix("#") { string.removeFirst() }
        guard string.count == 6, let value = UInt32(string, radix: 16) else { return nil }
        return (
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }

    /// Formats components 0…1 as "#RRGGBB" (values are clamped).
    static func string(red: Double, green: Double, blue: Double) -> String {
        func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }

    static func color(from hex: String) -> Color {
        let c = components(from: hex) ?? components(from: Self.default)!
        return Color(red: c.red, green: c.green, blue: c.blue)
    }

    static func string(from color: Color) -> String {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return string(red: red, green: green, blue: blue)
    }
}

/// The entry's icon on its colored shape. Used in the list and the editor.
struct EntryBadge: View {
    let iconName: String
    let shape: EntryShape
    let color: Color
    var size: CGFloat = 36
    /// Done: the shape fades to 50 % and a green checkmark sits on its top-right corner.
    var isDone = false
    var iconColor: Color = .white
    /// 1 = default icon size for the shape.
    var iconScale: CGFloat = 1
    /// Width and height for a stretched circle or rectangle; `nil` draws the usual square badge of `size`.
    var stretchedSize: CGSize? = nil

    var body: some View {
        if let stretchedSize, shape.isStretchable {
            badge(shape: shape.stretchedShape, iconSide: min(stretchedSize.width, stretchedSize.height) * 0.75,
                  frame: stretchedSize)
        } else {
            badge(shape: shape.shape, iconSide: size, frame: CGSize(width: size, height: size))
        }
    }

    private func badge(shape drawn: AnyShape, iconSide: CGFloat, frame: CGSize) -> some View {
        ZStack {
            drawn.fill(color)
            Image(systemName: iconName)
                // The triangle's inner circle is centered with a radius of a quarter of the size:
                // a smaller, centered icon stays inside it.
                .font(.system(size: max(iconSide * (shape == .triangle ? 0.26 : 0.42) * iconScale, 1), weight: .semibold))
                .foregroundStyle(iconColor)
        }
        .opacity(isDone ? 0.5 : 1)
        .frame(width: frame.width, height: frame.height)
        .overlay(alignment: .topTrailing) {
            if isDone {
                let check = min(frame.width, frame.height) / 3
                DoneCheckmark(size: check)
                    .offset(x: check * 0.18, y: -check * 0.18)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Small green circle with a white check, shown on done habits.
struct DoneCheckmark: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.55, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color.green, in: .circle)
            .overlay(Circle().stroke(.white, lineWidth: max(1, size * 0.08)))
    }
}

/// Size of the container an entry's icon lives in, in cells of the widget grid
/// (the 8 × 4 grid shown as dashed guides in the widget editor).
struct EntryContainerSize: Equatable {
    static let widthRange = 1...WidgetGuides.columns
    static let heightRange = 1...WidgetGuides.rows
    /// One grid cell of a medium widget's content area (306 × 126 pt) is about 38 × 32 pt.
    static let cellAspectRatio: CGFloat = (306.0 / CGFloat(WidgetGuides.columns)) / (126.0 / CGFloat(WidgetGuides.rows))

    var width: Int
    var height: Int

    init(width: Int, height: Int) {
        self.width = Self.clamp(width, to: Self.widthRange)
        self.height = Self.clamp(height, to: Self.heightRange)
    }

    /// Width ÷ height of the container on screen.
    var aspectRatio: CGFloat {
        CGFloat(width) * Self.cellAspectRatio / CGFloat(height)
    }

    static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}

/// The badge centered in a dashed frame that shows the container's size and shape.
struct EntryContainerPreview: View {
    let iconName: String
    let shape: EntryShape
    let color: Color
    let size: EntryContainerSize
    /// The preview fits inside this box.
    var maxSize = CGSize(width: 240, height: 120)

    var body: some View {
        let frame = Self.fittedSize(aspectRatio: size.aspectRatio, in: maxSize)
        EntryBadge(iconName: iconName, shape: shape, color: color, size: min(frame.width, frame.height) * 0.8)
            .frame(width: frame.width, height: frame.height)
            .overlay {
                Rectangle()
                    .stroke(Color.gray.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .accessibilityHidden(true)
            }
    }

    /// Largest size with the given width ÷ height that fits in `box`.
    static func fittedSize(aspectRatio: CGFloat, in box: CGSize) -> CGSize {
        if box.width / box.height > aspectRatio {
            CGSize(width: box.height * aspectRatio, height: box.height)
        } else {
            CGSize(width: box.width, height: box.width / aspectRatio)
        }
    }
}
