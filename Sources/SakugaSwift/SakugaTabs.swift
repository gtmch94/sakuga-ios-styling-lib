import SwiftUI
import SakugaInk

public struct SakugaTabs: View {
  let items: [String]
  @Binding var selection: String
  let animated: Bool
  public init(_ items: [String], selection: Binding<String>, animated: Bool = true) {
    self.items = items
    _selection = selection
    self.animated = animated
  }

  public var body: some View {
    SakugaTabStrip(count: items.count, selected: items.firstIndex(of: selection) ?? 0,
                   animated: animated, onSelect: { selection = items[$0] }) { i, chosen in
      Text(items[i]).font(.system(size: 15, weight: chosen ? .heavy : .semibold))
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 16).frame(height: 38)
    }
  }
}

/// Raised tabs with measured labels. Give each label a flexible width to fill
/// the parent evenly, or let its content determine the tab width.
public struct SakugaTabStrip<Label: View>: View {
  let count: Int
  let selected: Int
  let animated: Bool
  let select: (Int) -> Void
  let label: (Int, Bool) -> Label
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var scene
  @Environment(\.layoutDirection) private var direction
  @Namespace private var space
  @State private var motion = InkMotion()
  @State private var frames: [Int: CGRect] = [:]
  @State private var width: CGFloat = 0

  public init(count: Int, selected: Int, animated: Bool = true, onSelect: @escaping (Int) -> Void,
              @ViewBuilder label: @escaping (Int, Bool) -> Label) {
    self.count = max(count, 0)
    self.selected = selected
    self.animated = animated
    select = onSelect
    self.label = label
  }

  private var active: Bool { animated && !reduced && scene == .active }

  public var body: some View {
    if count > 0 {
      HStack(spacing: 0) {
        ForEach(0..<count, id: \.self) { i in
          let chosen = i == selected
          Button {
            if !chosen { select(i) }
          } label: {
            label(i, chosen)
              .offset(y: chosen ? -5 : 0)
              .animation(active ? .timingCurve(0.3, 1.6, 0.5, 1, duration: 0.18) : nil, value: chosen)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(chosen ? .isSelected : [])
          .onGeometryChange(for: CGRect.self) { [space] proxy in
            proxy.frame(in: .named(space))
          } action: { frames[i] = $0 }
        }
      }
      .foregroundStyle(Palette.ink)
      .coordinateSpace(name: space)
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
      .background {
        TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !active || !motion.running)) { _ in
          let frame = active && motion.running ? motion.snapshot(tabs: true) : InkFrame([])
          ZStack {
            RoundedRectangle(cornerRadius: 11).fill(Palette.lavender).offset(x: 6, y: 7)
            RoundedRectangle(cornerRadius: 11).fill(.white)
              .overlay(RoundedRectangle(cornerRadius: 11).stroke(Palette.ink, lineWidth: 3.2))
            Canvas { context, bounds in
              // Canvas clips at its bounds. Allow the raised lip, stroke and
              // spring overshoot to travel beyond the row's layout rectangle.
              let size = CGSize(width: bounds.width - 144, height: bounds.height - 30)
              context.translateBy(x: 72, y: 30)
              for i in 1..<count where i != selected && i != selected + 1 {
                guard let rect = frames[i] else { continue }
                let x = direction == .leftToRight ? rect.minX : rect.maxX
                context.fill(Path(CGRect(x: x - 1, y: 0, width: 2.4, height: size.height)), with: .color(Palette.ink))
              }
              guard let target = frames[selected] else { return }
              let x = frame.tab.map { $0.left + size.width / 2 } ?? target.minX
              let w = frame.tab?.width ?? target.width
              let top = -10 + (frame.tab?.lift ?? 0)
              let r = min(12, w / 2)
              var path = Path()
              path.move(to: CGPoint(x: x, y: size.height))
              path.addLine(to: CGPoint(x: x, y: top + r))
              path.addQuadCurve(to: CGPoint(x: x+r, y: top), control: CGPoint(x: x, y: top))
              path.addLine(to: CGPoint(x: x+w-r, y: top))
              path.addQuadCurve(to: CGPoint(x: x+w, y: top+r), control: CGPoint(x: x+w, y: top))
              path.addLine(to: CGPoint(x: x+w, y: size.height))
              context.fill(path, with: .color(.white))
              context.stroke(path, with: .color(Palette.ink), lineWidth: 3.2)
            }
            .padding(.top, -30).padding(.horizontal, -72)
            frame.layer(back: false, scale: 1)
          }.allowsHitTesting(false).accessibilityHidden(true)
        }
      }
      .padding(.top, 10).padding(2)
      .onChange(of: selected) { old, new in
        guard active, let from = frames[old], let to = frames[new], width > 0 else { motion.reset(); return }
        motion.play("tabs", from.minX - width / 2, to.minX - width / 2, from.width, to.width,
                    label: String(Double(to.height)))
      }
      .onChange(of: active) { _, _ in motion.reset() }
      .onChange(of: width) { old, new in if abs(new - old) > 6 { motion.reset() } }
      .onChange(of: count) { _, _ in motion.reset() }
      .onChange(of: direction) { _, _ in motion.reset() }
      .onDisappear { motion.reset() }
    }
  }
}
