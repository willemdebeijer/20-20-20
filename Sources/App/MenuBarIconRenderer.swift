import AppKit
import TimerCore

/// Renders the crisp monochrome countdown clock and the subtle orange break-due highlight ring
/// for the macOS menu bar status item.
enum MenuBarIconRenderer {
    static let canvasSize = NSSize(width: 20, height: 20)

    // Orange tuned to read cleanly on both light and dark translucent macOS menu bars.
    private static let breakOrange = NSColor(srgbRed: 1.0, green: 0.584, blue: 0.0, alpha: 1.0)
    private static let breakGlowOrange = NSColor(srgbRed: 1.0, green: 0.584, blue: 0.0, alpha: 0.30)

    static func image(for snapshot: BreakTimer.Snapshot) -> NSImage {
        let image = NSImage(size: canvasSize, flipped: false) { rect in
            draw(snapshot: snapshot, in: rect)
            return true
        }
        // Template monochrome during running/paused so macOS automatically adapts to Light/Dark
        // menu bar and wallpaper tinting; full-color only when the orange break highlight is active.
        image.isTemplate = !snapshot.isBreakDue
        return image
    }

    static func draw(snapshot: BreakTimer.Snapshot, in rect: NSRect) {
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let ringRadius: CGFloat = 6.75
        let innerRadius: CGFloat = 5.0

        switch snapshot.phase {
        case .running:
            drawOuterRing(
                center: center,
                radius: ringRadius,
                lineWidth: 1.3,
                color: .black
            )
            drawClockWedge(
                center: center,
                radius: innerRadius,
                remainingFraction: snapshot.remainingFraction,
                color: .black
            )

        case .paused:
            drawOuterRing(
                center: center,
                radius: ringRadius,
                lineWidth: 1.3,
                color: NSColor.black.withAlphaComponent(0.55)
            )
            drawClockWedge(
                center: center,
                radius: innerRadius,
                remainingFraction: snapshot.remainingFraction,
                color: NSColor.black.withAlphaComponent(0.20)
            )
            drawPauseBars(center: center, color: NSColor.black.withAlphaComponent(0.88))

        case .due:
            // Soft outer highlight halo + crisp orange circle around the empty clock.
            drawOuterRing(
                center: center,
                radius: ringRadius + 1.55,
                lineWidth: 2.0,
                color: breakGlowOrange
            )
            drawOuterRing(
                center: center,
                radius: ringRadius,
                lineWidth: 1.8,
                color: breakOrange
            )
        }
    }

    private static func drawOuterRing(
        center: NSPoint,
        radius: CGFloat,
        lineWidth: CGFloat,
        color: NSColor
    ) {
        let ringRect = NSRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let path = NSBezierPath(ovalIn: ringRect)
        path.lineWidth = lineWidth
        color.setStroke()
        path.stroke()
    }

    private static func drawClockWedge(
        center: NSPoint,
        radius: CGFloat,
        remainingFraction: Double,
        color: NSColor
    ) {
        let clamped = min(max(remainingFraction, 0), 1)
        guard clamped > 0.002 else { return }

        color.setFill()

        if clamped >= 0.998 {
            let fullRect = NSRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            NSBezierPath(ovalIn: fullRect).fill()
            return
        }

        // Empty slice grows clockwise from 12 o'clock (90° in non-flipped coordinates).
        let elapsedFraction = 1.0 - clamped
        let startAngle = CGFloat(90.0 - elapsedFraction * 360.0)
        let endAngle: CGFloat = 90.0

        let wedge = NSBezierPath()
        wedge.move(to: center)
        wedge.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: true
        )
        wedge.close()
        wedge.fill()
    }

    private static func drawPauseBars(center: NSPoint, color: NSColor) {
        let barWidth: CGFloat = 1.6
        let barHeight: CGFloat = 5.4
        let gap: CGFloat = 1.6
        let cornerRadius: CGFloat = 0.7

        let leftRect = NSRect(
            x: center.x - gap / 2 - barWidth,
            y: center.y - barHeight / 2,
            width: barWidth,
            height: barHeight
        )
        let rightRect = NSRect(
            x: center.x + gap / 2,
            y: center.y - barHeight / 2,
            width: barWidth,
            height: barHeight
        )

        color.setFill()
        NSBezierPath(roundedRect: leftRect, xRadius: cornerRadius, yRadius: cornerRadius).fill()
        NSBezierPath(roundedRect: rightRect, xRadius: cornerRadius, yRadius: cornerRadius).fill()
    }
}
