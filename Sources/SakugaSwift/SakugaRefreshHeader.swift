import SakugaInk
import SwiftUI

public enum SakugaRefreshPhase: Equatable, Sendable {
  case idle, pulling(CGFloat), refreshing, simulatePull
}

/// A passive liquid header. Supply the scroll view's positive overscroll and signal
/// refreshing from its async callback. This view never installs a drag recognizer.
public struct SakugaRefreshHeader<Bar: View, Content: View>: View {
  public typealias Phase = SakugaRefreshPhase
  let phase: Phase
  let inline: Bool
  let compact: Bool
  let animated: Bool
  let bar: Bar
  let content: Content
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var scene
  @State private var motion = InkMotion()
  @State private var width: CGFloat = 256
  @State private var separated = false

  public init(phase: Phase, inline: Bool = false, compact: Bool = false, animated: Bool = true,
              @ViewBuilder bar: () -> Bar, @ViewBuilder content: () -> Content) {
    self.phase = phase
    self.inline = inline || compact
    self.compact = compact
    self.animated = animated
    self.bar = bar()
    self.content = content()
  }

  private var enabled: Bool { animated && !reduced && scene == .active }

  private func displacement(_ phase: Phase) -> CGFloat {
    guard case let .pulling(value) = phase else { return 0 }
    let y = min(118, max(0, value))
    return y < 72 ? y : 72 + (y - 72) * 0.48
  }

  private func transition(from old: Phase, to new: Phase) {
    guard enabled else { return }
    switch new {
    case .pulling:
      if motion.running { motion.reset() }
      separated = false
    case .simulatePull:
      motion.reset()
      separated = false
      motion.play("refresh", label: "preview")
    case .refreshing:
      if old != .simulatePull { motion.reset() }
      separated = true
      motion.play("refresh", 0, 0, displacement(old), inline ? 128 : width / 2)
    case .idle:
      if case .pulling = old, !inline {
        motion.play("refresh", 0, 0, displacement(old), label: "cancel")
      }
    }
  }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !enabled || !motion.running)) { _ in
      let frame = enabled && motion.running ? motion.snapshot(refresh: true) : InkFrame([])
      let amount = enabled ? frame.liquid?.stretch ?? displacement(phase) : 0
      let rise = inline ? amount : 0
      let recoil = frame.liquid?.recoil ?? 0
      let outline = LiquidCard(stretch: amount, recoil: recoil, shade: false, separated: separated, compact: compact)
      VStack(spacing: compact ? 4 : 12) {
        bar.frame(maxWidth: .infinity).frame(height: compact ? 26 : 46).offset(y: -rise)
        content.frame(maxWidth: .infinity, minHeight: compact ? 18 : 36).offset(y: amount - rise)
      }
      .foregroundStyle(Palette.ink)
      .frame(width: inline ? nil : 256)
      .frame(minWidth: 232)
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
      .background {
        GeometryReader { proxy in
          ZStack {
            outline.fill(Palette.lavender).offset(x: inline ? 3 : 5.5, y: inline ? 3 : 6.5)
            outline.fill(.white)
            LiquidCard(stretch: amount, recoil: recoil, shade: true, separated: separated, compact: compact)
              .fill(Palette.lavender)
            outline.stroke(Palette.ink, style: .init(lineWidth: inline ? 2 : 3.2, lineJoin: .round))
          }
          .frame(height: proxy.size.height + amount)
          .offset(y: -rise)
        }.allowsHitTesting(false)
      }
      .background(alignment: .top) {
        if inline { effects(frame, scale: 0.58).offset(y: -rise - 31) }
      }
      .overlay(alignment: .top) {
        if !inline { effects(frame, scale: 1) }
      }
    }
    .onChange(of: phase) { old, new in transition(from: old, to: new) }
    .onChange(of: enabled) { _, _ in motion.reset() }
    .onDisappear { motion.reset() }
  }

  private func effects(_ frame: InkFrame, scale: CGFloat) -> some View {
    ZStack {
      frame.layer(back: true, scale: scale)
      frame.layer(back: false, scale: scale)
    }
    .frame(height: 92).allowsHitTesting(false)
  }
}

/// Standalone draggable card. Use SakugaRefreshHeader for a native ScrollView.
public struct SakugaPullRefresh<Content: View>: View {
  private let refresh: () async -> Void
  private let content: Content
  @GestureState private var distance: CGFloat = 0
  @State private var busy = false
  public init(onRefresh: @escaping () async -> Void, @ViewBuilder content: () -> Content) {
    refresh = onRefresh
    self.content = content()
  }

