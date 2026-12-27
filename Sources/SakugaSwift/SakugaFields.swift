import SakugaInk
import SwiftUI

typealias Palette = SakugaTheme

extension View {
  func inkCard(_ radius: CGFloat = 15, fill: Color = .white, shadow: CGFloat = 6) -> some View {
    self.font(.system(size: 16, weight: .heavy)).foregroundStyle(Palette.ink)
      .sakugaCard(fill: fill, ink: Palette.ink, shadow: Palette.lavender, radius: radius, offset: shadow)
  }
}

public struct SakugaInput: View {
  let placeholder: String
  @Binding var text: String
  @FocusState var focused: Bool
  var submitLabel: SubmitLabel = .done
  var fillsWidth: Bool = false
  #if os(iOS)
  var keyboard: UIKeyboardType = .default
  public init(_ placeholder: String, text: Binding<String>,
              keyboard: UIKeyboardType = .default, submitLabel: SubmitLabel = .done,
              fillsWidth: Bool = false) {
    self.placeholder = placeholder
    self._text = text
    self.keyboard = keyboard
    self.submitLabel = submitLabel
    self.fillsWidth = fillsWidth
  }
  #else
  public init(_ placeholder: String, text: Binding<String>,
              submitLabel: SubmitLabel = .done,
              fillsWidth: Bool = false) {
    self.placeholder = placeholder
    self._text = text
    self.submitLabel = submitLabel
    self.fillsWidth = fillsWidth
  }
  #endif
  public var body: some View {
    TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundColor(Color(red: 126/255, green: 121/255, blue: 168/255)))
      .focused($focused).textFieldStyle(.plain)
      #if os(iOS)
      .keyboardType(keyboard)
      #endif
      .submitLabel(submitLabel)
      .sakugaInputStyle(text: text, editing: focused, fillsWidth: fillsWidth)
  }
}

extension View {
  /// Give a custom editor the same artwork and motion as SakugaInput.
  /// Supply the actual editing state, so loading a saved draft stays quiet.
  public func sakugaInputStyle(text: String, editing: Bool, fillsWidth: Bool = false) -> some View {
    modifier(InputStyle(text: text, editing: editing, inline: fillsWidth))
  }
}

private struct InputStyle: ViewModifier {
  let text: String
  let editing: Bool
  let inline: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @Environment(\.layoutDirection) private var direction
  @Environment(\.dynamicTypeSize) private var type
  @ScaledMetric(relativeTo: .body) private var fontSize: CGFloat = 16
  @State private var size = CGSize.zero
  @State private var motion = InkMotion()
  private var active: Bool { !reduced && phase == .active && !type.isAccessibilitySize }

  func body(content: Content) -> some View {
    TimelineView(.animation(minimumInterval: 1/60.0, paused: !active || !motion.running)) { _ in
      let frame = active && motion.running ? motion.snapshot(input: true) : InkFrame([])
      content
        .font(.system(size: fontSize, weight: .semibold))
        .foregroundStyle(Palette.ink).tint(Palette.ink)
        .multilineTextAlignment(.leading)
        .padding(.horizontal, inline ? 14 : 19)
        .frame(maxWidth: inline ? .infinity : 230, minHeight: max(inline ? 44 : 51, fontSize * 1.35 + 18))
        .sakugaCard(fill: Palette.paper, ink: Palette.ink, shadow: Palette.lavender,
                    radius: inline ? 12 : 15, lineWidth: inline ? 2.5 : 3.2, offset: inline ? 3 : 6)
        .overlay {
          if editing {
            RoundedRectangle(cornerRadius: inline ? 16 : 20, style: .circular)
              .strokeBorder(Palette.accent, lineWidth: inline ? 2 : 2.5)
              .padding(inline ? -4 : -5.5).allowsHitTesting(false)
          }
        }
        .scaleEffect(frame.inputScale)
        .overlay { frame.layer(back: false, scale: 1) }
    }
    .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
    .onChange(of: editing) { _, focused in
      guard focused, active, size.width > 0 else { return }
      motion.play("inputFocus", size.width / 2 - 6, -size.height / 2 - 4)
    }
    .onChange(of: text) { old, new in
      guard active, editing, size.width > 0 else { return }
      // Measure through the changed portion for middle edits. Limit shaping work
      // for long pasted strings once the field has scrolled to the trailing edge.
      let suffix = zip(old.reversed(), new.reversed()).prefix(while: { $0 == $1 }).count
      let shown = String(new.dropLast(suffix).prefix(256))
      #if os(iOS)
      let font = UIFont.systemFont(ofSize: fontSize, weight: .semibold)
      #else
      let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
      #endif
      let width = (shown as NSString).size(withAttributes: [.font: font]).width
      let inset: CGFloat = inline ? 14 : 18
      let x = inset + min(max(0, size.width - 2 * inset - 2), width) - size.width / 2
      motion.play("input", direction == .rightToLeft ? -x : x, 10)
    }
    .onChange(of: active) { _, _ in motion.reset() }
    .onDisappear { motion.reset() }
  }
}

