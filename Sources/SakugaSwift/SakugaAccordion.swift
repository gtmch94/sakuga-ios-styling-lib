import SakugaInk
import SwiftUI

/// One disclosure. Store the selection in the parent to coordinate a group.
/// Regular follows the web gallery. Inline fills the available width.
public struct SakugaAccordion<Content: View>: View {
  public enum Style: Sendable { case regular, inline }

  private let heading: String
  private let summary: String?
  private let symbol: String?
  private let tint: Color
  private let inline: Bool
  private let animated: Bool
  @Binding private var open: Bool
  private let content: Content
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.dynamicTypeSize) private var type
  @Environment(\.isEnabled) private var enabled
  @Environment(\.scenePhase) private var scene
  @Environment(\.layoutDirection) private var direction
  @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 14.5
  @ScaledMetric(relativeTo: .caption) private var summarySize: CGFloat = 11
  @State private var header = CGSize.zero
  @State private var bodyHeight: CGFloat = 0
  @State private var showing: Bool
  @State private var motion = InkMotion()

  public init(_ heading: String, open: Binding<Bool>, summary: String? = nil,
              systemImage: String? = nil, tint: Color = SakugaTheme.ink,
              style: Style = .regular, animated: Bool = true,
              @ViewBuilder content: () -> Content) {
    self.heading = heading
    self.summary = summary
    self.symbol = systemImage
    self.tint = tint
    self.inline = style == .inline
    self.animated = animated
    _open = open
    _showing = State(initialValue: open.wrappedValue)
    self.content = content()
  }

  private var active: Bool { animated && !reduced && !type.isAccessibilitySize && scene == .active }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !active || !motion.running)) { _ in
      let frame = active && motion.running ? motion.snapshot(accordion: true) : InkFrame([])
      card(frame)
    }
    .onChange(of: open) { _, _ in sync() }
    .onChange(of: active) { _, _ in settle() }
    .onChange(of: direction) { _, _ in settle() }
    .onDisappear { settle() }
    .transaction { $0.animation = nil }
  }

  private func settle() {
    motion.reset()
    showing = open
  }

  private func sync() {
    guard open != showing else { return }
    guard active else { settle(); return }
    guard header.width > 0, bodyHeight > 0 else { return }
    let previous = motion.running ? motion.snapshot(accordion: true).fold?.height : nil
    motion.reset()
    showing = open
    motion.play("accordion", header.width, header.height, bodyHeight,
                open ? -1 : (previous ?? bodyHeight), label: inline ? "inline" : "")
  }

  private func card(_ frame: InkFrame) -> some View {
    let sample = frame.fold
    let age = sample?.age ?? 2
    let cracking = showing && age < 0.105
    let whipping = showing && age >= 0.105 && age < 0.255
    let height = sample?.height ?? (showing ? bodyHeight : 0)
    let reveal = showing ? min(1, max(0, (age - 0.255) / 0.10)) : 0
    let angle = sample?.angle ?? (showing ? 180 : 0)
    let bend = (sample?.bow ?? 0) * (inline ? 0.32 : 1)
    let fill = showing ? min(1, max(0, (age - 0.105) / 0.12)) : max(0, 1 - age / 0.12)
    return VStack(spacing: 0) {
      Group {
        HStack(spacing: 10) {
          if let symbol {
            Image(systemName: symbol).font(.system(size: 14, weight: .semibold))
              .foregroundStyle(Palette.ink)
              .frame(width: 30, height: 30)
              .background(tint.opacity(0.25), in: RoundedRectangle(cornerRadius: 9))
              .accessibilityHidden(true)
          }
          VStack(alignment: .leading, spacing: 2) {
            Text(heading).font(.system(size: titleSize, weight: .heavy))
            if let summary, !summary.isEmpty {
              Text(summary).font(.system(size: summarySize, weight: .medium))
                .foregroundStyle(Palette.ink.opacity(0.8))
                .lineLimit(type.isAccessibilitySize ? nil : 1)
            }
          }
          .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
          Spacer(minLength: 2)
          chevron(angle).opacity(cracking ? 0 : 1)
        }
        .padding(.horizontal, inline ? 14 : 16).padding(.vertical, inline ? 11 : 8)
        .frame(minHeight: inline ? 60 : 48)
        .opacity(cracking || whipping ? 0 : 1)
        .overlay {
          if cracking {
            SpinArrow().frame(width: 58, height: 58)
              .overlay { chevron(-90).scaleEffect(1.35) }
          }
        }
        .contentShape(Rectangle())
      }
      .allowsHitTesting(false)
      .accessibilityHidden(true)
      .onGeometryChange(for: CGSize.self) { $0.size } action: { new in
        if header.width != new.width && motion.running { settle() }
        header = new
        sync()
      }
      ZStack(alignment: .topLeading) {
        if open {
          VStack(spacing: 0) {
            Rectangle().fill(Palette.ink).frame(height: 2)
            content
              .environment(\.accordionAge, min(age, 0.7))
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(inline ? 14 : 0)
          }
          .fixedSize(horizontal: false, vertical: true)
          .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { new in
            bodyHeight = new
            sync()
          }
          .opacity(reveal)
          .offset(x: inline ? (1 - reveal) * (direction == .rightToLeft ? 10 : -10) : 0)
          .allowsHitTesting(reveal == 1)
          .accessibilityHidden(reveal < 1)
        }
      }
      .frame(height: max(0, height), alignment: .top).clipped()
    }
    .foregroundStyle(Palette.ink)
    .frame(width: inline ? nil : 256)
    .frame(maxWidth: inline ? .infinity : nil)
    .background {
      AccordionSurface(header: header.height, bend: bend, crack: sample?.crack ?? 0,
                       fill: fill, seam: cracking, fold: whipping, inline: inline)
    }
    .rotation3DEffect(.degrees((sample?.pitch ?? 0) * (inline ? 0.4 : 1)),
                      axis: (1, 0, 0), anchor: .top, perspective: 0.3)
    .overlay(alignment: .top) {
      let status = [open ? "Expanded" : "Collapsed", summary].compactMap { $0 }.joined(separator: ", ")
      #if os(iOS)
      InkTarget(title: heading, current: status, enabled: enabled) { open.toggle() }
        .frame(width: header.width, height: header.height)
      #else
      Button { open.toggle() } label: {
        Color.clear.frame(height: header.height).contentShape(Rectangle())
      }
      .buttonStyle(.plain).accessibilityLabel(heading).accessibilityValue(status)
      #endif
    }
    .overlay(alignment: .top) {
      frame.layer(back: false, scale: inline ? 0.48 : 1)
        .frame(height: header.height).allowsHitTesting(false)
    }
  }

  private func chevron(_ angle: Double) -> some View {
    Path { p in
      p.move(to: .init(x: 3.5, y: 6))
      p.addLine(to: .init(x: 8, y: 10.5))
      p.addLine(to: .init(x: 12.5, y: 6))
    }
    .stroke(Palette.ink, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
    .frame(width: 16, height: 16).rotationEffect(.degrees(angle)).frame(width: 24, height: 24)
  }
}

