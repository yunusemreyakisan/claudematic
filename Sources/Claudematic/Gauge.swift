import AppKit
import ClaudematicCore

/// The menu bar icon: a small version of the dial on the app icon.
enum GaugeGlyph {
    /// `position` runs from 0 (nothing left) to 1 (everything left). Without a color the image
    /// follows the menu bar's light or dark look.
    static func image(position: Double, color: NSColor?) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            draw(position: position, color: color ?? .black)
            return true
        }
        image.isTemplate = color == nil
        return image
    }

    private static func draw(position: Double, color: NSColor) {
        let center = NSPoint(x: 9, y: 7.9), count = 9
        func point(_ fraction: Double, _ radius: Double) -> NSPoint {
            let angle = (225 - 270 * fraction) * .pi / 180
            return NSPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        }
        func line(_ fraction: Double, from inner: Double, to outer: Double, width: Double) {
            let path = NSBezierPath()
            path.move(to: point(fraction, inner))
            path.line(to: point(fraction, outer))
            path.lineWidth = width
            path.lineCapStyle = .round
            path.stroke()
        }
        for index in 0..<count {
            let fraction = Double(index) / Double(count - 1)
            // A ray fades in as the needle passes it.
            let lit = min(1, max(0, (position - fraction) * Double(count - 1) + 1))
            color.withAlphaComponent(0.28 + 0.72 * lit).setStroke()
            line(fraction, from: 5.9, to: 7.5, width: 1.7)
        }
        color.set()
        line(position, from: 0, to: 3.7, width: 1.6)
        NSBezierPath(ovalIn: NSRect(x: center.x - 1.7, y: center.y - 1.7, width: 3.4, height: 3.4)).fill()
    }
}

/// Moves the needle and reports each position. A new movement starts where the last one got to.
@MainActor
final class Needle {
    private(set) var position = 0.0
    private var value = 0.0
    private var movement: Task<Void, Never>?
    var onMove: () -> Void = {}

    func move(to value: Double) {
        guard value != self.value else { return }
        self.value = value
        run(.move(from: position, to: value))
    }

    func sweep() { run(.sweep(from: position, to: value)) }

    private func run(_ motion: NeedleMotion) {
        movement?.cancel()
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            position = value
            return onMove()
        }
        let start = Date()
        movement = Task {
            var elapsed = 0.0
            while elapsed < motion.duration {
                elapsed = Date().timeIntervalSince(start)
                position = motion.position(at: elapsed)
                onMove()
                try? await Task.sleep(for: .milliseconds(16))
                if Task.isCancelled { return }
            }
        }
    }
}