public struct SakugaComposer: View {
  @State private var motion = InkMotion()
  @Binding var text: String
  @State private var launches = 0
  let send: (String) -> Void
  public init(text: Binding<String>, onSend: @escaping (String) -> Void) {
    _text = text
    send = onSend
  }
  func commit() {
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
    launches += 1
    motion.play("send", 108, 0)
    send(text)
    text = ""
  }
  public var body: some View {
    HStack {
      TextField("Ask anything...", text: $text).textFieldStyle(.plain).onSubmit(commit)
      Button(action: commit) {
        Image(systemName: "arrow.up").frame(width: 38, height: 38).inkCard(
          19, fill: Palette.violet, shadow: 0)
      }.accessibilityLabel("Send")
    }.padding(10).frame(width: 276).inkCard(22).inkStamp(launches).inkEffects(motion)
      .onChange(of: text) { _, new in if !new.isEmpty { motion.play("type", 108, 0) } }
  }
}

public struct SakugaOTP: View {
  @State private var motion = InkMotion()
  @Binding var code: String
  let complete: (String) -> Void
  @FocusState var focused: Bool
  public init(code: Binding<String>, onComplete: @escaping (String) -> Void = { _ in }) {
    _code = code
    complete = onComplete
  }
  public var body: some View {
    HStack(spacing: 12) {
      ForEach(0..<4, id: \.self) { i in
        Text(String(code.dropFirst(i).prefix(1))).font(.system(size: 25, weight: .black)).frame(
          width: 48, height: 56
        ).inkCard(13, fill: code.count == 4 ? Palette.lavender : .white, shadow: 4).offset(
          y: focused && i == code.count ? -5 : 0
        ).inkStamp(i < code.count)
      }
    }.overlay {
      TextField("One-time code", text: $code).focused($focused).textFieldStyle(.plain)
        #if os(iOS)
          .keyboardType(.numberPad).textContentType(.oneTimeCode)
        #endif
        .opacity(0.03).onChange(of: code) { old, new in
          let digits = String(new.filter { $0.isASCII && $0.isNumber }.prefix(4))
          if digits != new {
            code = digits
            return
          }
          if digits.count > old.count {
            motion.play("otp", Double(digits.count - 1) * 60 - 90, 0, Double(digits.count))
          }
          if digits.count == 4 && old != digits { complete(digits) }
        }
    }.animation(.bouncy, value: code).overlay(alignment: .topTrailing) {
      if code.count == 4 {
        Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white).frame(
          width: 26, height: 26
        ).inkCard(13, fill: Palette.accent, shadow: 0).offset(x: 10, y: -12).transition(.scale)
      }
    }.inkEffects(motion)
  }
}

