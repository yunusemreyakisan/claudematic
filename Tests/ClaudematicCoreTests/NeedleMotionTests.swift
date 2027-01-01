import Testing
@testable import ClaudematicCore

struct NeedleMotionTests {
    @Test(arguments: [(0.0, 0.97), (0.97, 0.2), (0.5, 0.5)])
    func moveStartsAndEndsAtItsValues(start: Double, end: Double) {
        let motion = NeedleMotion.move(from: start, to: end)
        #expect(abs(motion.position(at: 0) - start) < 0.0001)
        #expect(abs(motion.position(at: motion.duration) - end) < 0.0001)
        #expect(abs(motion.position(at: motion.duration + 5) - end) < 0.0001)
    }

    @Test(arguments: [(0.97, 0.0), (0.1, 1.0)])
    func sweepReachesTheFarEndAndReturns(value: Double, far: Double) {
        let motion = NeedleMotion.sweep(from: value, to: value)
        let positions = stride(from: 0, through: motion.duration, by: 0.005).map(motion.position(at:))
        #expect(positions.contains { abs($0 - far) < 0.01 })
        #expect(abs(motion.position(at: motion.duration) - value) < 0.0001)
    }

    @Test func needleStaysOnTheDial() {
        for motion in [NeedleMotion.move(from: 0, to: 1), .move(from: 1, to: 0), .sweep(from: 1, to: 1), .sweep(from: 0, to: 0)] {
            #expect(stride(from: 0, through: motion.duration, by: 0.005).allSatisfy { (0...1).contains(motion.position(at: $0)) })
        }
    }
}