private struct RevealTime: EnvironmentKey { static let defaultValue = 2.0 }
private extension EnvironmentValues {
  var accordionAge: Double {
    get { self[RevealTime.self] }
    set { self[RevealTime.self] = newValue }
  }
}

private struct RowEntrance: ViewModifier {
  let index: Int
  @Environment(\.accordionAge) private var age
  @Environment(\.layoutDirection) private var direction
  func body(content: Content) -> some View {
    let delay = Double(min(8, max(index, 0))) * 0.032
    let progress = min(1, max(0, (age - 0.255 - delay) / 0.16))
    content.opacity(min(1, progress * 1.6))
      .offset(x: (direction == .rightToLeft ? 14 : -14) * pow(1 - progress, 3))
  }
}

extension View {
  /// Stagger a row within a SakugaAccordion without delaying its data binding.
  public func sakugaAccordionRow(_ index: Int) -> some View { modifier(RowEntrance(index: index)) }
}

private struct SpinArrow: View {
  var body: some View {
    Canvas { ctx, _ in
      var arc = Path()
      arc.addArc(center: CGPoint(x: 29, y: 29), radius: 20.3,
                 startAngle: .degrees(-112), endAngle: .degrees(143), clockwise: false)
      ctx.stroke(arc, with: .color(Palette.accent), style: StrokeStyle(lineWidth: 4.3, lineCap: .round))
      var arrow = Path()
      arrow.move(to: CGPoint(x: 8, y: 35))
      arrow.addLine(to: CGPoint(x: 15, y: 50))
      arrow.addLine(to: CGPoint(x: 23, y: 37))
      arrow.closeSubpath()
      ctx.fill(arrow, with: .color(Palette.accent))
    }
  }
}

