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
    func stretchedShape(cornerRadius: CGFloat) -> AnyShape {
        switch self {
        case .circle: AnyShape(Ellipse())
        case .square: AnyShape(RoundedRectangle(cornerRadius: cornerRadius))
        default: shape(cornerRadius: cornerRadius)
        }
    }

    /// Every shape but the circle can have rounded corners.
    var hasCorners: Bool { self != .circle }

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

    var shape: AnyShape { shape(cornerRadius: 0) }

    /// The shape with rounded corners (ignored for the circle).
    func shape(cornerRadius: CGFloat) -> AnyShape {
        if let sides { AnyShape(RegularPolygon(sides: sides, cornerRadius: cornerRadius)) } else { AnyShape(Circle()) }
    }
}

/// A regular polygon with one corner pointing up (the square sits flat).
struct RegularPolygon: Shape {
    let sides: Int
    /// Radius of the rounded corners; 0 = sharp.
    var cornerRadius: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let points = Self.corners(sides: sides, in: rect)
        var path = Path()
        guard points.count >= 3 else { return path }
        guard cornerRadius > 0 else {
            path.move(to: points[0])
            points.dropFirst().forEach { path.addLine(to: $0) }
            path.closeSubpath()
            return path
        }
        // Start halfway along the last edge, then round each corner with a tangent arc.
        let last = points[points.count - 1]
        path.move(to: CGPoint(x: (last.x + points[0].x) / 2, y: (last.y + points[0].y) / 2))
        for index in points.indices {
            let corner = points[index]
            let next = points[(index + 1) % points.count]
            let edge = hypot(next.x - corner.x, next.y - corner.y)
            // Keep the arc within the corner, however large the radius.
            let radius = min(cornerRadius, edge * 0.5 / tan(.pi / Double(sides)))
            path.addArc(tangent1End: corner, tangent2End: next, radius: radius)
        }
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
    /// 1000 symbols available since iOS 17. The first 30 were the original choice; the last 750
    /// were picked from Apple's SF Symbols catalogue (one variant per glyph, grouped by category).
    static let curated: [String] = [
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
        "location.fill", "map.circle.fill", "globe.americas.fill", "pawprint.circle.fill", "baseball.diamond.bases", "figure.american.football",
        "figure.australian.football", "figure.badminton", "figure.barre", "figure.baseball", "figure.basketball", "figure.bowling",
        "figure.cooldown", "figure.cricket", "figure.curling", "figure.disc.sports", "figure.elliptical", "figure.equestrian.sports",
        "figure.fencing", "figure.fishing", "figure.gymnastics", "figure.hand.cycling", "figure.handball", "figure.hockey",
        "figure.hunting", "figure.indoor.cycle", "figure.kickboxing", "figure.lacrosse", "figure.mixed.cardio", "figure.open.water.swim",
        "figure.pickleball", "figure.play", "figure.racquetball", "figure.rolling", "figure.rugby", "figure.run.square.stack.fill",
        "figure.sailing", "figure.skiing.crosscountry", "figure.socialdance", "figure.softball", "figure.squash", "figure.stair.stepper",
        "figure.strengthtraining.functional", "figure.table.tennis", "figure.taichi", "figure.tennis", "figure.track.and.field", "figure.volleyball",
        "figure.walk.diamond.fill", "figure.water.fitness", "figure.waterpolo", "figure.wrestling", "flag.2.crossed.fill", "flag.and.flag.filled.crossed",
        "flag.filled.and.flag.crossed", "gauge.with.needle.fill", "lane", "oar.2.crossed", "skis.fill", "snowboard.fill",
        "surfboard.fill", "water.waves", "ant.fill", "atom", "bird.fill", "bolt.shield.fill",
        "cat.fill", "cloud.bolt.rain.fill", "cloud.drizzle.fill", "cloud.fog.fill", "drop.degreesign.fill", "drop.triangle.fill",
        "fossil.shell.fill", "globe.asia.australia.fill", "globe.central.south.asia.fill", "humidity.fill", "hurricane", "ladybug.fill",
        "laurel.leading", "laurel.trailing", "lizard.fill", "moon.dust.fill", "moon.haze.fill", "moon.stars.fill",
        "moonphase.first.quarter", "moonphase.full.moon", "moonphase.last.quarter", "moonphase.new.moon", "moonphase.waning.crescent", "moonphase.waning.gibbous",
        "moonphase.waxing.crescent", "moonphase.waxing.gibbous", "smoke.fill", "sun.dust.fill", "sun.horizon.fill", "sun.rain.fill",
        "sun.snow.fill", "sunrise.fill", "thermometer.snowflake", "tropicalstorm", "wind.snow", "aqi.high",
        "aqi.low", "aqi.medium", "thermometer.high", "thermometer.low", "thermometer.medium", "air.conditioner.horizontal.fill",
        "air.conditioner.vertical.fill", "air.purifier.fill", "balloon.2.fill", "balloon.fill", "blinds.horizontal.closed", "blinds.horizontal.open",
        "blinds.vertical.closed", "blinds.vertical.open", "cabinet.fill", "carbon.dioxide.cloud.fill", "carbon.monoxide.cloud.fill", "chair.fill",
        "chair.lounge.fill", "chandelier.fill", "contact.sensor.fill", "cooktop.fill", "curtains.closed", "curtains.open",
        "dehumidifier.fill", "door.french.closed", "door.french.open", "door.garage.closed", "door.garage.double.bay.closed", "door.garage.double.bay.open",
        "door.garage.open", "door.left.hand.closed", "door.left.hand.open", "drop.keypad.rectangle.fill", "dryer.fill", "entry.lever.keypad.fill",
        "fan.and.light.ceiling.fill", "fan.ceiling.fill", "fan.desk.fill", "fan.floor.fill", "fan.oscillation.fill", "figure.walk.arrival",
        "figure.walk.departure", "fireplace.fill", "heater.vertical.fill", "hifireceiver.fill", "humidifier.and.droplets.fill", "humidifier.fill",
        "lamp.ceiling.fill", "lamp.floor.fill", "lamp.table.fill", "light.beacon.max.fill", "light.beacon.min.fill", "light.cylindrical.ceiling.fill",
        "light.panel.fill", "light.recessed.3.fill", "light.recessed.fill", "light.ribbon.fill", "light.strip.2.fill", "lightbulb.2.fill",
        "lightbulb.led.fill", "lightbulb.led.wide.fill", "lightbulb.max.fill", "lightbulb.min.fill", "lightswitch.off.fill", "lightswitch.on.fill",
        "microwave.fill", "party.popper.fill", "pedestrian.gate.closed", "pedestrian.gate.open", "pipe.and.drop.fill", "roller.shade.closed",
        "roller.shade.open", "roman.shade.closed", "roman.shade.open", "sensor.fill", "shower.fill", "shower.handheld.fill",
        "shower.sidejet.fill", "sink.fill", "spigot.fill", "sprinkler.and.droplets.fill", "sprinkler.fill", "stairs",
        "stove.fill", "switch.programmable.fill", "table.furniture.fill", "video.doorbell.fill", "videoprojector.fill", "web.camera.fill",
        "wifi.router.fill", "window.awning", "window.awning.closed", "window.casement", "window.casement.closed", "window.ceiling",
        "window.ceiling.closed", "window.horizontal", "window.horizontal.closed", "alarm.waves.left.and.right.fill", "amplifier", "backpack.fill",
        "barometer", "battery.0percent", "battery.100percent", "battery.25percent", "battery.50percent", "battery.75percent",
        "bell.and.waves.left.and.right.fill", "building.2.crop.circle.fill", "building.2.fill", "building.fill", "case.fill", "chart.xyaxis.line",
        "clipboard.fill", "clock.fill", "comb.fill", "compass.drawing", "cpu.fill", "creditcard.viewfinder",
        "crown.fill", "cube.fill", "dice.fill", "die.face.1.fill", "die.face.2.fill", "die.face.3.fill",
        "die.face.4.fill", "die.face.5.fill", "die.face.6.fill", "esim.fill", "eyeglasses", "fireworks",
        "flashlight.off.fill", "flashlight.on.fill", "flask.fill", "gear", "gearshape.2.fill", "gearshape.fill",
        "globe.desk.fill", "greetingcard.fill", "gyroscope", "handbag.fill", "hanger", "hourglass",
        "hourglass.tophalf.filled", "house.and.flag.fill", "house.lodge.fill", "key.viewfinder", "lanyardcard.fill", "laser.burst",
        "latch.2.case.fill", "level.fill", "lifepreserver.fill", "link", "location.magnifyingglass", "magnifyingglass",
        "megaphone.fill", "memorychip.fill", "metronome.fill", "movieclapper.fill", "opticaldisc.fill", "photo.artframe",
        "pin.fill", "powerplug.fill", "puzzlepiece.extension.fill", "puzzlepiece.fill", "rosette", "ruler.fill",
        "scalemass.fill", "screwdriver.fill", "scroll.fill", "sdcard.fill", "sensor.tag.radiowaves.forward.fill", "shield.fill",
        "shield.lefthalf.filled", "shield.righthalf.filled", "shoe.2.fill", "shoe.fill", "signpost.left.fill", "signpost.right.and.left.fill",
        "signpost.right.fill", "simcard.2.fill", "simcard.fill", "sparkle.magnifyingglass", "speaker.fill", "speaker.minus.fill",
        "speaker.plus.fill", "speaker.wave.1.fill", "speaker.wave.3.fill", "speaker.zzz.fill", "staroflife.shield.fill", "stroller.fill",
        "studentdesk", "airplane.arrival", "airplane.departure", "cablecar.fill", "car.ferry.fill", "lightrail.fill",
        "scooter", "train.side.middle.car", "train.side.rear.car", "tram.fill.tunnel", "truck.box.fill", "australiandollarsign",
        "australsign", "bahtsign", "bitcoinsign", "brazilianrealsign", "cedisign", "centsign",
        "chineseyuanrenminbisign", "coloncurrencysign", "cruzeirosign", "danishkronesign", "dongsign", "eurozonesign",
        "florinsign", "francsign", "giftcard.fill", "guaranisign", "hryvniasign", "indianrupeesign",
        "kipsign", "larisign", "lirasign", "manatsign", "millsign", "nairasign",
        "norwegiankronesign", "pesetasign", "pesosign", "polishzlotysign", "rublesign", "rupeesign",
        "shekelsign", "signature", "sterlingsign", "swedishkronasign", "tengesign", "tugriksign",
        "turkishlirasign", "wonsign", "yensign", "allergens.fill", "brain.filled.head.profile", "bubbles.and.sparkles.fill",
        "cross.vial.fill", "facemask.fill", "ivfluid.bag.fill", "medical.thermometer.fill", "microbe.fill", "staroflife.fill",
        "thermometer.variable.and.figure", "vial.viewfinder", "bubble.fill", "bubble.left.and.bubble.right.fill", "bubble.left.and.text.bubble.right.fill", "bubble.middle.bottom.fill",
        "bubble.middle.top.fill", "bubble.right.fill", "field.of.view.ultrawide.fill", "field.of.view.wide.fill", "info.bubble.fill", "person.bubble.fill",
        "phone.bubble.fill", "phone.connection.fill", "phone.down.fill", "phone.down.waves.left.and.right", "quote.closing", "quote.opening",
        "recordingtape", "speaker.wave.2.bubble.fill", "star.bubble.fill", "waveform", "backward.end.alt.fill", "backward.end.fill",
        "backward.fill", "backward.frame.fill", "forward.end.alt.fill", "forward.end.fill", "forward.fill", "forward.frame.fill",
        "infinity", "music.note.house.fill", "pause.fill", "play.house.fill", "play.square.stack.fill", "playpause.fill",
        "record.circle.fill", "repeat", "repeat.1", "shuffle", "stop.fill", "eyebrow",
        "eyes", "face.dashed.fill", "figure.2.and.child.holdinghands", "figure.2.arms.open", "figure.arms.open", "figure.fall",
        "hand.draw.fill", "hand.raised.app.fill", "hand.raised.fingers.spread.fill", "hand.thumbsdown.fill", "hands.and.sparkles.fill", "mustache.fill",
        "person.2.crop.square.stack.fill", "person.2.wave.2.fill", "person.3.sequence.fill", "person.and.background.dotted", "shoeprints.fill", "binoculars.fill",
        "bus.doubledecker.fill", "bus.fill", "location.north.fill", "location.north.line.fill", "mappin", "mappin.and.ellipse",
        "camera.filters", "camera.macro", "camera.metering.center.weighted", "camera.metering.center.weighted.average", "camera.metering.matrix", "camera.metering.multispot",
        "drop.halffull", "lightspectrum.horizontal", "perspective", "photo.fill", "photo.fill.on.rectangle.fill", "photo.on.rectangle",
        "photo.stack.fill", "swirl.circle.righthalf.filled", "trapezoid.and.line.horizontal.fill", "trapezoid.and.line.vertical.fill", "arcade.stick", "dpad.down.filled",
        "dpad.fill", "dpad.left.filled", "dpad.right.filled", "dpad.up.filled", "gearshift.layout.sixspeed", "l1.button.roundedbottom.horizontal.fill",
        "l1.circle.fill", "l2.button.angledtop.vertical.left.fill", "l2.button.roundedtop.horizontal.fill", "l2.circle.fill", "l3.button.angledbottom.horizontal.left.fill", "l4.button.horizontal.fill",
        "lb.button.roundedbottom.horizontal.fill", "lb.circle.fill", "lm.button.horizontal.fill", "lsb.button.angledbottom.horizontal.left.fill", "lt.button.roundedtop.horizontal.fill", "lt.circle.fill",
        "m1.button.horizontal.fill", "m2.button.horizontal.fill", "m3.button.horizontal.fill", "m4.button.horizontal.fill", "p1.button.horizontal.fill", "p2.button.horizontal.fill",
        "p3.button.horizontal.fill", "p4.button.horizontal.fill", "paddleshifter.left.fill", "paddleshifter.right.fill", "pedal.accelerator.fill", "pedal.brake.fill",
        "pedal.clutch.fill", "r1.button.roundedbottom.horizontal.fill", "r1.circle.fill", "r2.button.angledtop.vertical.right.fill", "r2.button.roundedtop.horizontal.fill", "r2.circle.fill",
        "r3.button.angledbottom.horizontal.right.fill", "r4.button.horizontal.fill", "rb.button.roundedbottom.horizontal.fill", "rb.circle.fill", "rm.button.horizontal.fill", "rsb.button.angledbottom.horizontal.right.fill",
        "rt.button.roundedtop.horizontal.fill", "rt.circle.fill", "zl.button.roundedtop.horizontal.fill", "zr.button.roundedtop.horizontal.fill", "captions.bubble.fill", "figure",
        "figure.2", "figure.roll", "figure.roll.runningpace", "figure.stand.line.dotted.figure.stand", "hand.tap.fill", "hare.fill",
        "hearingdevice.and.signal.meter.fill", "hearingdevice.ear.fill", "tortoise.fill", "firewall.fill", "hand.raised.square.on.square.fill", "nosign",
        "nosign.app.fill", "aspectratio.fill", "crop", "crop.rotate", "dial.high.fill", "dial.low.fill",
        "dial.medium.fill", "distribute.horizontal.center.fill", "distribute.horizontal.left.fill", "distribute.horizontal.right.fill", "distribute.vertical.bottom.fill", "distribute.vertical.center.fill",
        "distribute.vertical.top.fill", "eraser.fill", "eraser.line.dashed.fill", "eyedropper", "eyedropper.full", "eyedropper.halffull",
        "lasso", "loupe", "move.3d", "pencil.line", "rotate.3d.fill", "rotate.left.fill",
        "rotate.right.fill", "scale.3d", "scribble", "slider.horizontal.2.square", "slider.horizontal.2.square.on.square", "slider.horizontal.3",
        "slider.horizontal.below.rectangle", "slider.horizontal.below.square.and.square.filled", "slider.horizontal.below.square.filled.and.square", "slider.horizontal.below.sun.max", "slider.vertical.3", "timeline.selection",
        "wand.and.rays", "bolt.horizontal.fill", "network", "personalhotspot", "sos", "wave.3.backward",
        "wave.3.forward", "wave.3.left", "wave.3.right", "arcade.stick.console.fill", "cable.coaxial", "cable.connector",
        "cable.connector.horizontal", "candybarphone", "computermouse.fill", "display.2", "earbuds", "earbuds.case.fill",
        "faxmachine.fill", "flipphone", "hifispeaker.2.fill", "hifispeaker.fill", "lock.desktopcomputer", "lock.display",
        "lock.ipad", "lock.iphone", "lock.laptopcomputer", "lock.open.desktopcomputer", "lock.open.display", "lock.open.ipad",
        "mediastick", "music.note.tv.fill", "pc", "photo.tv", "play.desktopcomputer", "play.display",
        "play.laptopcomputer", "play.tv.fill", "printer.dotmatrix.fill", "printer.dotmatrix.filled.and.paper", "printer.filled.and.paper", "scanner.fill",
        "server.rack", "smartphone", "sparkles.tv.fill", "tv.and.hifispeaker.fill", "tv.and.mediabox.fill", "autostartstop",
        "axle.2", "axle.2.driveshaft.disengaged", "axle.2.front.and.rear.engaged", "axle.2.front.disengaged", "axle.2.front.engaged", "axle.2.rear.disengaged",
        "axle.2.rear.engaged", "axle.2.rear.lock", "batteryblock.fill", "bolt.batteryblock.fill", "bolt.car.fill", "book.and.wrench.fill",
        "car.2.fill", "car.front.waves.down.fill", "car.front.waves.up.fill", "car.rear.and.collision.road.lane", "car.rear.and.tire.marks", "carseat.left.1.fill",
        "carseat.left.2.fill", "carseat.left.3.fill", "carseat.left.and.heat.waves.fill", "carseat.left.backrest.up.and.down.fill", "carseat.left.fan.fill", "carseat.left.fill",
        "carseat.left.forward.and.backward.fill", "drop.transmission", "engine.combustion.fill", "ev.charger.fill", "ev.plug.ac.gb.t.fill", "ev.plug.ac.type.1.fill",
        "ev.plug.ac.type.2.fill", "ev.plug.dc.ccs1.fill", "ev.plug.dc.ccs2.fill", "ev.plug.dc.chademo.fill", "ev.plug.dc.gb.t.fill", "fan.fill",
        "figure.child", "figure.child.and.lock.fill", "figure.child.and.lock.open.fill", "figure.seated.seatbelt", "figure.seated.seatbelt.and.airbag.off", "figure.seated.seatbelt.and.airbag.on",
        "fluid.transmission", "gauge.open.with.lines.needle.33percent", "gauge.open.with.lines.needle.84percent.exclamation", "gauge.with.dots.needle.0percent", "gauge.with.dots.needle.100percent", "gauge.with.dots.needle.33percent",
        "gauge.with.dots.needle.50percent", "gauge.with.dots.needle.67percent", "glowplug", "hazardsign.fill", "headlight.daytime.fill", "headlight.fog.fill",
        "headlight.high.beam.fill", "headlight.low.beam.fill", "heat.element.windshield", "heat.waves", "horn.blast.fill", "horn.fill",
        "info.windshield", "key.fill", "key.horizontal.fill", "key.radiowaves.forward.fill", "kph", "licenseplate.fill",
        "mirror.side.left", "mirror.side.left.and.heat.waves", "mirror.side.right", "mirror.side.right.and.heat.waves", "mph", "oilcan.fill",
        "parkinglight.fill", "parkingsign", "parkingsign.radiowaves.left.and.right", "parkingsign.radiowaves.right.and.safetycone", "parkingsign.steeringwheel", "powercord.fill",
        "road.lanes", "road.lanes.curved.left", "road.lanes.curved.right", "snowflake.road.lane", "steeringwheel", "steeringwheel.and.heat.waves",
        "steeringwheel.and.key", "steeringwheel.and.liquid.wave", "steeringwheel.road.lane", "suv.side.air.circulate.fill", "suv.side.air.fresh.fill", "suv.side.fill",
        "suv.side.front.open.fill", "suv.side.hill.down.fill", "suv.side.hill.up.fill", "alternatingcurrent", "appwindow.swipe.rectangle", "asterisk",
        "at", "badge.plus.radiowaves.forward", "badge.plus.radiowaves.right", "barcode", "barcode.viewfinder", "bolt.ring.closed",
        "book.pages.fill", "building.columns.circle.fill", "burn", "burst.fill", "calendar.day.timeline.leading", "calendar.day.timeline.left",
        "calendar.day.timeline.right", "calendar.day.timeline.trailing", "chart.bar.xaxis", "chart.bar.xaxis.ascending", "chart.dots.scatter", "cone.fill",
        "cube.transparent.fill", "cylinder.fill", "cylinder.split.1x2.fill", "directcurrent", "fibrechannel", "flowchart.fill",
        "fx", "helm", "info", "left", "location.fill.viewfinder", "location.viewfinder",
        "mail.and.text.magnifyingglass", "mail.fill", "mail.stack.fill", "moon.zzz.fill", "moonrise.fill", "moonset.fill",
        "mosaic.fill", "music.quarternote.3", "pano.fill", "peacesign", "pip.enter", "pip.exit",
        "pip.fill", "pip.remove", "pip.swap", "placeholdertext.fill", "play.rectangle.on.rectangle.fill", "purchased",
        "pyramid.fill", "qrcode", "qrcode.viewfinder", "rays", "right", "sleep",
        "slowmo", "sparkle", "sparkles.rectangle.stack.fill", "sparkles.square.filled.on.square", "star.leadinghalf.filled", "star.square.on.square.fill",
        "storefront.fill", "suit.club.fill", "suit.diamond.fill", "suit.heart.fill", "suit.spade.fill", "switch.2",
        "tablecells.fill", "timelapse", "togglepower", "torus", "view.2d", "view.3d",
        "viewfinder.rectangular", "wake", "waveform.path", "zzz",
    ]
    static let `default` = "star.fill"

