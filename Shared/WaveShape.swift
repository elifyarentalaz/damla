import SwiftUI

struct WaveShape: Shape {
    var level: Double
    var phase: Double
    var amplitude: Double = 10

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let top = rect.maxY - rect.height * level
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        for x in stride(from: rect.minX, through: rect.maxX + 4, by: 4) {
            let angle = (x - rect.minX) / max(rect.width, 1) * 2 * .pi + phase
            p.addLine(to: CGPoint(x: x, y: top + sin(angle) * amplitude))
        }
        p.addLine(to: CGPoint(x: rect.maxX + 4, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

enum Palette {
    static let deep = Color(red: 0.04, green: 0.25, blue: 0.43)
    static let mid = Color(red: 0.10, green: 0.45, blue: 0.66)
    static let light = Color(red: 0.50, green: 0.75, blue: 0.87)
    static var water: LinearGradient { LinearGradient(colors: [mid, deep], startPoint: .top, endPoint: .bottom) }
}
