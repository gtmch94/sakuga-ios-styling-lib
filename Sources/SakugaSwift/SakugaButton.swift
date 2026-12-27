import SakugaInk
import SwiftUI

/// Independent parts of the native button animation. Disabling completion
/// removes the sparkle and transition, but leaves the completed checkmark.
public enum SakugaButtonEffect: String, CaseIterable, Hashable, Sendable {
  case squash, pop, tilt, flash, pressMarks
  case burst, shards, smoke, lettering, accentMarks
  case cornerMarks, completion
}

private struct DisabledButtonEffects: EnvironmentKey {
  static let defaultValue: Set<SakugaButtonEffect> = []
}

extension EnvironmentValues {
  fileprivate var disabledButtonEffects: Set<SakugaButtonEffect> {
    get { self[DisabledButtonEffects.self] }
    set { self[DisabledButtonEffects.self] = newValue }
  }
}

extension View {
  /// Suppress specific effects on this button or a whole group. Nested exclusions add up.
  public func sakugaButtonEffectsDisabled(_ effects: Set<SakugaButtonEffect>) -> some View {
    transformEnvironment(\.disabledButtonEffects) { $0.formUnion(effects) }
  }
}

/// The two visual treatments documented by the Sakuga VFX button.
public enum SakugaButtonVariant: Sendable, Equatable {
  case primary
  case secondary
}

/// Layout presets independent of the particle artwork.
public enum SakugaButtonSize: Sendable, Equatable {
  case compact, regular, large
  fileprivate var font: CGFloat { self == .compact ? 16 : self == .large ? 22 : 19 }
  // Match the web's outer regular face. SwiftUI's glyph line box is taller
  // than the CSS 1.1 line height, and half the outline sits outside layout.
  fileprivate var horizontal: CGFloat { self == .compact ? 16 : self == .large ? 36 : 31.25 }
  fileprivate var vertical: CGFloat { self == .compact ? 9 : self == .large ? 17 : 12.5 }
}

