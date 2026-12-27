import SakugaInk
import SwiftUI

/// Native checkbox with an inked tick and Sakuga slash, shard, and lettering effects.
public struct SakugaCheckbox: View {
  private let title: String
  @Binding private var checked: Bool
  @Environment(\.sakugaReducedMotion) private var reduceMotion
  @State private var motion = InkMotion()
  @State private var effectStartedAt: Date?
  @State private var reactionID = 0

  public init(_ title: String, isChecked: Binding<Bool>) {
    self.title = title
    self._checked = isChecked
  }

  public var body: some View {
    Button(action: toggle) {
      HStack(spacing: 12) {
        ZStack {
          RoundedRectangle(cornerRadius: 9)
            .fill(.white)
          RoundedRectangle(cornerRadius: 9)
            .strokeBorder(SakugaTheme.ink, lineWidth: 3.2)
          if checked {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: effectStartedAt == nil)) {
              timeline in
              CheckmarkShape(progress: checkmarkProgress(at: timeline.date))
                .stroke(
                  SakugaTheme.ink,
                  style: StrokeStyle(lineWidth: 4.6, lineCap: .round, lineJoin: .round)
                )
                .padding(7)
            }
          }
        }
        .frame(width: 38, height: 38)
        .background {
          RoundedRectangle(cornerRadius: 9)
            .fill(SakugaTheme.lavender)
            .offset(x: 6, y: 7)
        }
        .inkEffects(motion)
        Text(title)
          .font(.system(size: 15, weight: .medium))
          .foregroundStyle(SakugaTheme.ink)
      }
      .padding(.horizontal, 4)
      .padding(.vertical, 5)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(checked ? "Checked" : "Unchecked")
    .accessibilityAddTraits(checked ? .isSelected : [])
  }

  private func checkmarkProgress(at date: Date) -> CGFloat {
    guard let effectStartedAt, checked, !reduceMotion else { return 1 }
    return min(1, max(0, (date.timeIntervalSince(effectStartedAt) - 0.08) / 0.24))
  }

  private func toggle() {
    checked.toggle()
    reactionID += 1
    let thisReaction = reactionID
    guard !reduceMotion else {
      effectStartedAt = nil
      return
    }
    motion.play(checked ? "check" : "puff")
    effectStartedAt = Date()
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(950))
      guard thisReaction == reactionID else { return }
      effectStartedAt = nil
    }
  }

}
private struct CheckmarkShape: Shape {
  var progress: CGFloat

  func path(in rect: CGRect) -> Path {
    var path = Path()
    let start = CGPoint(x: rect.minX, y: rect.midY)
    let bend = CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY)
    let end = CGPoint(x: rect.maxX, y: rect.minY)
    let firstLength = hypot(bend.x - start.x, bend.y - start.y)
    let secondLength = hypot(end.x - bend.x, end.y - bend.y)
    let total = firstLength + secondLength
    let drawLength = total * progress
    path.move(to: start)
    if drawLength <= firstLength {
      let t = drawLength / firstLength
      path.addLine(
        to: CGPoint(x: start.x + (bend.x - start.x) * t, y: start.y + (bend.y - start.y) * t))
    } else {
      path.addLine(to: bend)
      let t = min(1, (drawLength - firstLength) / secondLength)
      path.addLine(to: CGPoint(x: bend.x + (end.x - bend.x) * t, y: bend.y + (end.y - bend.y) * t))
    }
    return path
  }
}

/// Noninteractive marker for a caller-owned choice row. Initial state is quiet.
/// Size controls the marker. Impact scale changes only the decorative artwork.
public struct SakugaRadioIndicator: View {
  private let selected: Bool
  private let size: CGFloat
  private let impactScale: CGFloat
  private let animated: Bool
  @State private var motion = InkMotion()
  @Environment(\.sakugaReducedMotion) private var reduceMotion

  public init(selected: Bool, size: CGFloat = 32, impactScale: CGFloat = 1, animated: Bool = true) {
    self.selected = selected
    self.size = max(0, size)
    self.impactScale = max(0, impactScale)
    self.animated = animated
  }

  public var body: some View {
    let enabled = animated && !reduceMotion
    ZStack {
      Circle().fill(.white)
      Circle().strokeBorder(SakugaTheme.ink, lineWidth: size * 0.1)
      // Keep the center mounted so a reversal inherits the spring's velocity.
      Circle().fill(SakugaTheme.violet)
        .frame(width: size * 19 / 32, height: size * 19 / 32)
        .modifier(RadioScale(value: selected ? 1 : 0))
        .animation(enabled ? .interpolatingSpring(stiffness: 520, damping: 14) : nil,
                   value: selected)
        .id(enabled)
    }
    .frame(width: size, height: size)
    .inkEffects(motion, scale: impactScale)
    .onChange(of: selected) { _, isSelected in
      if isSelected && enabled && impactScale > 0 { motion.play("radio") }
    }
    .onChange(of: enabled) { _, on in
      if !on { motion.reset() }
    }
    .accessibilityHidden(true)
    .allowsHitTesting(false)
  }
}