private struct Star: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    for (x, y) in [
      (12.0, 2.6), (14.9, 8.6), (21.4, 9.5), (16.7, 14.1), (17.8, 20.6), (12, 17.5), (6.2, 20.6),
      (7.3, 14.1), (2.6, 9.5), (9.1, 8.6),
    ] {
      let p = CGPoint(x: x * rect.width / 24, y: y * rect.height / 24)
      if path.isEmpty { path.move(to: p) } else { path.addLine(to: p) }
    }
    path.closeSubpath()
    return path
  }
}
public struct SakugaRating: View {
  @State private var motion = InkMotion()
  @Binding var value: Int
  @State private var lit = 0
  @State private var sequence = 0
  private var compact = false
  fileprivate init(value: Binding<Int>, compact: Bool) {
    _value = value
    self.compact = compact
  }
  public init(value: Binding<Int>) { _value = value }
  public var body: some View {
    HStack(spacing: compact ? 4 : 0) {
      ForEach(1...5, id: \.self) { i in
        Button {
          if value == i { sequence += 1 } else { value = i }
        } label: {
          Star().fill(i <= lit ? (compact ? Palette.accent : Palette.violet) : .white).overlay(
            Star().stroke(
              Palette.ink, style: StrokeStyle(lineWidth: compact ? 2.5 : 3.8, lineJoin: .round))
          ).frame(width: compact ? 26 : 40, height: compact ? 26 : 40).frame(
            width: compact ? 32 : 44, height: compact ? 32 : 44
          ).inkStamp(i <= lit)
        }.accessibilityLabel("\(i) stars").accessibilityAddTraits(i == value ? .isSelected : [])
      }
    }.buttonStyle(.plain).inkEffects(motion)
      .onAppear { lit = value }
      .onChange(of: value) { _, _ in sequence += 1 }
      .task(id: sequence) {
        guard sequence > 0 else { return }
        let target = min(5, max(0, value))
        if motion.reduced || target == 0 {
          lit = target
          return
        }
        let x = Double(target - 3) * (compact ? 36 : 44)
        if compact { motion.play("combo", x, 0, Double(target)) }
        while lit < target {
          if motion.reduced { lit = target; return }
          lit += 1
          if lit < target { try? await Task.sleep(for: .milliseconds(compact ? 35 : 60)) }
          if Task.isCancelled { return }
        }
        lit = target
        if !compact { motion.play("rate", x, 0, Double(target)) }
      }
  }
}
public struct SakugaStarRating: View {
  @Binding var value: Int
  public init(value: Binding<Int>) { _value = value }
  public var body: some View {
    SakugaRating(value: $value, compact: true).padding(.horizontal, 14).padding(.vertical, 8)
      .inkCard(40)
  }
}
public struct SakugaDial: View {
  @State private var motion = InkMotion()
  @Binding var value: Double
  @State private var start: Double?
  @State private var shake = 0.0
  private var intensity: Int { value >= 1.95 ? 3 : value >= 1.4 ? 2 : value >= 1 ? 1 : 0 }
  public init(value: Binding<Double>) { _value = value }
  public var body: some View {
    let angle = min(2, max(0, value)) * 124 - 124
    let tag = ["Calm", "Rev", "Turbo", "MAX"][intensity]
    ZStack {
      Canvas { context, _ in
        let center = CGPoint(x: 88, y: 88)
        func arc(
          _ radius: Double, _ lo: Double, _ hi: Double, _ color: Color, _ width: Double,
          _ offset: CGPoint = .zero
        ) {
          var p = Path()
          p.addArc(
            center: CGPoint(x: 88 + offset.x, y: 88 + offset.y), radius: radius,
            startAngle: .degrees(lo - 90), endAngle: .degrees(hi - 90), clockwise: false)
          context.stroke(
            p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
        arc(76, -124, -55, Palette.lavender, 11, CGPoint(x: -2, y: 3))
        context.fill(
          Path(ellipseIn: CGRect(x: 14, y: 14, width: 148, height: 148)), with: .color(.white))
        if value >= 1.95 {
          arc(67, -124, 124, Palette.accent, 14)
        } else if value >= 1.05 {
          arc(67, 0, max(8, angle), Palette.accent, 14)
        }
        for i in 0...24 {
          let theta = (Double(i) * 248 / 24 - 124) * Double.pi / 180
          func pt(_ r: Double) -> CGPoint {
            CGPoint(x: center.x + sin(theta) * r, y: center.y - cos(theta) * r)
          }
          var tick = Path()
          tick.move(to: pt(i % 4 == 0 ? 60 : 66))
          tick.addLine(to: pt(72))
          context.stroke(
            tick, with: .color(Palette.ink),
            style: StrokeStyle(lineWidth: i % 4 == 0 ? 3 : 2, lineCap: .round))
        }
        arc(74, -124, 124, Palette.ink, 3.4)
      }
      Path { p in
        p.move(to: CGPoint(x: 83, y: 98))
        p.addLine(to: CGPoint(x: 88, y: 28))
        p.addLine(to: CGPoint(x: 93, y: 98))
        p.closeSubpath()
      }
      .fill(Palette.ink).rotationEffect(
        .degrees(angle + shake), anchor: UnitPoint(x: 0.5, y: 88 / 148.0)
      )
      .animation(.interpolatingSpring(stiffness: 420, damping: 23), value: angle)
      Circle().fill(Palette.ink).frame(width: 19, height: 19).offset(y: 14)
      Text(String(format: "%.1f · %@", value, tag)).font(.system(size: 15, weight: .black))
        .foregroundStyle(intensity == 3 ? Palette.accent : Palette.ink).offset(y: 49)
    }.frame(width: 176, height: 148).inkEffects(motion)
      .onChange(of: intensity) { _, level in if level == 3 { motion.play("max") } }
      .task(id: motion.reduced ? 0 : intensity) {
        shake = 0
        guard intensity > 0 && !motion.reduced else { return }
        var tick = 0
        while !Task.isCancelled {
          if !motion.reduced {
            shake = Double.random(in: -1...1) * Double(intensity)
            if tick % 4 == 0 {
              motion.play(
                "turbo", sin((value - 1) * 2.164) * 86, -cos((value - 1) * 2.164) * 86, value)
            }
          }
          tick += 1
          try? await Task.sleep(for: .milliseconds(60))
        }
      }.contentShape(Circle()).gesture(
        DragGesture().onChanged { g in
          if start == nil { start = value }
          value = min(2, max(0, (start ?? value) - g.translation.height / 85))
        }.onEnded { _ in start = nil }
      ).accessibilityElement().accessibilityLabel("Speed").accessibilityValue(value.formatted())
      .accessibilityAdjustableAction {
        value = min(2, max(0, value + ($0 == .increment ? 0.1 : -0.1)))
      }
  }
}
