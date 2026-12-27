import SakugaInk
import SwiftUI

/// A determinate progress control. Use inline for position within a sequence
/// where reaching the last item does not imply success.
public struct SakugaProgress: View {
  public enum Style: Sendable {
    case regular
    case inline
  }

  private let value: Double
  private let style: Style
  private let animated: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.layoutDirection) private var direction
  @Environment(\.scenePhase) private var phase
  @State private var motion = InkMotion()
  @State private var appeared = false

  public init(value: Double, style: Style = .regular, animated: Bool = true) {
    self.value = value.isNaN ? 0 : min(1, max(0, value))
    self.style = style
    self.animated = animated
  }

  private var inline: Bool { style == .inline }
  private var active: Bool { animated && !reduced && phase == .active }
  private var line: CGFloat { inline ? 1.5 : 4 }
  private var height: CGFloat { inline ? 10 : 38 }
  private var scale: CGFloat { inline ? 0.19 : 1 }

  public var body: some View {
    GeometryReader { proxy in
      let width = proxy.size.width
      TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !active || !motion.running)) { _ in
        let frame = active && motion.running ? motion.snapshot(progress: true) : InkFrame([])
        let position = frame.progress?.fraction ?? value
        VStack(spacing: 64) {
          track(width: width, position: position)
            .background { frame.layer(back: true, scale: scale) }
            .overlay { frame.layer(back: false, scale: scale) }
            .scaleEffect(x: inline && direction == .rightToLeft ? -1 : 1, y: 1)
            .environment(\.layoutDirection, .leftToRight)
          if !inline {
            badge(position).scaleEffect(frame.progress?.tagScale ?? 1)
          }
        }
        .frame(width: width)
        .padding(.top, inline ? 0 : 70)
        .onChange(of: frame.progress?.settled, initial: true) { _, settled in
          if settled == true { motion.reset() }
        }
      }
      .onAppear {
        // Show restored positions quietly. Only a fresh regular presentation loads from zero.
        if active && !appeared && !inline && value > 0 { move(from: 0, width: width) }
        appeared = true
      }
      .onChange(of: value) { previous, next in
        if active && !(inline && next < previous) {
          move(from: previous, width: width)
        } else {
          motion.reset()
        }
      }
      .onChange(of: active) { _, _ in motion.reset() }
      .onChange(of: width) { _, _ in motion.reset() }
      .onChange(of: style) { _, _ in motion.reset() }
      .onDisappear { motion.reset() }
    }
    .frame(maxWidth: inline ? .infinity : 280)
    .frame(height: inline ? height : 207)
    .transaction { $0.animation = nil }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Progress")
    .accessibilityValue(value.formatted(.percent))
  }

  private func move(from start: Double, width: CGFloat) {
    // The original painter leaves four units on either side. Map its inner
    // width to the measured fill so the moving edge and cloud share an origin.
    let logicalWidth = max(0, width - 2 * line) / scale + 8
    motion.play("progress", logicalWidth, 0, value, start, label: inline ? "inline" : "")
  }

  private func track(width: CGFloat, position: Double) -> some View {
    let inside = max(0, width - 2 * line)
    let unit = (height - 2 * line) / 30
    return Capsule().fill(Palette.paper)
      .overlay(alignment: .leading) {
        Rectangle().fill(Palette.accent)
          .frame(width: inside * position, height: height - 2 * line)
          .padding(.leading, line)
      }
      .overlay(alignment: .topLeading) {
        ForEach([22, 37], id: \.self) { x in
          RoundedRectangle(cornerRadius: 2 * unit)
            .fill(.white.opacity(0.92))
            .frame(width: (x == 22 ? 9 : 6) * unit, height: 11 * unit)
            .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.532, d: 1, tx: 2.93 * unit, ty: 0))
            .offset(x: line + CGFloat(x) * unit, y: line + 5 * unit)
        }
      }
      .clipShape(Capsule())
      .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: line))
      .frame(width: width, height: height)
  }

  private func badge(_ position: Double) -> some View {
    let check = Text("✓").font(.system(size: 19, weight: .heavy))
    return (position >= 1 ? Text("Complete \(check)") : Text("\(Int(position * 100))%"))
      .font(.custom("MarkerFelt-Wide", fixedSize: 21).italic())
      .foregroundStyle(Palette.ink)
      .fixedSize()
      .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.17, d: 1, tx: 2.1, ty: 0))
      .padding(.horizontal, 15.5)
      .frame(height: 35)
      .background(Palette.paper)
      .overlay(Rectangle().strokeBorder(Palette.ink, lineWidth: 2.5))
      .background(Rectangle().fill(Palette.accent).offset(x: 5, y: 5))
      .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.213, d: 1, tx: 3.7, ty: 0))
  }
}
