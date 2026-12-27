import SakugaInk
import SwiftUI

/// A bounded integer with two independent buttons. Use inline in dense rows
/// (at least 88 pt wide) and supply a label when multiple controls are visible.
public struct SakugaStepper: View {
  public enum Style: Sendable { case regular, inline }

  @Binding private var value: Int
  private let bounds: ClosedRange<Int>
  private let style: Style
  private let label: String
  private let animated: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @Environment(\.dynamicTypeSize) private var type
  @Environment(\.layoutDirection) private var direction
  @Environment(\.isEnabled) private var enabled
  @State private var motion = InkMotion()
  @State private var width: CGFloat = 0
  @ScaledMetric(relativeTo: .body) private var digitSize: CGFloat = 15

  public init(value: Binding<Int>, in bounds: ClosedRange<Int> = 0...99,
              style: Style = .regular, label: String = "", animated: Bool = true) {
    _value = value
    self.bounds = bounds
    self.style = style
    self.label = label
    self.animated = animated
  }

  private var inline: Bool { style == .inline }
  private var active: Bool { animated && !reduced && phase == .active && !type.isAccessibilitySize }
  private var size: CGFloat { inline ? min(32, digitSize) : 26 }
  private var height: CGFloat { inline ? max(32, ceil(size * 1.5) + 8) : 60 }
  private var capInset: CGFloat { inline ? min(height / 2 + 1, 25) : 35 }
  private var fxScale: CGFloat { inline ? 0.27 : 1 }
  private func number(_ n: Int) -> String { (0...9).contains(n) ? "0\(n)" : String(n) }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !active || !motion.running)) { _ in
      let frame = active && motion.running ? motion.snapshot(stepper: true) : InkFrame([])
      let step = frame.step
      let scale = step?.scale ?? 1
      HStack(spacing: 0) {
        cap(-1, hit: step?.hit ?? 0).padding(.trailing, inline ? -7 : 0)
        HStack(spacing: inline ? 1 : 6) {
          Text("[")
          Text(number(value)).font(.system(size: size, weight: .black)).monospacedDigit()
            .offset(y: (step?.digit ?? 0) * (inline ? 0.35 : 1))
          Text("]")
        }
        .font(.system(size: size * 0.88, weight: .heavy))
        // Keep the two bracket glyphs paired when the outer controls mirror.
        .environment(\.layoutDirection, .leftToRight)
        .lineLimit(1).minimumScaleFactor(0.55)
        .frame(minWidth: inline ? 20 : 68, maxWidth: inline ? .infinity : nil)
        cap(1, hit: step?.hit ?? 0).padding(.leading, inline ? -7 : 0)
      }
      .foregroundStyle(Palette.ink)
      .frame(minWidth: inline ? 88 : 208, maxWidth: inline ? 164 : nil)
      .frame(height: height)
      .background(Capsule().fill(Palette.paper))
      .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: inline ? 2 : 3.2))
      .background(Capsule().fill(Palette.lavender).offset(x: inline ? 2 : 5, y: inline ? 3 : 6))
      .scaleEffect(x: 1 + (1 - scale) * 0.24, y: scale)
      .rotationEffect(.degrees(step?.tilt ?? 0))
      .overlay { frame.layer(back: false, scale: fxScale) }
      .accessibilityHidden(true)
      .allowsHitTesting(false)
    }
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { new in
      if width != new { width = new; motion.reset() }
    }
    .frame(minHeight: 44)
    .overlay {
      // Keep targets fixed even while the ink is tilted or compressed.
      HStack(spacing: 0) {
        target(-1)
        Spacer(minLength: 0)
        target(1)
      }
    }
    .opacity(enabled ? 1 : 0.5)
    .onChange(of: value) { from, to in
      guard active, width > 0, bounds.contains(from), bounds.contains(to),
            min(from, to) + 1 == max(from, to) else { motion.reset(); return }
      let delta: Double = to > from ? 1 : -1
      let side = direction == .rightToLeft ? -delta : delta
      motion.play("step", side * (width / 2 - capInset) / fxScale, inline ? 1 : 0,
                  delta, label: "\(number(from)),\(number(to))")
    }
    .onChange(of: active) { _, _ in motion.reset() }
    .onChange(of: direction) { _, _ in motion.reset() }
    .onDisappear { motion.reset() }
    .transaction { $0.animation = nil }
  }

  private func allowed(_ delta: Int) -> Bool {
    delta > 0 ? value < bounds.upperBound : value > bounds.lowerBound
  }

  private func cap(_ delta: Int, hit: Double) -> some View {
    let diameter = inline ? capInset * 2 - 8 : 42
    return Text(delta > 0 ? "+" : "−")
      .font(.system(size: inline ? min(24, size + 1) : 24, weight: .black))
      .frame(width: diameter, height: diameter)
      .background(Circle().fill(Palette.lavender.opacity(max(0, hit * Double(delta)))))
      .opacity(allowed(delta) ? 1 : 0.35)
      .frame(width: capInset * 2)
  }

  private func target(_ delta: Int) -> some View {
    let action = delta > 0 ? "Increase" : "Decrease"
    let title = label.isEmpty ? action : "\(action) \(label)"
    let perform = {
      guard allowed(delta) else { return }
      value = min(bounds.upperBound, max(bounds.lowerBound, value + delta))
    }
    #if os(iOS)
    // A UIKit control delivers each touch-up independently, even when several
    // arrive within one SwiftUI render pass in a scrolling form.
    return InkTarget(title: title, current: String(value), enabled: enabled && allowed(delta),
                      perform: perform)
      .frame(width: max(44, capInset * 2), height: max(44, height))
      .disabled(!allowed(delta))
    #else
    return Button(action: perform) {
      Color.clear.frame(width: max(44, capInset * 2), height: max(44, height))
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(!allowed(delta))
    .accessibilityLabel(title)
    .accessibilityValue(String(value))
    #endif
  }
}
