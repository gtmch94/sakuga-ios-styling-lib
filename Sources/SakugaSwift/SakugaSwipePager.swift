import SakugaInk
import SwiftUI

/// A host-controlled deck. A positive step requests the next page. Pass an
/// immutable item including any revealed state so the outgoing face survives.
public struct SakugaSwipePager<Item: Equatable, Face: View>: View {
  private struct Page: Equatable {
    let index: Int
    let item: Item
  }
  private let page: Page
  private let canGoBack: Bool
  private let canGoForward: Bool
  private let inline: Bool
  private let animated: Bool
  private let tap: (() -> Void)?
  private let step: (Int) -> Void
  private let face: (Item) -> Face
  private let behind: [Item]
  @Environment(\.layoutDirection) private var direction
  @Environment(\.scenePhase) private var scene
  @Environment(\.isEnabled) private var enabled
  @Environment(\.sakugaReducedMotion) private var reduced
  @State private var motion = InkMotion()
  @State private var departing: Item?
  @State private var measured = CGSize.zero
  @State private var oldSize = CGSize.zero
  @State private var drag: CGFloat = 0
  @State private var stretch: CGFloat = 1
  @GestureState private var tracking = false
  @State private var horizontal: Bool?
  @State private var dragging = false
  @State private var release: CGFloat = 0

  public init(item: Item, position: Int, canGoBack: Bool, canGoForward: Bool,
              behind: [Item] = [], inline: Bool = true, animated: Bool = true,
              onTap: (() -> Void)? = nil, onStep: @escaping (Int) -> Void,
              @ViewBuilder face: @escaping (Item) -> Face) {
    self.page = Page(index: position, item: item)
    self.canGoBack = canGoBack
    self.canGoForward = canGoForward
    self.inline = inline
    self.animated = animated
    self.tap = onTap
    self.step = onStep
    self.face = face
    self.behind = Array(behind.prefix(2))
  }

  private var animate: Bool { !reduced && animated && scene == .active && enabled }
  private var sign: Int { direction == .rightToLeft ? -1 : 1 }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !animate || !motion.running)) { _ in
      let frame = animate && motion.running ? motion.snapshot(deck: true) : InkFrame([])
      let flight = frame.flight
      let x = dragging ? drag : flight?.x ?? 0
      face(page.item)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in measured = size }
        .scaleEffect(x: dragging ? stretch : flight?.sx ?? 1,
                     y: dragging ? 1 / sqrt(stretch) : flight?.sy ?? 1)
        .rotationEffect(.degrees(max(-15, min(15, x * 0.09))))
        .offset(x: x)
        .background {
          ZStack {
            frame.layer(back: true, scale: 1)
            ForEach(behind.indices.reversed(), id: \.self) { i in
              face(behind[i])
                .frame(width: measured.width, height: measured.height)
                .scaleEffect(1 - CGFloat(i + 1) * 0.04)
                .offset(y: CGFloat(i + 1) * 7)
                .opacity(i == 0 ? 1 : 0.95)
            }
          }.allowsHitTesting(false).accessibilityHidden(true)
        }
        .overlay {
          ZStack {
            if let f = flight, f.direction != 0, let departing {
              outgoing(departing, f)
            }
            frame.layer(back: false, scale: 1)
          }.allowsHitTesting(false).accessibilityHidden(true)
        }
    }
    .contentShape(Rectangle())
    // One gesture owns the tap slop. A short cancelled swipe cannot also reveal.
    .simultaneousGesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
      .updating($tracking) { _, active, _ in active = true }
      .onChanged { v in
        guard horizontal != nil || hypot(v.translation.width, v.translation.height) >= 10 else { return }
        if horizontal == nil { horizontal = abs(v.translation.width) > 1.2 * abs(v.translation.height) }
        if horizontal == true { move(v.translation.width, v.velocity.width) }
      }.onEnded { v in
        if enabled && horizontal == nil && hypot(v.translation.width, v.translation.height) < 10 { tap?() }
        if dragging { finish(v.translation.width, v.velocity.width, false) }
        horizontal = nil
      })
    .onChange(of: tracking) { _, active in
      if !active {
        if dragging { finish(drag, 0, true) }
        horizontal = nil
      }
    }
    .onChange(of: page) { old, new in
      guard animate, old.index != new.index else { reset(); return }
      let side = new.index > old.index ? -sign : sign
      departing = old.item
      oldSize = measured
      motion.play("swipe", release, min(240, measured.height), Double(side), measured.width,
                  label: inline ? "inline" : "")
      release = 0
    }
    .onChange(of: animate) { _, _ in reset() }
    .onChange(of: direction) { _, _ in reset() }
    .onDisappear { reset() }
  }

  private func outgoing(_ item: Item, _ f: InkFrame.Flight) -> some View {
    let p = f.travel
    let d = f.direction
    let shear = tan(-d * 14 * p * .pi / 180)
    let distance = max(165, oldSize.width * 165 / 210)
    return face(item)
      .frame(width: oldSize.width, height: oldSize.height)
      .scaleEffect(x: (1.18 + p * 0.22) * f.shrink, y: max(0.05, (0.92 - p * 0.34) * f.shrink))
      .transformEffect(CGAffineTransform(a: 1, b: 0, c: shear, d: 1, tx: -shear * oldSize.height / 2, ty: 0))
      .rotationEffect(.degrees(d * (6 + p * 8)))
      .offset(x: f.start + d * p * distance, y: -sin(p * .pi) * 14)
  }

  private func permitted(_ delta: Int) -> Bool { delta > 0 ? canGoForward : canGoBack }

  private func move(_ dx: CGFloat, _ speed: CGFloat) {
    guard enabled else { return }
    if !dragging { reset(); dragging = true }
    guard animate else { return }
    let valid = permitted(dx < 0 ? sign : -sign)
    drag = valid ? dx : min(26, max(-26, dx * 0.2))
    stretch = 1 + min(0.24, abs(speed) * 0.00012)
    if valid && abs(speed) > 540 {
      motion.play("swipe", drag, 0, speed, measured.width, label: "trail")
    }
  }

  private func finish(_ dx: CGFloat, _ speed: CGFloat, _ cancelled: Bool) {
    let delta = dx < 0 ? sign : -sign
    let start = drag
    dragging = false
    drag = 0
    stretch = 1
    let threshold = min(84, max(58, measured.width * 0.21))
    if enabled && !cancelled && permitted(delta) &&
        (abs(dx) > threshold || (abs(speed) > 780 && speed * dx > 0)) {
      release = start
      step(delta)
    } else if animate && start != 0 {
      motion.play("swipe", start, measured.height, 0, measured.width, label: "return")
    }
  }

  private func reset() {
    motion.reset()
    departing = nil
    drag = 0
    release = 0
    stretch = 1
    dragging = false
  }
}

