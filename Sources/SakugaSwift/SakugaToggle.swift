import SakugaInk
import ImageIO
import SwiftUI

/// A painted Sakuga switch. The full drawing includes headroom for the splash.
public struct SakugaToggle: View {
  private let title: String
  @Binding private var isOn: Bool
  private let animated: Bool
  @State private var flipID = 0

  public init(_ title: String, isOn: Binding<Bool>, animated: Bool = true) {
    self.title = title
    _isOn = isOn
    self.animated = animated
  }

  public var body: some View {
    Button {
      let previous = isOn
      isOn.toggle()
      if isOn != previous { flipID &+= 1 }
    } label: {
      VStack(spacing: 4) {
        SakugaToggleIndicator(isOn: isOn, flipID: flipID, animated: animated)
          .offset(y: 34.35)
          .frame(width: 150, height: 162.5)
        Text(title)
          .font(.system(size: 15, weight: .heavy, design: .rounded))
          .foregroundStyle(SakugaTheme.ink)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(isOn ? "On" : "Off")
  }
}

/// A compact switch with the artwork and label in separate slots. The touch
/// target stays at least 44 points tall, independent of the painted track.
public struct SakugaPillToggle: View {
  private let title: String
  private let systemImage: String?
  @Binding private var isOn: Bool
  private let trackWidth: CGFloat
  private let animated: Bool
  @ScaledMetric(relativeTo: .caption2) private var labelSize: CGFloat = 10
  @State private var flipID = 0

  public init(
    _ title: String, systemImage: String? = nil, isOn: Binding<Bool>,
    trackWidth: CGFloat = 30, animated: Bool = true
  ) {
    self.title = title
    self.systemImage = systemImage
    _isOn = isOn
    self.trackWidth = trackWidth
    self.animated = animated
  }

  public var body: some View {
    Button {
      let previous = isOn
      isOn.toggle()
      if isOn != previous { flipID &+= 1 }
    } label: {
      HStack(spacing: 4) {
        SakugaToggleIndicator(isOn: isOn, flipID: flipID, width: trackWidth, animated: animated)
          .padding(.horizontal, max(0, trackWidth) * 21 / 108)
        if let systemImage { Image(systemName: systemImage) }
        Text(title).fixedSize(horizontal: false, vertical: true)
      }
      .font(.system(size: labelSize, weight: .semibold))
      .foregroundStyle(SakugaTheme.ink)
      .padding(.leading, 1).padding(.trailing, 9).padding(.vertical, 4)
      .background(isOn ? SakugaTheme.lavender : SakugaTheme.paper, in: Capsule())
      .overlay(Capsule().strokeBorder(SakugaTheme.ink, lineWidth: 1))
      .frame(minWidth: 44, minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(isOn ? "On" : "Off")
  }
}

/// Noninteractive painted switch for custom labels. Change flipID with a user
/// action to play the drawing. Changes to isOn alone restore the endpoint.
public struct SakugaToggleIndicator: View {
  private let isOn: Bool
  private let flipID: Int
  private let width: CGFloat
  private let animated: Bool
  @Environment(\.sakugaReducedMotion) private var reduced
  @Environment(\.scenePhase) private var phase
  @Environment(\.layoutDirection) private var direction
  @State private var playback: Task<Void, Never>?
  @State private var frame: Int?

  public init(isOn: Bool, flipID: Int, width: CGFloat = 108, animated: Bool = true) {
    self.isOn = isOn
    self.flipID = flipID
    self.width = max(0, width)
    self.animated = animated
  }

  private struct Input: Equatable {
    var on: Bool
    var flip: Int
    var plays: Bool
  }

  public var body: some View {
    let input = Input(on: isOn, flip: flipID, plays: animated && !reduced && phase == .active)
    let index = input.plays ? frame ?? (isOn ? 42 : 0) : (isOn ? 42 : 0)
    let scale = width / 108
    Group {
      if let sheet = Self.sheet {
        // The 108 × 54 housing sits 34.35 pt below the 150 × 162.5 canvas center.
        Image(decorative: sheet[index], scale: 2)
          .resizable().interpolation(.high)
          .frame(width: 150 * scale, height: 162.5 * scale)
          .offset(y: -34.35 * scale)
          .frame(width: width, height: width / 2)
          .scaleEffect(x: direction == .rightToLeft ? -1 : 1, y: 1)
      } else {
        Capsule().fill(isOn ? SakugaTheme.violet : SakugaTheme.lavender)
          .overlay(alignment: isOn ? .trailing : .leading) {
            Circle().fill(.white).padding(width * 0.03)
          }
          .overlay(Capsule().strokeBorder(SakugaTheme.ink, lineWidth: width * 0.024))
          .frame(width: width, height: width / 2)
      }
    }
    .transaction { $0.animation = nil }
    .accessibilityHidden(true)
    .allowsHitTesting(false)
    .onChange(of: input) { old, new in
      stop()
      // A parent binding may write the value in its own animated transaction.
      // The explicit interaction starts the drawing even if that write arrived first.
      guard new.plays, new.flip != old.flip else { return }
      play(turningOn: new.on)
    }
    .onDisappear { stop() }
  }

  private func stop() {
    playback?.cancel()
    playback = nil
    frame = nil
  }

  private func play(turningOn: Bool) {
    let last = turningOn ? 42 : 11
    frame = turningOn ? 0 : 11
    let start = ContinuousClock.now
    playback = Task { @MainActor in
      // Match toggle.js's 34 ms cap. Keep normal wake-up jitter in the clock,
      // but don't race past the smear and splash after a stalled render.
      var previous = start
      var elapsed = Duration.zero
      for step in 1...last {
        let target = Duration.seconds(Double(step) / 30)
        let deadline = previous.advanced(by: target - elapsed)
        do {
          try await Task.sleep(until: deadline, clock: .continuous)
        } catch { return }
        guard !Task.isCancelled else { return }
        let now = ContinuousClock.now
        elapsed += min(previous.duration(to: now), .milliseconds(34))
        previous = now
        frame = turningOn ? step : 11 - step
      }
      frame = nil
      playback = nil
    }
  }

  private static let sheet: [CGImage]? = {
    guard let url = Bundle.module.url(forResource: "SakugaToggleFrames", withExtension: "png"),
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    var frames = [CGImage]()
    for index in 0...42 {
      let rect = CGRect(x: index % 8 * 300, y: index / 8 * 325, width: 300, height: 325)
      guard let frame = image.cropping(to: rect) else { return nil }
      frames.append(frame)
    }
    return frames
  }()
}
