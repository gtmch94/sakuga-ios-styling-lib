import SakugaInk
import CoreText
import JavaScriptCore
import SwiftUI

/// One local particle clock per active control. No browser, view snapshots or DOM.
@MainActor @Observable final class InkMotion {
  private static let factory: JSValue? = {
    guard let context = JSContext() else { return nil }
    context.exceptionHandler = { _, error in
      #if DEBUG
        print("Sakuga effect error:", error?.toString() ?? "unknown")
      #endif
    }
    let files = ["Geometry", "Recorder", "Cues"].compactMap { name in
      Bundle.module.url(forResource: name, withExtension: "js").flatMap {
        try? String(contentsOf: $0, encoding: .utf8)
      }
    }
    return context.evaluateScript(
      "(function(){'use strict';\n" + files.joined(separator: "\n") + "\nreturn {frame,cue};})")
  }()
  @ObservationIgnored private var scene: JSValue?
  @ObservationIgnored private var last: CFTimeInterval = 0
  @ObservationIgnored private var stop: Task<Void, Never>?
  private(set) var running = false
  var reduced = false
  /// Prepare the shared geometry and lettering before the first interaction.
  /// Each button still creates its own scene only when pressed.
  func prepareImpact() {
    _ = Self.factory
    InkFrame.prepareLettering()
  }

  func play(
    _ name: String, _ x: Double = 0, _ y: Double = 0, _ a: Double = 0, _ b: Double = 0,
    label: String = "", excluding: Set<SakugaButtonEffect> = []
  ) {
    guard !reduced, [x, y, a, b].allSatisfy({ $0.isFinite }) else { return }
    if scene == nil {
      scene = Self.factory?.call(withArguments: [])
      last = CACurrentMediaTime()
    }
    var arguments: [Any] = [name, x, y, a, b, String(label.prefix(42))]
    if !excluding.isEmpty { arguments.append(excluding.map(\.rawValue)) }
    scene?.invokeMethod("cue", withArguments: arguments)
    running = true
    stop?.cancel()
    if name == "progress" || (name == "agent" && (label == "thinking" || label == "streaming")) {
      return
    }
    stop = Task { @MainActor [weak self] in
      try? await Task.sleep(for: .seconds(1.9))
      if !Task.isCancelled { self?.reset() }
    }
  }
  func reset() {
    stop?.cancel()
    scene = nil
    running = false
  }
  func snapshot(progress: Bool = false, segmented: Bool = false, stepper: Bool = false,
                input: Bool = false, accordion: Bool = false, refresh: Bool = false,
                agent: Bool = false, deck: Bool = false, tabs: Bool = false) -> InkFrame {
    let time = CACurrentMediaTime()
    let dt = min(0.05, max(0, time - last))
    last = time
    guard let result = scene?.invokeMethod("frame", withArguments: [dt]),
      let context = result.context.jsGlobalContextRef,
      let object = result.jsValueRef
    else { return InkFrame([]) }
    let sample = progress ? InkFrame.ProgressSample(
      fraction: result.forProperty("fraction").toDouble(),
      tagScale: result.forProperty("tagScale").toDouble(),
      settled: result.forProperty("settled").toBool()
    ) : nil
    let phase = segmented ? result.forProperty("segmentPhase").toInt32() : 2
    let scale = input ? result.forProperty("inputScale").toDouble() : 1
    let tab = tabs && result.hasProperty("tabLeft") ? InkFrame.Tab(
      left: result.forProperty("tabLeft").toDouble(),
      width: result.forProperty("tabWidth").toDouble(),
      lift: result.forProperty("tabLift").toDouble()
    ) : nil
    let flight = deck && result.hasProperty("deckX") ? InkFrame.Flight(
      x: result.forProperty("deckX").toDouble(),
      sx: result.forProperty("deckSX").toDouble(),
      sy: result.forProperty("deckSY").toDouble(),
      direction: result.forProperty("deckFly").toDouble(),
      travel: result.forProperty("deckP").toDouble(),
      shrink: result.forProperty("deckShrink").toDouble(),
      start: result.forProperty("deckStart").toDouble()
    ) : nil
    let status = agent ? InkFrame.Status(
      x: result.forProperty("agentX").toDouble(),
      y: result.forProperty("agentY").toDouble(),
      angle: result.forProperty("agentAngle").toDouble()
    ) : nil
    let liquid = refresh ? InkFrame.Liquid(
      stretch: result.forProperty("stretch").toDouble(),
      recoil: result.forProperty("recoil").toDouble()
    ) : nil
    let fold = accordion ? InkFrame.Fold(
      age: result.forProperty("foldAge").toDouble(),
      height: result.forProperty("foldHeight").toDouble(),
      bow: result.forProperty("foldBow").toDouble(),
      crack: result.forProperty("foldCrack").toDouble(),
      pitch: result.forProperty("foldPitch").toDouble(),
      angle: result.forProperty("foldAngle").toDouble()
    ) : nil
    let step = stepper ? InkFrame.StepSample(
      scale: result.forProperty("stepScale").toDouble(),
      tilt: result.forProperty("stepTilt").toDouble(),
      digit: result.forProperty("stepDigit").toDouble(),
      hit: result.forProperty("stepHit").toDouble()
    ) : nil
    let count = JSObjectGetTypedArrayLength(context, object, nil)
    guard count > 0, let ptr = JSObjectGetTypedArrayBytesPtr(context, object, nil) else {
      return InkFrame([])
    }
    return withExtendedLifetime(result) {
      InkFrame(
        Array(UnsafeBufferPointer(start: ptr.assumingMemoryBound(to: Double.self), count: count)),
        progress: sample, segmentPhase: phase, step: step, inputScale: scale, fold: fold,
        liquid: liquid, status: status, flight: flight, tab: tab)
    }
  }
}