/// The gallery cycles forward on either flick. A change to the signed flick
/// counter requests the corresponding physical direction for paired previews.
public struct SakugaSwipeDeck: View {
  private let cards: [String]
  private let notes: [String]
  private let flick: Int
  private let onSwipe: (String, Bool) -> Void
  @State private var index = 0
  @State private var position = 0

  public init(_ cards: [String], notes: [String] = [], flick: Int = 0,
              onSwipe: @escaping (String, Bool) -> Void) {
    self.cards = cards
    self.notes = notes
    self.flick = flick
    self.onSwipe = onSwipe
  }

  public var body: some View {
    if !cards.isEmpty {
      let top = index % cards.count
      let stack = (1..<min(3, cards.count)).map { (top + $0) % cards.count }
      SakugaSwipePager(item: top, position: position, canGoBack: true, canGoForward: true,
                       behind: stack, inline: false, onStep: advance) { n in
        VStack(spacing: 6) {
          Text(String(format: "Card %02d", n + 1)).font(.system(size: 22, weight: .black))
          Text(cards.indices.contains(n) ? cards[n] : "")
            .font(.system(size: 11.5, weight: .heavy))
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Palette.lavender, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2))
          Text(notes.indices.contains(n) ? notes[n] : "Drag or flick left / right")
            .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(red: 126/255, green: 121/255, blue: 168/255))
            .padding(.top, 4)
        }
        .multilineTextAlignment(.center).foregroundStyle(Palette.ink)
        .padding(.horizontal, 18).frame(width: 210, height: 158)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Palette.ink, lineWidth: 3.2))
        .background(RoundedRectangle(cornerRadius: 18).fill(Palette.lavender).offset(x: 5, y: 6))
      }
      .environment(\.layoutDirection, .leftToRight)
      .onChange(of: flick) { old, new in advance(new > old ? -1 : 1) }
      .accessibilityAction(named: "Flick left") { advance(1) }
      .accessibilityAction(named: "Flick right") { advance(-1) }
    }
  }

  private func advance(_ delta: Int) {
    guard !cards.isEmpty else { return }
    let previous = cards[index % cards.count]
    index = (index + 1) % cards.count
    position += delta
    onSwipe(previous, delta < 0)
  }
}