  public var body: some View {
    SakugaRefreshHeader(phase: busy ? .refreshing : distance > 0 ? .pulling(distance) : .idle) {
      HStack {
        Text(busy ? "Refreshing…" : distance >= 58 ? "Release to snap!" : "Pull to refresh")
        Spacer()
        Image(systemName: "arrow.clockwise").rotationEffect(.degrees(distance * 5))
      }.padding(.horizontal, 16)
    } content: {
      content.padding(16).frame(minHeight: 104)
    }
    .font(.system(size: 15, weight: .bold)).contentShape(Rectangle())
    .gesture(DragGesture().updating($distance) { value, state, _ in
      if !busy { state = min(118, max(0, value.translation.height)) }
    }.onEnded { value in
      if !busy && value.translation.height >= 56 { busy = true }
    })
    .accessibilityAction(named: "Refresh") { busy = true }
    .task(id: busy) {
      if busy {
        await refresh()
        busy = false
      }
    }
  }
}

/// A single clockwise outline keeps the liquid neck free of interior strokes.
private struct LiquidCard: Shape {
  let stretch: CGFloat
  let recoil: CGFloat
  let shade: Bool
  let separated: Bool
  let compact: Bool
  func path(in rect: CGRect) -> Path {
    let t = min(1, max(0, stretch / 84))
    let neck = 46 - 33.5 * pow(t, 1.18)
    let top: CGFloat = compact ? 26 : 46
    let bottom = top + (compact ? 4 : 12) + stretch
    let r1: CGFloat = compact ? 9 : 14
    let r2: CGFloat = compact ? 7 : 16
    let mid = top + (bottom - top) * 0.51
    let q = (bottom - top) / 4
    let cx = rect.midX
    let w = rect.width
    let h = rect.height
    var p = Path()
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
    func line(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: pt(x, y)) }
    func corner(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat) {
      p.addQuadCurve(to: pt(a, b), control: pt(x, y))
    }
    if separated || stretch <= 2 {
      guard !shade else { return p }
      func card(_ y: CGFloat, _ end: CGFloat, _ r: CGFloat, _ upper: CGFloat, _ lower: CGFloat) {
        p.move(to: pt(r, y))
        corner(cx, y - upper, w - r, y)
        corner(w, y, w, y + r)
        line(w, end - r)
        corner(w, end, w - r, end)
        corner(cx, end + lower, r, end)
        corner(0, end, 0, end - r)
        line(0, y + r)
        corner(0, y, r, y)
        p.closeSubpath()
      }
      card(0, top, r1, 0, recoil * 0.7)
      card(bottom, h, r2, recoil, 0)
      return p
    }
    let u = 100 - 12 * t
    let v = 96 - 12 * t
    if shade {
      p.move(to: pt(cx + u, top))
    } else {
      p.move(to: pt(r1, 0))
      line(w - r1, 0)
      corner(w, 0, w, r1)
      line(w, top - r1)
      corner(w, top, w - r1, top)
      line(cx + u, top)
    }
    p.addCurve(
      to: pt(cx + neck, mid), control1: pt(cx + u * 0.44, top), control2: pt(cx + neck, mid - q))
    p.addCurve(
      to: pt(cx + v, bottom), control1: pt(cx + neck, mid + q), control2: pt(cx + v * 0.44, bottom))
    if shade {
      let band = min(9.5, neck * 0.42 + 3)
      p.addCurve(to: pt(cx + neck - band, mid),
        control1: pt(cx + v * 0.44 - band * 0.5, bottom),
        control2: pt(cx + neck - band, mid + q * 0.92))
      p.addCurve(to: pt(cx + u, top), control1: pt(cx + neck - band, mid - q * 0.92),
        control2: pt(cx + u * 0.44 - band * 0.5, top))
      p.closeSubpath()
      return p
    }
    line(w - r2, bottom)
    corner(w, bottom, w, bottom + r2)
    line(w, h - r2)
    corner(w, h, w - r2, h)
    line(r2, h)
    corner(0, h, 0, h - r2)
    line(0, bottom + r2)
    corner(0, bottom, r2, bottom)
    line(cx - v, bottom)
    p.addCurve(
      to: pt(cx - neck, mid), control1: pt(cx - v * 0.44, bottom), control2: pt(cx - neck, mid + q))
    p.addCurve(
      to: pt(cx - u, top), control1: pt(cx - neck, mid - q), control2: pt(cx - u * 0.44, top))
    line(r1, top)
    corner(0, top, 0, top - r1)
    line(0, r1)
    corner(0, 0, r1, 0)
    p.closeSubpath()
    return p
  }
}