/// A native SwiftUI button with a squash, impact frame, and hand-drawn-style effects.
///
/// The state change and action are provided by SwiftUI's real `Button`; effects are
/// decorative and remain independent of the action's result.
public struct SakugaButton<Label: View>: View {
  private let variant: SakugaButtonVariant
  private let action: () -> Void
  private var size: SakugaButtonSize = .regular
  private var fillsWidth = false
  private var animated = true
  private var artworkScale: CGFloat = 1
  private let label: Label
  @Binding private var isComplete: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.disabledButtonEffects) private var disabledEffects
  private var reduceMotion: Bool { reduced || !animated || disabledEffects.count == SakugaButtonEffect.allCases.count }
  private func plays(_ effect: SakugaButtonEffect) -> Bool {
    !reduceMotion && !disabledEffects.contains(effect)
  }
  private var playsImpact: Bool {
    variant == .primary && !reduceMotion &&
      !disabledEffects.isSuperset(of: [.burst, .shards, .smoke, .lettering, .accentMarks])
  }

  @State private var pressedAt: Date?
  @State private var pressOrigin: CGPoint?
  @State private var scrolled = false
  @State private var heldFor: TimeInterval = 0
  @State private var released: Date?
  @State private var motion = InkMotion()
  @State private var width: CGFloat = 132
  @State private var height: CGFloat = 55

  public init(
    variant: SakugaButtonVariant = .primary,
    isComplete: Binding<Bool> = .constant(false),
    action: @escaping () -> Void,
    @ViewBuilder label: () -> Label
  ) {
    self.variant = variant
    self._isComplete = isComplete
    self.action = action
    self.label = label()
  }

  /// Convenience initializer for a text button.
  public init(
    _ title: String,
    variant: SakugaButtonVariant = .primary,
    isComplete: Binding<Bool> = .constant(false),
    action: @escaping () -> Void
  ) where Label == Text {
    self.init(variant: variant, isComplete: isComplete, action: action) {
      Text(title)
    }
  }

  /// Size the face and its padding. Compact retains a minimum 44 pt hit target.
  public func buttonSize(_ size: SakugaButtonSize) -> Self {
    var copy = self
    copy.size = size
    return copy
  }

  /// Fill the proposed width with the button itself. Limit the horizontal
  /// overshoot and tilt so a long label stays inside normal screen margins.
  public func fullWidth(_ enabled: Bool = true) -> Self {
    var copy = self
    copy.fillsWidth = enabled
    return copy
  }

  private var stretchLimit: CGFloat {
    fillsWidth ? 1 + 8 / max(width, 44) : .infinity
  }

  /// Suppress motion locally without overriding the system's Reduce Motion preference.
  public func motionEnabled(_ enabled: Bool) -> Self {
    var copy = self
    copy.animated = enabled
    return copy
  }

  /// Reduce the reach of decorative artwork in dense layouts. The button and its hit area stay intact.
  public func impactScale(_ scale: CGFloat) -> Self {
    var copy = self
    copy.artworkScale = scale.isFinite ? min(1, max(0.5, scale)) : 1
    return copy
  }

  public var body: some View {
    ZStack {
      Button(action: performAction) {
        TimelineView(.animation(minimumInterval: 1 / 60.0, paused: released == nil)) { tick in
          let elapsed = released.map { max(0, tick.date.timeIntervalSince($0)) } ?? 2
          let pose = ImpactPose(elapsed: elapsed, heldFor: heldFor, primary: variant == .primary,
                                squashEnabled: plays(.squash), popEnabled: plays(.pop))
          // Limit the rise at the ends of a wide face to six points.
          let tilt = fillsWidth ? min(5, atan(12 / max(width, 44)) * 180 / .pi) : 5
          buttonFace(isImpactFrame: variant == .primary && plays(.flash) && elapsed < 0.19)
            .scaleEffect(x: min(pose.width, stretchLimit), y: pose.height)
            .rotationEffect(.degrees(plays(.tilt) ? pose.angle * tilt / 5 : 0))
        }
      }
      .buttonStyle(
        SakugaButtonPressStyle(variant: variant, reduceMotion: !plays(.squash), stretchLimit: stretchLimit) { down in
          if down {
            pressOrigin = nil
            scrolled = false
            pressedAt = Date()
            if variant == .primary && plays(.pressMarks) {
              motion.play("press", 0, 0, width / artworkScale, height / artworkScale)
            }
          } else if let start = pressedAt {
            // A cancelled button doesn't call performAction. Clear its press
            // after SwiftUI finishes delivering this touch's release.
            Task { @MainActor in
              if pressedAt == start { clearPress() }
            }
          }
        }
      )
      .accessibilityAddTraits(.isButton)
    }
    .inkEffects(motion, scale: artworkScale, behindContent: fillsWidth && variant == .primary)
    .task(id: reduceMotion) {
      guard playsImpact || (variant == .primary && plays(.pressMarks)) else { return }
      await Task.yield()
      if !Task.isCancelled { motion.prepareImpact() }
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      width = $0.width
      height = $0.height
    }
    // In a scrolling sheet the finger can stay over the button while the
    // entire row moves. Observe the stable layout slot, not the squashed face.
    .onGeometryChange(for: CGPoint?.self) { [tracking = pressedAt != nil] proxy in
      tracking ? proxy.frame(in: .global).origin : nil
    } action: { point in
      guard let point, pressedAt != nil else { return }
      if let origin = pressOrigin {
        if !scrolled && hypot(point.x - origin.x, point.y - origin.y) > 10 {
          scrolled = true
          motion.reset()
        }
      } else {
        pressOrigin = point
      }
    }
    .task(id: released) {
      guard released != nil else { return }
      try? await Task.sleep(for: .milliseconds(1070))
      if !Task.isCancelled { released = nil }
    }
    .onDisappear {
      released = nil
      clearPress()
    }
    .onChange(of: reduceMotion) { _, _ in stopEffects() }
    .onChange(of: disabledEffects) { _, _ in stopEffects() }
    .onChange(of: isComplete) { _, done in
      if done && plays(.completion) && variant == .primary {
        motion.play("done", (width / 2 - 16) / artworkScale, -24 / artworkScale)
      }
    }
  }

  private func buttonFace(isImpactFrame: Bool) -> some View {
    let face = RoundedRectangle(
      cornerRadius: SakugaTheme.buttonCornerRadius - SakugaTheme.buttonBorderWidth / 2, style: .circular)
    return HStack(spacing: isComplete ? 7 : 0) {
      label
        .font(.custom("AvenirNext-HeavyItalic", size: size.font, relativeTo: .headline))
        .tracking(-0.2)

      if isComplete && variant == .primary {
        Image(systemName: "checkmark")
          .font(.system(size: 16, weight: .black))
          .foregroundStyle(SakugaTheme.accent)
          .transition(plays(.completion) ? .scale.combined(with: .opacity) : .identity)
      }
    }
    .foregroundStyle(isImpactFrame ? SakugaTheme.paper : SakugaTheme.ink)
    .padding(.horizontal, size.horizontal)
    .padding(.vertical, size.vertical)
    .frame(minWidth: 44, maxWidth: fillsWidth ? .infinity : nil, minHeight: 44)
    .contentShape(Rectangle())
    .background {
      face.fill(isImpactFrame ? SakugaTheme.ink : SakugaTheme.paper)
    }
    .overlay {
      face.stroke(SakugaTheme.ink, lineWidth: SakugaTheme.buttonBorderWidth)
    }
    .background {
      face.inset(by: -SakugaTheme.buttonBorderWidth / 2)
        .fill(isImpactFrame ? Color.clear : SakugaTheme.lavender)
        .offset(x: 6, y: 7)
    }
    .fixedSize(horizontal: false, vertical: true)
  }

  private func stopEffects() {
    // Keep the gesture and its scroll-cancellation state intact.
    motion.reset()
    released = nil
  }

  private func clearPress() {
    pressedAt = nil
    pressOrigin = nil
    scrolled = false
  }

  private func performAction() {
    guard !scrolled else { clearPress(); return }
    if !reduceMotion {
      let now = Date()
      heldFor = pressedAt.map { min(1, max(0, now.timeIntervalSince($0))) } ?? 0
      if plays(.squash) || (variant == .primary && (plays(.pop) || plays(.tilt) || plays(.flash))) {
        released = now
      }
      if variant == .secondary && plays(.cornerMarks) {
        motion.play("corner", (width / 2 - 8) / artworkScale, -(height / 2 + 4) / artworkScale)
      } else if playsImpact {
        // A scaled impact should still clear the upper edge of a wide face.
        // Pull the side puffs in from the screen edges and keep the label readable.
        let lift = fillsWidth ? max(0, height / 2 - 20 * artworkScale) : 0
        let spread = fillsWidth ? max(44, width - 24) : width
        motion.play("button", 0, -lift / artworkScale, spread / artworkScale, excluding: disabledEffects)
      }
    }
    clearPress()
    action()
  }
}

