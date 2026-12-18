import SwiftUI

enum JuniorPalette {
    static let navy = Color(red: 0.035, green: 0.065, blue: 0.14)
    static let card = Color(red: 0.075, green: 0.12, blue: 0.23)
    static let mint = Color(red: 0.38, green: 0.94, blue: 0.76)
    static let cream = Color(red: 1, green: 0.87, blue: 0.57)
    static let muted = Color(red: 0.71, green: 0.77, blue: 0.88)
    static let colors: [Color] = [.cyan, .orange, .mint, .pink, .purple, .yellow]
}

/// Lightweight native artwork adapts to iPad windows without image downloads.
struct JuniorScene: View {
    let theme: JuniorTheme
    let completed: Int
    var paint: Color? = nil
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
        .background(LinearGradient(colors: [JuniorPalette.card, JuniorPalette.navy], startPoint: .topLeading, endPoint: .bottomTrailing))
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
                let travelTime = (hitAt ?? timeline.date).timeIntervalSince(appeared)
                let target = location(in: size, elapsed: travelTime)
                let hitAge = hitAt.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0
                drawSky(context, size)
                drawRewards(context, size)
                let origin = CGPoint(x: size.width / 2, y: size.height - 39)
                context.draw(Text(Image(systemName: "scope")).font(.system(size: 25, weight: .bold)).foregroundColor(accent), at: origin)
                if !solved || hitAge < 0.65 {
                    let targetColor = solved ? Palette.green : accent
                    let labelWidth = min(size.width - 25, task.subject == .spelling ? 205 : 177)
                    let frame = CGRect(x: target.x - labelWidth / 2, y: target.y - 19, width: labelWidth, height: 38)
                    var glow = context
                    glow.addFilter(.shadow(color: targetColor.opacity(0.65), radius: 9))
                    if solved && !reduceMotion {
                        var beam = Path(); beam.move(to: origin); beam.addLine(to: target)
                        glow.stroke(beam, with: .color(targetColor.opacity(max(0, 1 - hitAge / 0.65))), lineWidth: 3)
                        let ring = 13 + hitAge * 65
                        glow.stroke(Path(ellipseIn: CGRect(x: target.x - ring, y: target.y - ring, width: ring * 2, height: ring * 2)),
                                    with: .color(targetColor.opacity(max(0, 1 - hitAge / 0.65))), lineWidth: 2)
                    }
                    let capsule = Path(roundedRect: frame, cornerRadius: 9)
                    context.fill(capsule, with: .color(Palette.panel))
                    glow.stroke(capsule, with: .color(targetColor), lineWidth: 1.3)
                    context.draw(Text(solved ? "TARGET CLEARED" : taskCaption)
                        .font(.system(size: task.subject == .spelling || solved ? 15 : 24, weight: .bold, design: .monospaced))
                        .foregroundColor(.white), at: target)
                    context.draw(Text(Image(systemName: targetSymbol)).font(.system(size: 21)).foregroundColor(targetColor),
                                 at: CGPoint(x: target.x, y: target.y - 35))
                } else {
                    context.draw(Text("TARGET CLEARED").font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundColor(Palette.green), at: CGPoint(x: size.width / 2, y: size.height * 0.36))
                }
            }
        }
        .background(Palette.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(accent.opacity(0.4)))
        .onChange(of: solved) { _, value in if value { hitAt = .now } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(solved ? "Target cleared. \(cleared) of 6." : task.title)
        .accessibilityIdentifier("juniorTarget")
    }

    private func location(in size: CGSize, elapsed: TimeInterval) -> CGPoint {
        if reduceMotion { return CGPoint(x: size.width / 2, y: size.height * 0.38) }
        let period: Double = theme == .paper ? 12 : 14
        let phase = max(0, elapsed).truncatingRemainder(dividingBy: period) / period
        let leg = 1 - abs(2 * phase - 1)
        let reach = max(0, size.width / 2 - 114)
        let vertical = max(30, size.height - 132)
        switch theme {
        case .solar: return CGPoint(x: size.width / 2 + sin(phase * .pi * 2) * reach * 0.3, y: 56 + leg * vertical)
        case .paper: return CGPoint(x: size.width / 2 + (2 * leg - 1) * reach, y: 63 + sin(phase * .pi * 2) * min(22, vertical / 4))
        case .lights: return CGPoint(x: size.width / 2 + sin(phase * .pi * 4) * reach * 0.8, y: 56 + leg * vertical)
        }
    }

    private func drawSky(_ context: GraphicsContext, _ size: CGSize) {
        for index in 0..<42 {
            let x = Double((index * 79 + 19) % 101) / 101 * size.width
            let y = Double((index * 43 + 7) % 97) / 97 * size.height
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.6, height: 1.6)), with: .color(accent.opacity(0.22)))
        }
        var grid = Path()
        for index in 1...12 {
            let x = size.width * Double(index) / 13
            grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height))
        }
        for index in 1...6 {
            let y = size.height * Double(index) / 7
            grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(grid, with: .color(accent.opacity(0.11)), lineWidth: 0.6)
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