// The silhouette and inner crease use the control's actual width and height.
// Coordinates follow accordion.js boxPath and drawBox (Sakuga VFX, MIT).
private struct AccordionSurface: View {
  let header, bend, crack: CGFloat
  let fill: Double
  let seam, fold, inline: Bool

  var body: some View {
    Canvas { ctx, size in
      ctx.translateBy(x: 34, y: 34)
      let w = size.width - 68, h = size.height - 68
      guard w > 0, h > 0 else { return }
      let c = min(1.5, max(-0.5, bend)) * min(1, max(0, (h - header) / 85))
      let k = min(1.2, max(0, crack))
      let edge = outline(w, h, c, k)
      var shadow = ctx
      shadow.translateBy(x: inline ? 3 : 5.5, y: inline ? 4 : 6.5)
      shadow.fill(edge, with: .color(Palette.lavender))
      ctx.fill(edge, with: .color(Palette.paper))
      var inner = ctx
      inner.clip(to: edge)
      let y = header + 4 * c
      var headerPath = Path()
      headerPath.move(to: .init(x: -20, y: -10))
      headerPath.addLine(to: .init(x: w + 20, y: -10))
      headerPath.addLine(to: .init(x: w + 20, y: y))
      headerPath.addQuadCurve(to: .init(x: -20, y: y), control: .init(x: w/2, y: y - 9*c))
      inner.fill(headerPath, with: .color(Palette.lavender.opacity(fill)))
      if fold && c > 0.12 {
        var p = Path()
        p.move(to: .init(x: -12*c, y: y - 2))
        p.addQuadCurve(to: .init(x: 41.4*c, y: h + 6), control: .init(x: 32.4*c, y: h*0.55))
        p.addLine(to: .init(x: -12, y: h + 6))
        p.closeSubpath()
        inner.fill(p, with: .color(Palette.lavender))
        inner.stroke(p, with: .color(Palette.ink), lineWidth: 2.2)
      }
      ctx.stroke(edge, with: .color(Palette.ink), style: StrokeStyle(lineWidth: inline ? 2.5 : 3.2, lineJoin: .round))
      if seam {
        let x = w / 2, base = h + 4*k
        var p = Path()
        p.move(to: .init(x: x-12, y: base-12))
        p.addLine(to: .init(x: x+2, y: base-2))
        p.addLine(to: .init(x: x-8, y: base+5))
        p.addLine(to: .init(x: x+6, y: base+16))
        ctx.stroke(p, with: .color(Palette.ink), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
      }
    }
    .padding(-34).allowsHitTesting(false).accessibilityHidden(true)
  }

  private func outline(_ w: CGFloat, _ h: CGFloat, _ c: CGFloat, _ k: CGFloat) -> Path {
    let broken = k > 0.15 && abs(c) < 0.15
    let bend = broken ? 0 : c
    let l = -12*bend, r = w+12*bend, bl = 6*bend, br = r
    let floor = broken ? h + 4*k : h
    var path = Path()
    path.move(to: .init(x: l+14, y: 0))
    path.addQuadCurve(to: .init(x: r-14, y: 0), control: .init(x: w/2, y: broken ? 5*k : 7*bend))
    path.addQuadCurve(to: .init(x: r, y: 14), control: .init(x: r, y: 0))
    path.addCurve(to: .init(x: br, y: h-14),
                  control1: .init(x: r-16.9*bend, y: h*0.34), control2: .init(x: br+11.7*bend, y: h*0.70))
    path.addQuadCurve(to: .init(x: br-14, y: floor), control: .init(x: br, y: h))
    path.addQuadCurve(to: .init(x: bl+14, y: floor), control: .init(x: w/2, y: h + (broken ? 10*k : 16*bend)))
    path.addQuadCurve(to: .init(x: bl, y: h-14), control: .init(x: bl, y: h))
    path.addCurve(to: .init(x: l, y: 14),
                  control1: .init(x: bl+9.9*bend, y: h*0.68), control2: .init(x: l+20.9*bend, y: h*0.36))
    path.addQuadCurve(to: .init(x: l+14, y: 0), control: .init(x: l, y: 0))
    path.closeSubpath()
    return path
  }
}
