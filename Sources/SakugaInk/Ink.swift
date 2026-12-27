import SwiftUI

private struct MotionAllowed: EnvironmentKey {
  static let defaultValue = true
}

extension EnvironmentValues {
  fileprivate var sakugaMotionAllowed: Bool {
    get { self[MotionAllowed.self] }
    set { self[MotionAllowed.self] = newValue }
  }

  /// True when either the system or a containing Sakuga scope requests still artwork.
  public var sakugaReducedMotion: Bool { accessibilityReduceMotion || !sakugaMotionAllowed }
}

extension View {
  /// Disable native Sakuga motion on this view and its descendants.
  /// A child cannot opt back in when a parent or the system has disabled motion.
  public func sakugaMotionEnabled(_ enabled: Bool) -> some View {
    transformEnvironment(\.sakugaMotionAllowed) { $0 = $0 && enabled }
  }
}

extension View {
  /// Draw an ink outline and offset shadow without changing the content's font or padding.
  /// Allow space around the view for the shadow, which extends outside the layout bounds.
  public func sakugaCard(
    fill: Color, ink: Color, shadow: Color, radius: CGFloat = 15,
    lineWidth: CGFloat = 3.2, offset: CGFloat = 6
  ) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
    return background(shape.fill(fill))
      .overlay(shape.strokeBorder(ink, lineWidth: lineWidth).allowsHitTesting(false))
      .background(shape.fill(shadow).offset(x: offset, y: offset > 0 ? offset + 1 : 0))
  }
}

private struct InkStamp<Token: Equatable & Sendable>: ViewModifier {
  var trigger: Token
  var delay: Double
  @Environment(\.sakugaReducedMotion) var reduced
  func body(content: Content) -> some View {
    let reduced = self.reduced
    return content.keyframeAnimator(initialValue: 1.0, trigger: trigger) { v, y in
      v.scaleEffect(x: reduced ? 1 : 1 + (1 - y) * 0.48, y: reduced ? 1 : y)
    } keyframes: { _ in
      LinearKeyframe(1, duration: delay)
      LinearKeyframe(0.7, duration: 0.055)
      SpringKeyframe(1, duration: 0.42, spring: Spring(mass: 1, stiffness: 520, damping: 15))
    }
  }
}
extension View {
  /// Squash and rebound when the trigger changes. Respects Reduce Motion.
  public func sakugaStamp<T: Equatable & Sendable>(_ trigger: T, delay: Double = 0) -> some View {
    modifier(InkStamp(trigger: trigger, delay: delay))
  }
}
