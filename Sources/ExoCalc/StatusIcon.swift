import AppKit

/// Menu bar icon: the ExoCalc mark (open rounded square, dot, "=") drawn as a
/// template image. Geometry follows design/icon/icon.svg (120-unit grid), with
/// thicker strokes and a wider gap around the dot so it stays readable at 18 pt.
enum StatusIcon {
    static func make(size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            let k = rect.width / 120
            func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x * k, y: y * k) }
            NSColor.black.set()

            // Open rounded square (gap at the top-right corner for the dot).
            let frame = NSBezierPath()
            frame.move(to: p(78, 10))
            frame.line(to: p(38, 10))
            frame.appendArc(withCenter: p(38, 38), radius: 28 * k, startAngle: 270, endAngle: 180, clockwise: true)
            frame.line(to: p(10, 82))
            frame.appendArc(withCenter: p(38, 82), radius: 28 * k, startAngle: 180, endAngle: 90, clockwise: true)
            frame.line(to: p(82, 110))
            frame.appendArc(withCenter: p(82, 82), radius: 28 * k, startAngle: 90, endAngle: 0, clockwise: true)
            frame.line(to: p(110, 42))
            frame.lineWidth = 13 * k
            frame.lineCapStyle = .round
            frame.stroke()

            // Dot.
            let r: CGFloat = 10
            NSBezierPath(ovalIn: NSRect(x: (101 - r) * k, y: (19 - r) * k, width: 2 * r * k, height: 2 * r * k)).fill()

            // "=".
            let eq = NSBezierPath()
            eq.move(to: p(36, 47)); eq.line(to: p(84, 47))
            eq.move(to: p(36, 73)); eq.line(to: p(84, 73))
            eq.lineWidth = 14 * k
            eq.lineCapStyle = .round
            eq.stroke()
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "ExoCalc"
        return img
    }
}
