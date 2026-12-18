import SwiftUI

enum JuniorPalette {
    static let navy = Color(red: 0.035, green: 0.065, blue: 0.14)
    static let card = Color(red: 0.075, green: 0.12, blue: 0.23)
    static let mint = Color(red: 0.38, green: 0.94, blue: 0.76)
    static let cream = Color(red: 1, green: 0.87, blue: 0.57)
    static let muted = Color(red: 0.71, green: 0.77, blue: 0.88)
    static let colors: [Color] = [.cyan, .orange, .mint, .pink, .purple, .yellow]
}

private extension JuniorTheme {
    var spriteName: String {
        switch self {
        case .solar: return "SolarPod"
        case .paper: return "PaperGlider"
        case .lights: return "LightBuddy"
        }
    }

    var arenaColor: Color {
        switch self {
        case .solar: return Color(red: 0.11, green: 0.17, blue: 0.39)
        case .paper: return Color(red: 0.29, green: 0.13, blue: 0.42)
        case .lights: return Color(red: 0.27, green: 0.13, blue: 0.27)
        }
    }
}

/// Lightweight native artwork adapts to iPad windows without image downloads.
struct JuniorScene: View {
    let theme: JuniorTheme
    let completed: Int
    var paint: Color? = nil
    var showMascot = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                let width = size.width
                let height = size.height
                switch theme {
                case .solar:
                    for star in 0..<26 {
                        let x = Double((star * 79 + 19) % 100) / 100 * width
                        let y = Double((star * 43 + 7) % 100) / 100 * height
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(.white.opacity(0.35)))
                    }
                    let sun = CGRect(x: width * 0.5 - 22, y: height * 0.5 - 22, width: 44, height: 44)
                    context.fill(Path(ellipseIn: sun.insetBy(dx: -9, dy: -9)), with: .color(.orange.opacity(0.13)))
                    context.fill(Path(ellipseIn: sun), with: .color(JuniorPalette.cream))
                    for index in 0..<6 {
                        let angle = Double(index) / 6 * .pi * 2 - .pi / 2 + sin(time * 0.25) * 0.025
                        let x = width / 2 + cos(angle) * width * 0.34
                        let y = height / 2 + sin(angle) * height * 0.34
                        var link = Path(); link.move(to: CGPoint(x: width / 2, y: height / 2)); link.addLine(to: CGPoint(x: x, y: y))
                        context.stroke(link, with: .color(.white.opacity(0.1)), style: StrokeStyle(lineWidth: 1, dash: [3, 6]))
                        let planet = CGRect(x: x - 19, y: y - 19, width: 38, height: 38)
                        context.fill(Path(ellipseIn: planet), with: .color(index < completed ? (paint ?? JuniorPalette.colors[index]) : .white.opacity(0.13)))
                        if index == 3 {
                            context.stroke(Path(ellipseIn: planet.insetBy(dx: -10, dy: 11)), with: .color(JuniorPalette.colors[index].opacity(0.7)), lineWidth: 2)
                        }
                    }
                case .paper:
                    for index in 0..<6 {
                        let x = width * (0.18 + Double(index % 3) * 0.32)
                        let y = height * (0.3 + Double(index / 3) * 0.4) + (reduceMotion ? 0 : sin(time + Double(index)) * 4)
                        var trail = Path(); trail.move(to: CGPoint(x: x - 40, y: y + 35)); trail.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - 50, y: y - 5))
                        context.stroke(trail, with: .color(.white.opacity(0.15)), style: StrokeStyle(lineWidth: 2, dash: [4, 5]))
                        var plane = Path(); plane.move(to: CGPoint(x: x - 26, y: y - 13)); plane.addLine(to: CGPoint(x: x + 29, y: y - 20)); plane.addLine(to: CGPoint(x: x + 2, y: y + 25)); plane.addLine(to: CGPoint(x: x - 5, y: y + 3)); plane.closeSubpath()
                        context.fill(plane, with: .color(index < completed ? (paint ?? JuniorPalette.colors[index]) : .white.opacity(0.15)))
                        var fold = Path(); fold.move(to: CGPoint(x: x - 5, y: y + 3)); fold.addLine(to: CGPoint(x: x + 29, y: y - 20))
                        context.stroke(fold, with: .color(JuniorPalette.navy.opacity(0.6)), lineWidth: 2)
                    }
                case .lights:
                    for index in 0..<6 {
                        let x = width * (0.18 + Double(index % 3) * 0.32)
                        let y = height * (0.3 + Double(index / 3) * 0.43)
                        let color = paint ?? JuniorPalette.colors[index]
                        var wire = Path(); wire.move(to: CGPoint(x: x, y: index < 3 ? 0 : height * 0.48)); wire.addLine(to: CGPoint(x: x, y: y - 20))
                        context.stroke(wire, with: .color(.white.opacity(0.25)), lineWidth: 2)
                        if index < completed {
                            context.fill(Path(ellipseIn: CGRect(x: x - 30, y: y - 24, width: 60, height: 60)), with: .color(color.opacity(0.13)))
                        }
                        context.fill(Path(roundedRect: CGRect(x: x - 8, y: y - 21, width: 16, height: 13), cornerRadius: 3), with: .color(.gray))
                        context.fill(Path(ellipseIn: CGRect(x: x - 19, y: y - 12, width: 38, height: 40)), with: .color(index < completed ? color : .white.opacity(0.13)))
                        context.draw(Text("∿").font(.system(size: 25, weight: .bold)).foregroundColor(index < completed ? .white : .gray), at: CGPoint(x: x, y: y + 7))
                    }
                }
            }
        }
        .overlay(alignment: .center) {
            if showMascot {
                Image(theme.spriteName).resizable().scaledToFit()
                    .frame(width: 136, height: 136)
                    .shadow(color: theme.arenaColor, radius: 15)
                    .accessibilityHidden(true)
            }
        }
        .background(LinearGradient(colors: [theme.arenaColor, JuniorPalette.navy], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(theme.title). \(completed) of 6 powered up.")
    }
}

