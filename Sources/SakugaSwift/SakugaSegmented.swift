import SakugaInk
import SwiftUI

/// A single selection with the original pointed launch, stepped shadows and skid.
/// Pass distinct titles. The inline layout uses the available width and shorter travel.
public struct SakugaSegmented: View {
  public enum Style: Sendable { case regular, inline }

  private let items: [String]
  private let images: [String: String]
  private let style: Style
  private let animated: Bool
  @Binding private var selection: String
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @Environment(\.dynamicTypeSize) private var type
  @Environment(\.layoutDirection) private var direction
  @ScaledMetric(relativeTo: .subheadline) private var fontSize: CGFloat = 13.5
  @Namespace private var space
  @State private var cells: [String: CGRect] = [:]
  @State private var width: CGFloat = 0
  @State private var motion = InkMotion()
  @State private var origin: String?

  public init(
    _ items: [String], selection: Binding<String>, systemImages: [String: String] = [:],
    style: Style = .regular, animated: Bool = true
  ) {
    self.items = items
    _selection = selection
    images = systemImages
    self.style = style
    self.animated = animated
  }

  private var inline: Bool { style == .inline }
  private var active: Bool { animated && !reduced && phase == .active && !type.isAccessibilitySize }
  private var barHeight: CGFloat { max(inline ? 44 : 45, ceil(fontSize * 1.3) + 24) }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: !active || !motion.running)) { _ in
      let frame = active && motion.running ? motion.snapshot(segmented: true) : InkFrame([])
      let moving = frame.data.count > 1
      HStack(spacing: 4) {
        ForEach(items, id: \.self) { item in
          let selected = selection == item
          // During launch the previous cell still owns the dark background.
          let white = frame.launching ? item == origin : selected && !frame.dashing
          Button {
            selection = item
          } label: {
            HStack(spacing: 6) {
              if let symbol = images[item] {
                Image(systemName: symbol).accessibilityHidden(true)
              }
              Text(item).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(size: fontSize, weight: .heavy))
            .foregroundStyle(white ? Palette.paper : Palette.ink)
            .padding(.horizontal, inline ? 6 : 14)
            .padding(.vertical, 6)
            .frame(minWidth: 44, maxWidth: inline ? .infinity : nil, minHeight: barHeight)
            .background {
              if selected && !moving {
                Capsule().fill(Palette.ink).padding(.vertical, inline ? 7 : 8)
              }
            }
            .contentShape(Rectangle())
          }
          .accessibilityLabel(item)
          .accessibilityAddTraits(selected ? .isSelected : [])
          .onGeometryChange(for: CGRect.self) { [space] in $0.frame(in: .named(space)) } action: { rect in
            if cells[item] != rect {
              cells[item] = rect
              if motion.running { motion.reset() }
            }
          }
        }
      }
      .buttonStyle(.plain)
      .padding(.horizontal, inline ? 7 : 8)
      .coordinateSpace(name: space)
      .background { frame.layer(back: true, scale: 1) }
      .background(Capsule().fill(Palette.paper))
      .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: inline ? 2.5 : 3.2).allowsHitTesting(false))
      .background(Capsule().fill(Palette.lavender).offset(x: inline ? 3 : 5, y: inline ? 4 : 6))
      .overlay { frame.layer(back: false, scale: 1) }
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
    .onChange(of: selection) { previous, next in
      motion.reset()
      guard active, width > 0, items.contains(previous), items.contains(next),
            let from = cells[previous], let to = cells[next],
            abs(from.height - barHeight) < 0.5, abs(to.height - barHeight) < 0.5 else { return }
      origin = previous
      motion.play("segment", from.midX - width / 2, to.midX - width / 2,
                  from.width, to.width, label: inline ? "inline" : "")
    }
    .onChange(of: items) { _, new in
      motion.reset()
      cells = cells.filter { new.contains($0.key) }
    }
    .onChange(of: active) { _, _ in motion.reset() }
    .onChange(of: direction) { _, _ in motion.reset() }
    .onDisappear { motion.reset() }
    .transaction { $0.animation = nil }
  }
}