// Web clamps the spring at zero while the outgoing center settles.
private struct RadioScale: AnimatableModifier {
  nonisolated var value: CGFloat
  nonisolated var animatableData: CGFloat {
    get { value }
    set { value = newValue }
  }
  func body(content: Content) -> some View { content.scaleEffect(max(0, value)) }
}

public struct SakugaRadio<Value: Hashable>: View {
  private let title: String
  private let value: Value
  @Binding private var selection: Value
  @Environment(\.isEnabled) private var enabled

  public init(_ title: String, value: Value, selection: Binding<Value>) {
    self.title = title
    self.value = value
    self._selection = selection
  }

  public var body: some View {
    Button {
      if selection != value { selection = value }
    } label: {
      HStack(spacing: 12) {
        SakugaRadioIndicator(selected: selection == value)
        Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(SakugaTheme.ink)
      }.contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .opacity(enabled ? 1 : 0.5)
    .accessibilityAddTraits(selection == value ? .isSelected : [])
  }
}

/// Custom range slider with a drawn ink track, a white thumb, and a floating readout.
public struct SakugaSlider: View {
  private let title: String?
  private let range: ClosedRange<Double>
  private let unit: String
  @Binding private var value: Double
  @State private var motion = InkMotion()
  @State private var velocity = 0.0
  @State private var peak = 0.0
  @State private var emitted: CGFloat?
  @State private var last: Date?
  @Environment(\.sakugaReducedMotion) private var reduce
  public init(
    _ title: String? = nil, value: Binding<Double>, in range: ClosedRange<Double> = 0...1,
    unit: String = ""
  ) {
    self.title = title
    self._value = value
    self.range = range
    self.unit = unit
  }
  private var span: Double { range.upperBound - range.lowerBound }
  public var body: some View {
    GeometryReader { geo in
      let width = max(1, geo.size.width - 28)
      let x = width * CGFloat(span > 0 ? min(1, max(0, (value - range.lowerBound) / span)) : 0)
      let stretch = 1 + min(1.5, abs(velocity) * 0.3)
      ZStack(alignment: .leading) {
        Capsule().fill(.white).overlay(alignment: .leading) {
          Rectangle().fill(SakugaTheme.violet).frame(width: x + 6)
        }.clipShape(Capsule()).overlay(Capsule().strokeBorder(SakugaTheme.ink, lineWidth: 3.2))
          .frame(height: 14)
        Circle().fill(.white).overlay(Circle().strokeBorder(SakugaTheme.ink, lineWidth: 3.2)).frame(
          width: 28, height: 28
        ).scaleEffect(x: stretch, y: 1 / sqrt(stretch), anchor: velocity > 0 ? .trailing : .leading)
          .offset(x: x)
        Text(value.formatted(.number.precision(.fractionLength(0...2))) + unit).font(
          .system(size: 13, weight: .heavy)
        ).foregroundStyle(SakugaTheme.ink).padding(4).frame(minWidth: 46).background(
          .white, in: RoundedRectangle(cornerRadius: 9)
        ).overlay(RoundedRectangle(cornerRadius: 9).stroke(SakugaTheme.ink, lineWidth: 2.6))
          .background(
            Rectangle().fill(SakugaTheme.ink).frame(width: 9, height: 9).rotationEffect(
              .degrees(45)
            ).offset(y: 13)
          ).fixedSize().rotationEffect(.degrees(min(14, max(-14, -velocity * 5))), anchor: .bottom)
          .position(x: x + 14, y: -17)
      }.frame(height: 46).animation(
        reduce ? nil : .interpolatingSpring(stiffness: 420, damping: 30), value: x
      ).animation(reduce ? nil : .easeOut(duration: 0.1), value: velocity).inkEffects(motion)
        .contentShape(Rectangle()).gesture(
          DragGesture(minimumDistance: 0).onChanged { g in
            let pos = min(width, max(0, g.location.x - 14))
            let raw = range.lowerBound + Double(pos / width) * span
            value = unit == "%" && span >= 100 ? raw.rounded() : raw
            guard !reduce else { return }
            let dt = max(0.008, g.time.timeIntervalSince(last ?? g.time))
            last = g.time
            let speed = (pos - x) / width / dt
            velocity = velocity * 0.45 + speed * 0.55
            peak = abs(velocity) > abs(peak) ? velocity : peak * 0.96
            if abs(velocity) > 0.35 && abs(pos - (emitted ?? x)) > width / 20 {
              motion.play("drag", pos - width / 2, 0, velocity)
              emitted = pos
            }
          }.onEnded { _ in
            motion.play("release", x - width / 2, 0, peak, x == 0 || x == width ? 1 : 0)
            peak = 0
            velocity = 0
            last = nil
            emitted = nil
          })
    }.frame(width: 230, height: 46).padding(.top, 30).accessibilityElement().accessibilityLabel(
      title ?? "Value"
    ).accessibilityValue(value.formatted()).accessibilityAdjustableAction { direction in
      value = min(
        range.upperBound,
        max(range.lowerBound, value + (direction == .increment ? 1 : -1) * span / 100))
    }
  }
}
