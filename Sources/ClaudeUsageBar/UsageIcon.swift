import AppKit

/// Menu bar icon that shows the usage percentage, drawn for any value (0...100).
///
/// Drawn in black as a template image, so it adapts to light and dark menu bars.
/// With a `color` it is drawn in that color instead (e.g. red near the limit).
enum UsageIcon {
    /// Track opacity for the unused part of the icon.
    private static let trackAlpha: CGFloat = 0.3

    /// A ring that fills clockwise from 12 o'clock, with a dot in the center.
    static func ring(percent: Double, color: NSColor? = nil, size: CGFloat = 18) -> NSImage {
        let p = fraction(percent)
        return draw(size: size, color: color) { rect, ink in
            let s = rect.width / 18
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let r = 7 * s
            let w = 2.2 * s

            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: r, startAngle: 0, endAngle: 360)
            track.lineWidth = w
            ink.withAlphaComponent(trackAlpha).setStroke()
            track.stroke()

            if p > 0 {
                let arc = NSBezierPath()
                arc.appendArc(withCenter: center, radius: r,
                              startAngle: 90, endAngle: 90 - 360 * p, clockwise: true)
                arc.lineWidth = w
                arc.lineCapStyle = p < 1 ? .round : .butt
                ink.setStroke()
                arc.stroke()
            }

            let d = 2 * s
            ink.setFill()
            NSBezierPath(ovalIn: NSRect(x: center.x - d, y: center.y - d, width: d * 2, height: d * 2)).fill()
        }
    }

    private static func fraction(_ percent: Double) -> Double {
        max(0, min(100, percent.isFinite ? percent : 0)) / 100
    }

    private static func draw(size: CGFloat, color: NSColor?,
                             _ body: @escaping (NSRect, NSColor) -> Void) -> NSImage {
        let ink = color ?? .black
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            body(rect, ink)
            return true
        }
        image.isTemplate = color == nil
        return image
    }
}