/// An arcade target stays in play until answered. It loops without taking a life.
struct JuniorCombatField: View {
    let theme: JuniorTheme
    let task: JuniorTask
    let cleared: Int
    let solved: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = Date.now
    @State private var hitAt: Date?

    private var taskCaption: String { task.subject == .spelling ? "♪  LISTEN & SPELL" : task.title }
    private var accent: Color {
        switch theme { case .solar: return Palette.cyan; case .paper: return Palette.pink; case .lights: return Palette.amber }
    }
    private var targetSymbol: String {
        switch theme { case .solar: return "sparkles"; case .paper: return "paperplane.fill"; case .lights: return "lightbulb.fill" }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let elapsed = max(0, (hitAt ?? timeline.date).timeIntervalSince(appeared))
                let target = location(in: size, elapsed: elapsed)
                let hitAge = hitAt.map { max(0, timeline.date.timeIntervalSince($0)) }
                let origin = CGPoint(x: size.width / 2, y: size.height - 34)
                drawBackdrop(context, size: size, time: reduceMotion ? 0 : elapsed)
                drawRewards(context, size)
                context.draw(Text(Image(systemName: "scope")).font(.system(size: 21, weight: .bold)).foregroundColor(accent), at: origin)

                if !solved {
                    if !reduceMotion { drawTrail(context, size: size, time: elapsed) }
                    drawCharacter(context, at: CGPoint(x: target.x, y: target.y - 47), time: elapsed, size: size)
                    drawCaption(context, at: target, size: size, title: taskCaption, color: accent)
                } else {
                    if !reduceMotion, let hitAge, hitAge < 0.7 {
                        drawClearEffect(context, from: origin, to: target, age: hitAge)
                        let lift = hitAge * (theme == .paper ? 85 : 58)
                        let glide = theme == .paper ? hitAge * 100 : 0
                        var flying = context
                        flying.opacity = max(0, 1 - hitAge / 0.7)
                        drawCharacter(flying, at: CGPoint(x: target.x + glide, y: target.y - 47 - lift), time: elapsed + hitAge, size: size)
                    }
                    let title = theme == .solar ? "BEACON ONLINE!" : theme == .paper ? "PLANE AWAY!" : "BULB LIT!"
                    drawCaption(context, at: CGPoint(x: size.width / 2, y: size.height * 0.5), size: size, title: title, color: Palette.green)
                }
            }
        }
        .background(LinearGradient(colors: [theme.arenaColor, Palette.background], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(accent.opacity(0.48)))
        .onChange(of: solved) { _, value in if value { hitAt = .now } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(solved ? "Target cleared. \(cleared) of 6." : task.title)
        .accessibilityIdentifier("juniorTarget")
    }

    private func drawCaption(_ context: GraphicsContext, at point: CGPoint, size: CGSize, title: String, color: Color) {
        let width = max(0, min(size.width - 20, task.subject == .spelling ? 208 : 178))
        let rect = CGRect(x: point.x - width / 2, y: point.y - 19, width: width, height: 38)
        let capsule = Path(roundedRect: rect, cornerRadius: 11)
        context.fill(capsule, with: .color(Palette.panel))
        context.stroke(capsule, with: .color(color), lineWidth: 1.5)
        let fontSize: CGFloat = solved || task.subject == .spelling ? 15 : 24
        context.draw(Text(title).font(.system(size: fontSize, weight: .heavy, design: .monospaced)).foregroundColor(.white), at: point)
    }

    private func drawCharacter(_ context: GraphicsContext, at point: CGPoint, time: TimeInterval, size: CGSize) {
        let side = min(106, max(68, size.height * 0.30))
        let motion = reduceMotion ? 0 : time
        let tilt = reduceMotion ? 0 : sin(motion * 2.3) * (theme == .paper ? 14.0 : 8.0)
        let scale = 1 + (reduceMotion ? 0 : sin(motion * 3) * 0.035)
        var sprite = context
        sprite.translateBy(x: point.x, y: point.y)
        let heading = theme == .paper && !reduceMotion && sin(time * .pi / 5.5) < 0 ? -1.0 : 1.0
        sprite.scaleBy(x: heading * scale, y: scale)
        sprite.rotate(by: .degrees(tilt))
        sprite.addFilter(.shadow(color: accent.opacity(theme == .lights ? 0.65 : 0.25), radius: theme == .lights ? 15 : 6))
        sprite.draw(Image(theme.spriteName), in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
    }

    private func location(in size: CGSize, elapsed: TimeInterval) -> CGPoint {
        if reduceMotion { return CGPoint(x: size.width / 2, y: max(110, size.height * 0.57)) }
        let reach = max(0, size.width / 2 - 110)
        let vertical = max(8, size.height - 171)
        switch theme {
        case .solar:
            let drop = (1 - cos(elapsed * .pi / 5)) / 2
            return CGPoint(x: size.width / 2 + sin(elapsed * 0.8) * reach * 0.50, y: 104 + drop * vertical)
        case .paper:
            let sweep = -cos(elapsed * .pi / 5.5)
            return CGPoint(x: size.width / 2 + sweep * reach, y: 108 + (1 + sin(elapsed * .pi / 2.75)) * vertical * 0.32)
        case .lights:
            let bob = (1 - cos(elapsed * .pi / 4.5)) / 2
            return CGPoint(x: size.width / 2 + sin(elapsed * 1.15) * reach * 0.79, y: 104 + bob * vertical)
        }
    }

    private func drawTrail(_ context: GraphicsContext, size: CGSize, time: TimeInterval) {
        for index in 1...8 {
            let delay = Double(index) * 0.095
            guard time > delay else { break }
            let position = location(in: size, elapsed: time - delay)
            let length = 8 - Double(index) * 0.62
            let y = position.y - 47 + (theme == .paper ? 12 : 34 + Double(index) * 3)
            let opacity = Double(9 - index) * 0.075
            let color = theme == .solar ? Palette.amber : accent
            let dot = CGRect(x: position.x - length / 2, y: y, width: length, height: length)
            context.fill(Path(ellipseIn: dot), with: .color(color.opacity(opacity)))
        }
    }

    private func drawClearEffect(_ context: GraphicsContext, from origin: CGPoint, to target: CGPoint, age: TimeInterval) {
        let fade = max(0, 1 - age / 0.7)
        var beam = Path()
        beam.move(to: origin)
        beam.addLine(to: target)
        var glow = context
        glow.addFilter(.shadow(color: accent.opacity(fade), radius: 11))
        glow.stroke(beam, with: .color(accent.opacity(fade)), style: StrokeStyle(lineWidth: 5 * fade, lineCap: .round))
        glow.stroke(beam, with: .color(.white.opacity(fade)), lineWidth: 1.4)
        for index in 0..<14 {
            let angle = Double(index) / 14 * .pi * 2
            let distance = 15 + age * Double(45 + index % 4 * 50)
            let position = CGPoint(x: target.x + cos(angle) * distance, y: target.y - 18 + sin(angle) * distance + age * age * 40)
            let size = Double(8 + index % 3 * 4) * max(0.4, fade)
            let color = JuniorPalette.colors[index % JuniorPalette.colors.count]
            glow.draw(Text(Image(systemName: index % 3 == 0 ? "sparkle" : "circle.fill"))
                .font(.system(size: size)).foregroundColor(color.opacity(fade)), at: position)
        }
    }

    private func drawBackdrop(_ context: GraphicsContext, size: CGSize, time: TimeInterval) {
        for index in 0..<30 {
            let x = Double((index * 79 + 19) % 101) / 101 * size.width
            let y = Double((index * 43 + 7) % 97) / 97 * size.height
            let shine = 0.18 + (1 + sin(time * 1.4 + Double(index))) * 0.09
            let point = CGPoint(x: x, y: y)
            if index % 6 == 0 {
                context.draw(Text(Image(systemName: "sparkle")).font(.system(size: 9)).foregroundColor(accent.opacity(shine)), at: point)
            } else {
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(accent.opacity(shine)))
            }
        }
        switch theme {
        case .solar:
            let planet = CGRect(x: size.width * 0.74, y: size.height * 0.12, width: 92, height: 92)
            context.fill(Path(ellipseIn: planet), with: .color(Palette.pink.opacity(0.12)))
            context.stroke(Path(ellipseIn: planet.insetBy(dx: -28, dy: 35)), with: .color(Palette.pink.opacity(0.23)), lineWidth: 4)
        case .paper:
            for index in 0..<4 {
                let x = size.width * (0.07 + Double(index) * 0.27)
                let y = size.height * (index.isMultiple(of: 2) ? 0.21 : 0.54)
                context.draw(Text(Image(systemName: "cloud.fill")).font(.system(size: 52)).foregroundColor(.white.opacity(0.09)), at: CGPoint(x: x, y: y))
            }
        case .lights:
            var circuit = Path()
            for index in 1...5 {
                let x = size.width * Double(index) / 6
                circuit.move(to: CGPoint(x: x, y: 0))
                circuit.addLine(to: CGPoint(x: x, y: size.height * 0.14))
                circuit.addLine(to: CGPoint(x: x - 20, y: size.height * 0.25))
            }
            context.stroke(circuit, with: .color(accent.opacity(0.16)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
    }

    private func drawRewards(_ context: GraphicsContext, _ size: CGSize) {
        for index in 0..<6 {
            let color = index < cleared ? JuniorPalette.colors[index] : Palette.muted.opacity(0.25)
            let point = CGPoint(x: size.width * (Double(index) + 0.5) / 6, y: size.height - 16)
            var glow = context
            if index < cleared { glow.addFilter(.shadow(color: color.opacity(0.6), radius: 6)) }
            glow.draw(Text(Image(systemName: theme == .solar ? "globe.americas.fill" : targetSymbol))
                .font(.system(size: 19)).foregroundColor(color), at: point)
        }
    }
}
