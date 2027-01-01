import Foundation

/// Where the gauge needle is at each moment of a movement. Positions run from 0 (empty) to 1 (full).
public struct NeedleMotion: Equatable, Sendable {
    private struct Leg: Equatable {
        let start: Double, end: Double, duration: TimeInterval
        /// Goes slightly past the end and settles back.
        let settles: Bool

        func position(at elapsed: TimeInterval) -> Double {
            let time = min(1, max(0, elapsed / duration))
            let eased = time * time * (3 - 2 * time)
            guard settles else { return start + (end - start) * eased }
            let left = eased - 1
            return start + (end - start) * (1 + 2.1 * left * left * left + 1.1 * left * left)
        }
    }

    private let legs: [Leg]
    public var duration: TimeInterval { legs.reduce(0) { $0 + $1.duration } }

    /// A move to a new value.
    public static func move(from start: Double, to end: Double) -> NeedleMotion {
        NeedleMotion(legs: [Leg(start: start, end: end, duration: 0.7, settles: true)])
    }

    /// A sweep to the far end of the dial and back, like a car's gauges at ignition.
    public static func sweep(from start: Double, to end: Double) -> NeedleMotion {
        let far: Double = end >= 0.5 ? 0 : 1
        return NeedleMotion(legs: [
            Leg(start: start, end: far, duration: 0.3, settles: false),
            Leg(start: far, end: end, duration: 0.6, settles: true),
        ])
    }

    /// Stays on the dial even when the needle goes past its value.
    public func position(at elapsed: TimeInterval) -> Double {
        var elapsed = elapsed
        for leg in legs.dropLast() {
            if elapsed < leg.duration { return leg.position(at: elapsed) }
            elapsed -= leg.duration
        }
        return min(1, max(0, legs.last?.position(at: elapsed) ?? 0))
    }
}
