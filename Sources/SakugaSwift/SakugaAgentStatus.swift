import SakugaInk
import SwiftUI

/// A status driven by the host's actual work. The label can use product terminology
/// independently of the artwork. Inline styling keeps bursts close to the pill.
public struct SakugaAgentStatus: View {
  public enum State: String, CaseIterable, Sendable {
    case idle = "Ready"
    case thinking = "Thinking..."
    case tool = "Running tool"
    case streaming = "Writing..."
    case done = "Done"

    var cue: String {
      switch self {
      case .idle: "idle"
      case .thinking: "thinking"
      case .tool: "tool"
      case .streaming: "streaming"
      case .done: "done"
      }
    }
  }

  private let state: State
  private let label: String
  private let inline: Bool
  private let animated: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var scene
  @Environment(\.dynamicTypeSize) private var type
  @ScaledMetric(relativeTo: .subheadline) private var inlineSize: CGFloat = 14
  @ScaledMetric(relativeTo: .headline) private var regularSize: CGFloat = 18
  @State private var motion = InkMotion()
  @State private var width: CGFloat = 0
  @State private var visible = false

  public init(_ state: State, label: String? = nil, inline: Bool = false, animated: Bool = true) {
    self.state = state
    self.label = label ?? state.rawValue
    self.inline = inline
    self.animated = animated
  }

  private var artScale: CGFloat { inline ? 0.32 : 1 }

  private var active: State? {
    guard visible, width > 0, scene == .active, animated, !reduced, !type.isAccessibilitySize
    else { return nil }
    return state
  }

  public var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 60.0, paused: active == nil || !motion.running)) { _ in
      let frame = active != nil && motion.running ? motion.snapshot(agent: true) : InkFrame([])
      let strength: CGFloat = inline ? 0.42 : 1
      let sample = frame.status
      face
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .scaleEffect(x: 1 + ((sample?.x ?? 1) - 1) * strength,
                     y: 1 + ((sample?.y ?? 1) - 1) * strength)
        .rotationEffect(.degrees((sample?.angle ?? 0) * strength))
        .background {
          frame.layer(back: true, scale: artScale)
          if inline { frame.layer(back: false, scale: artScale) }
        }
        .overlay {
          if !inline { frame.layer(back: false, scale: artScale) }
        }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(label))
    .onAppear { visible = true }
    .onDisappear { visible = false; motion.reset() }
    .onChange(of: active) { _, next in
      guard let next else { motion.reset(); return }
      if next != .idle || motion.running {
        motion.play("agent", width, artScale, label: next.cue)
      }
    }
  }

  private var face: some View {
    HStack(spacing: inline ? 7 : 10) {
      if state != .streaming {
        icon.frame(width: 20, height: 20)
          .scaleEffect(inline ? 0.78 : 1)
          .frame(width: inline ? 16 : 20)
      }
      Text(label)
        .font(.system(size: inline ? inlineSize : regularSize, weight: .heavy))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .foregroundStyle(Palette.ink)
    .padding(.horizontal, inline ? 14 : 27)
    .padding(.vertical, inline ? 6 : 10)
    .frame(minWidth: inline ? 148 : 176, minHeight: inline ? 34 : 54)
    .background {
      Capsule().fill(Palette.lavender).offset(x: inline ? 3 : 5, y: inline ? 3.5 : 6)
      Capsule().fill(.white)
      Capsule().strokeBorder(Palette.ink, lineWidth: inline ? 2 : 3.2)
    }
  }

  @ViewBuilder private var icon: some View {
    switch state {
    case .idle:
      Circle().strokeBorder(Palette.ink, lineWidth: 2.8).frame(width: 16, height: 16)
    case .thinking:
      Circle().fill(Palette.violet).frame(width: 15, height: 15)
    case .tool:
      RoundedRectangle(cornerRadius: 4).fill(Palette.accent).frame(width: 15, height: 15)
    case .streaming: EmptyView()
    case .done:
      Path { path in
        path.move(to: CGPoint(x: 3, y: 8.5))
        path.addLine(to: CGPoint(x: 8.5, y: 14))
        path.addLine(to: CGPoint(x: 19, y: 3))
      }
      .stroke(Palette.accent, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
      .frame(width: 22, height: 17)
    }
  }
}