private struct InkLayers: ViewModifier {
  let motion: InkMotion
  let scale: CGFloat
  let behindContent: Bool
  @Environment(\.sakugaReducedMotion) var reduced
  func body(content: Content) -> some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !motion.running || reduced)) { _ in
      let frame = motion.running && !reduced ? motion.snapshot() : InkFrame([])
      content.background {
        frame.layer(back: true, scale: scale)
        if behindContent { frame.layer(back: false, scale: scale) }
      }.overlay {
        if !behindContent { frame.layer(back: false, scale: scale) }
      }
    }
    .transaction { transaction in
      if reduced {
        transaction.animation = nil
        transaction.disablesAnimations = true
      }
    }
    .onChange(of: reduced, initial: true) { _, value in
      motion.reduced = value
      if value { motion.reset() }
    }
    .onDisappear { motion.reset() }
  }
}
extension View {
  func inkEffects(_ motion: InkMotion, scale: CGFloat = 1, behindContent: Bool = false) -> some View {
    modifier(InkLayers(motion: motion, scale: scale, behindContent: behindContent))
  }
}

struct InkFrame: Sendable {
  struct Tab: Sendable { let left, width, lift: Double }
  let tab: Tab?
  struct Flight: Sendable { let x, sx, sy, direction, travel, shrink, start: Double }
  let flight: Flight?
  struct Status: Sendable { let x, y, angle: Double }
  let status: Status?
  struct Liquid: Sendable { let stretch, recoil: Double }
  let liquid: Liquid?
  struct Fold: Sendable {
    let age, height, bow, crack, pitch, angle: Double
  }
  let fold: Fold?
  struct StepSample: Sendable {
    let scale, tilt, digit, hit: Double
  }
  let step: StepSample?
  let inputScale: Double
  struct ProgressSample: Sendable {
    let fraction: Double
    let tagScale: Double
    let settled: Bool
  }
  let data: [Double]
  let progress: ProgressSample?
  private let segmentPhase: Int32
  var dashing: Bool { segmentPhase < 2 }
  var launching: Bool { segmentPhase == 0 }
  init(_ buffer: [Double], progress: ProgressSample? = nil, segmentPhase: Int32 = 2,
       step: StepSample? = nil, inputScale: Double = 1, fold: Fold? = nil,
       liquid: Liquid? = nil, status: Status? = nil, flight: Flight? = nil, tab: Tab? = nil) {
    self.tab = tab
    self.flight = flight
    self.status = status
    self.liquid = liquid
    self.fold = fold
    self.inputScale = inputScale
    self.step = step
    self.segmentPhase = segmentPhase
    data = buffer
    self.progress = progress
  }
  static func prepareLettering() { _ = words }
  @ViewBuilder func layer(back: Bool, scale: CGFloat) -> some View {
    if !data.isEmpty {
      let split = 1 + Int(data[0])
      let slice = back ? data[1..<split] : data[split...]
      if !slice.isEmpty {
        Canvas { context, size in
          context.withCGContext { cg in
            cg.translateBy(x: size.width / 2, y: size.height / 2)
            cg.scaleBy(x: scale, y: scale)
            Self.draw(slice, cg, stepDigits: step != nil)
          }
        }.padding(-215).allowsHitTesting(false).accessibilityHidden(true)
      }
    }
  }
  private static let words: [Path] = {
    guard let file = Bundle.module.url(forResource: "Lettering", withExtension: "json"),
      let data = try? Data(contentsOf: file)
    else { return [] }
    let letters = (try? JSONDecoder().decode([[Double]].self, from: data)) ?? []
    return letters.map { commands in
      let p = CGMutablePath()
      var i = 0
      func point() -> CGPoint {
        defer { i += 2 }
        return CGPoint(x: commands[i], y: commands[i + 1])
      }
      while i < commands.count {
        let op = commands[i]
        i += 1
        switch op {
        case 1: p.move(to: point())
        case 2: p.addLine(to: point())
        case 3:
          let a = point()
          let b = point()
          p.addCurve(to: point(), control1: a, control2: b)
        default: p.closeSubpath()
        }
      }
      return Path(p)
    }
  }()
  private static func color(_ n: Double) -> CGColor {
    let v = Int(n)
    return CGColor(
      srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
      blue: CGFloat(v & 255) / 255, alpha: 1)
  }
  // Immutable vector data can be replayed by Canvas without touching JS on its render thread.
  private static func draw(_ stream: ArraySlice<Double>, _ cg: CGContext, stepDigits: Bool) {
    var i = stream.startIndex
    func read() -> Double {
      defer { i += 1 }
      return stream[i]
    }
    func point() -> CGPoint { CGPoint(x: read(), y: read()) }
    func rect() -> CGRect { CGRect(x: read(), y: read(), width: read(), height: read()) }
    cg.setLineCap(.round)
    cg.setLineJoin(.round)
    cg.setMiterLimit(3)
    while i < stream.endIndex {
      switch Int(read()) {
      case 1: cg.move(to: point())
      case 2: cg.addLine(to: point())
      case 3:
        let a = point()
        let b = point()
        cg.addCurve(to: point(), control1: a, control2: b)
      case 4: cg.closePath()
      case 5:
        let a = point()
        cg.addQuadCurve(to: point(), control: a)
      case 6:
        cg.addArc(
          center: point(), radius: read(), startAngle: read(), endAngle: read(),
          clockwise: read() != 0)
      case 7:
        let center = point()
        let rx = read()
        let ry = read()
        let angle = read()
        let start = read()
        let end = read()
        let cw = read() != 0
        if rx > 0 && ry > 0 {
          cg.saveGState()
          cg.translateBy(x: center.x, y: center.y)
          cg.rotate(by: angle)
          cg.scaleBy(x: rx, y: ry)
          cg.addArc(center: .zero, radius: 1, startAngle: start, endAngle: end, clockwise: cw)
          cg.restoreGState()
        }
      case 8:
        let box = rect()
        let r = read()
        cg.addPath(CGPath(roundedRect: box, cornerWidth: r, cornerHeight: r, transform: nil))
      case 9: cg.saveGState()
      case 10: cg.restoreGState()
      case 11: cg.translateBy(x: read(), y: read())
      case 12: cg.scaleBy(x: read(), y: read())
      case 13: cg.rotate(by: read())
      case 14:
        cg.setFillColor(color(read()))
        cg.fillPath(using: read() == 1 ? .evenOdd : .winding)
      case 15:
        cg.setStrokeColor(color(read()))
        cg.setLineWidth(read())
        let style = Int(read())
        cg.setLineJoin(style & 1 == 1 ? .miter : .round)
        cg.setLineCap(style & 2 == 2 ? .butt : .round)
        cg.strokePath()
      case 16:
        // Core Graphics treats an empty path as a no-op. HTML Canvas clips it to nothing.
        let evenOdd = read() == 1
        if cg.isPathEmpty {
          cg.clip(to: .zero)
        } else {
          cg.clip(using: evenOdd ? .evenOdd : .winding)
        }
      case 17:
        cg.setFillColor(color(read()))
        cg.fill(rect())
      case 18:
        let id = Int(read())
        let ink = color(read())
        let edge = color(read())
        let dots = read() == 1
        let box = rect()
        guard words.indices.contains(id) else { continue }
        cg.saveGState()
        let scale = box.width / 576
        cg.translateBy(x: box.minX + 28 * scale, y: box.minY + 28 * scale)
        cg.scaleBy(x: scale, y: scale)
        cg.addPath(words[id].cgPath)
        if let path = cg.path {
          cg.setStrokeColor(edge)
          cg.setLineWidth(37.44)
          cg.strokePath()
          cg.addPath(path)
          cg.setFillColor(dots ? CGColor(gray: 1, alpha: 1) : ink)
          cg.fillPath()
          if dots {
            cg.addPath(path)
            cg.clip()
            cg.setFillColor(edge)
            for row in 0...26 {
              for col in 0...24 {
                cg.fillEllipse(
                  in: CGRect(
                    x: Double(col * 22 + (row % 2) * 11) - 5.2, y: Double(row * 22) - 5.2,
                    width: 10.4, height: 10.4))
              }
            }
          }
        }
        cg.restoreGState()
      case 19:
        let origin = point()
        let ink = color(read())
        let stroke = read()
        let size = read()
        let alignment = read()
        let length = Int(read())
        let text = String(decoding: (0..<length).map { _ in UInt16(read()) }, as: UTF16.self)
        let font: CTFont
        if stepDigits {
          #if os(iOS)
          font = UIFont.systemFont(ofSize: size, weight: .black) as CTFont
          #else
          font = NSFont.systemFont(ofSize: size, weight: .black) as CTFont
          #endif
        } else {
          font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, size, nil)
        }
        let line = CTLineCreateWithAttributedString(
          NSAttributedString(
            string: text,
            attributes: [
              .font: font,
              NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
            ]))
        cg.saveGState()
        cg.translateBy(x: origin.x, y: origin.y)
        cg.scaleBy(x: 1, y: -1)
        cg.setTextDrawingMode(stroke > 0 ? .stroke : .fill)
        cg.setFillColor(ink)
        cg.setStrokeColor(ink)
        cg.setLineWidth(stroke)
        cg.textPosition = CGPoint(
          x: -CTLineGetTypographicBounds(line, nil, nil, nil) * alignment, y: -size * 0.36)
        CTLineDraw(line, cg)
        cg.restoreGState()
      default: return
      }
    }
  }
}

extension View {
  func inkStamp<T: Equatable & Sendable>(_ trigger: T, delay: Double = 0) -> some View {
    sakugaStamp(trigger, delay: delay)
  }
}
