import SakugaInk
import SwiftUI
import Testing
@testable import SakugaNative

@MainActor
struct PackageTests {
    @Test func animatedResourcesAreLoaded() {
        let motion = InkMotion()
        defer { motion.reset() }
        motion.play("progress", 260, 30, 0.75, 0.25)
        let frame = motion.snapshot(progress: true)
        #expect(frame.progress != nil)
        #expect(!frame.data.isEmpty)
        let finite = frame.data.allSatisfy { $0.isFinite }
        #expect(finite)
    }

    @Test func reducedMotionSkipsTheEffect() {
        let motion = InkMotion()
        motion.reduced = true
        motion.play("button", 120, 48)
        #expect(!motion.running)
        #expect(motion.snapshot().data.isEmpty)
    }

    @Test func invalidGeometryDoesNotStartAClock() {
        let motion = InkMotion()
        motion.play("progress", .nan)
        #expect(!motion.running)
    }
}