/// The three independent springs used by squashy() in the reference.
/// Resample the release against elapsed time so dropped frames don't extend the hit.
private struct ImpactPose {
  let width: Double
  let height: Double
  let angle: Double
  init(elapsed: Double, heldFor: Double, primary: Bool, squashEnabled: Bool, popEnabled: Bool) {
    guard elapsed < 1.07 else {
      width = 1
      height = 1
      angle = 0
      return
    }
    var squash = primary ? 0.6 : 0.8
    var velocity = primary ? 0.0 : 4.0
    // Carry the compression and its velocity through release, as squashy() does.
    if heldFor > 0 {
      let low = primary ? 0.5 : 0.72
      velocity = 0
      squash = 1
      let count = Int(ceil(heldFor / 0.008))
      let dt = heldFor / Double(count)
      for _ in 0..<count {
        velocity += (-520 * (squash - low) - 15 * velocity) * dt
        squash += velocity * dt
      }
      squash = min(squash, primary ? 0.6 : 0.8)
      if !primary { velocity += 4 }
    }
    var pop = primary ? 1.24 : 1.0
    var popSpeed = 0.0
    var tilt = primary ? -5.0 : 0.0
    var spin = 0.0
    let steps = max(1, Int(ceil(elapsed / 0.008)))
    let h = elapsed / Double(steps)
    for i in 0..<steps {
      if primary && Double(i) * h < 0.2 && Double(i + 1) * h >= 0.2 { squash = 1.22 }
      velocity += (-520 * (squash - 1) - 15 * velocity) * h
      squash += velocity * h
      popSpeed += (-300 * (pop - 1) - 12 * popSpeed) * h
      pop += popSpeed * h
      spin += (-260 * tilt - 10 * spin) * h
      tilt += spin * h
    }
    if !squashEnabled { squash = 1 }
    if !popEnabled { pop = 1 }
    width = (1 + (1 - squash) * (primary ? 0.24 : 0.3)) * pop
    height = squash * pop
    angle = tilt
  }
}

/// Shared paper, ink, lavender, violet, and accent colors for SakugaSwift controls.
public enum SakugaTheme {
  public static let paper = Color.white
  public static let ink = Color(red: 29 / 255, green: 26 / 255, blue: 74 / 255)
  public static let lavender = Color(red: 184 / 255, green: 179 / 255, blue: 1)
  public static let violet = Color(red: 143 / 255, green: 141 / 255, blue: 247 / 255)
  public static let accent = Color(red: 1, green: 95 / 255, blue: 168 / 255)
  public static let buttonCornerRadius: CGFloat = 15
  public static let buttonBorderWidth: CGFloat = 3.2
}

private struct SakugaButtonPressStyle: ButtonStyle {
  let variant: SakugaButtonVariant
  let reduceMotion: Bool
  let stretchLimit: CGFloat
  let press: (Bool) -> Void

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(
        x: configuration.isPressed && !reduceMotion ? min(variant == .primary ? 1.12 : 1.084, stretchLimit) : 1,
        y: configuration.isPressed && !reduceMotion ? (variant == .primary ? 0.5 : 0.72) : 1,
        anchor: .center
      )
      .animation(
        reduceMotion || !configuration.isPressed
          ? nil : .interpolatingSpring(stiffness: 520, damping: 15),
        value: configuration.isPressed
      )
      .onChange(of: configuration.isPressed) { _, pressed in
        press(pressed)
      }
  }
}