    /// Everything the icon picker offers: the curated icons first, then every other SF Symbol
    /// available on iOS 17, from `SymbolCatalog.json` in the app bundle (generated from Apple's
    /// SF Symbols catalogue). Without that file (e.g. in the widget extension) the curated list.
    static var all: [String] { catalog.names }

    /// Search keywords per symbol name, from Apple's catalogue (English).
    static var keywords: [String: [String]] { catalog.keywords }

    struct Catalog: Decodable {
        var names: [String]
        var keywords: [String: [String]]

        init(names: [String], keywords: [String: [String]]) {
            self.names = names
            self.keywords = keywords
        }

        private enum CodingKeys: String, CodingKey { case names = "icons", keywords }
    }

    static let catalog: Catalog = {
        guard let url = Bundle.main.url(forResource: "SymbolCatalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              var loaded = try? JSONDecoder().decode(Catalog.self, from: data)
        else { return Catalog(names: curated, keywords: [:]) }
        // Curated icons first, in their order; then the rest without duplicates.
        let curatedSet = Set(curated)
        loaded.names = curated + loaded.names.filter { !curatedSet.contains($0) }
        return loaded
    }()

    /// Icons whose name or keywords contain every word of `query` (e.g. "heart", "figure run",
    /// "bike"). Dots in names count as spaces, so "arrow up" finds "arrow.up.circle.fill".
    static func matching(_ query: String, in icons: [String] = all, keywords: [String: [String]] = keywords) -> [String] {
        let words = query.lowercased().split(whereSeparator: { $0 == " " || $0 == "." }).map(String.init)
        guard !words.isEmpty else { return icons }
        return icons.filter { name in
            let searchable = ([name.replacingOccurrences(of: ".", with: " ")] + (keywords[name] ?? []))
                .joined(separator: " ")
                .lowercased()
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
    /// Rounded corners in points (not for circles).
    var cornerRadius: CGFloat = 0
    /// Off when the caller draws the checkmark itself (widget tiles keep it inside the cell).
    var showsCheckmark = true

    var body: some View {
        if let stretchedSize, shape.isStretchable {
            badge(shape: shape.stretchedShape(cornerRadius: cornerRadius), iconSide: min(stretchedSize.width, stretchedSize.height) * 0.75,
                  frame: stretchedSize)
        } else {
            badge(shape: shape.shape(cornerRadius: cornerRadius), iconSide: size, frame: CGSize(width: size, height: size))
        }
    }

    private func badge(shape drawn: AnyShape, iconSide: CGFloat, frame: CGSize) -> some View {
        ZStack {
            drawn.fill(color)
            // The triangle's inner circle is centered with a radius of a quarter of the size:
            // a smaller, centered icon stays inside it.
            EntryIconImage(
                name: iconName,
                // Own pictures fill most of the shape; symbols keep a margin.
                size: max(iconSide * (shape == .triangle ? 0.26 : 0.42) * iconScale
                          * (CustomIcons.isCustom(iconName) ? CustomIcons.pictureBoost : 1), 1),
                color: iconColor
            )
        }
        .opacity(isDone ? 0.5 : 1)
        .frame(width: frame.width, height: frame.height)
        .overlay(alignment: .topTrailing) {
            if isDone && showsCheckmark {
                let check = min(frame.width, frame.height) / 3
                DoneCheckmark(size: check)
                    .offset(x: check * 0.18, y: -check * 0.18)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Small circle with a white check, shown on done habits: green, or the widget's
/// checkmark color (Widget settings).
struct DoneCheckmark: View {
    let size: CGFloat
    @Environment(\.checkmarkColor) private var color

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.55, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: .circle)
            .overlay(Circle().stroke(.white, lineWidth: max(1, size * 0.08)))
    }
}

private struct CheckmarkColorKey: EnvironmentKey {
    static let defaultValue = Color.green
}

extension EnvironmentValues {
    /// The color of the done checkmark on a widget (green by default).
    var checkmarkColor: Color {
        get { self[CheckmarkColorKey.self] }
        set { self[CheckmarkColorKey.self] = newValue }
    }
}

/// Size of the container an entry's icon lives in, in cells of the widget grid
/// (the 8 × 4 grid shown as dashed guides in the widget editor).
struct EntryContainerSize: Equatable {
    static let widthRange = 1...WidgetGuides.maxColumns
    /// Up to 20 rows, so a component can fill a large widget.
    static let heightRange = 1...WidgetGuides.maxRows
    /// One grid cell of a medium widget's content area (306 × 126 pt) is about 19 × 16 pt.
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
