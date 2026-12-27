import SwiftUI

/// Keep a stationary activation surface separate from the animated label.
#if os(iOS)
struct InkTarget: UIViewRepresentable {
  let title: String
  let current: String
  let enabled: Bool
  let perform: () -> Void

  final class Control: UIButton {
    var press: (() -> Void)?
    @objc func activate() { press?() }
  }

  func makeUIView(context: Context) -> Control {
    let button = Control(frame: .zero)
    button.addTarget(button, action: #selector(Control.activate), for: .primaryActionTriggered)
    return button
  }

  func updateUIView(_ button: Control, context: Context) {
    button.isEnabled = enabled
    button.accessibilityTraits = enabled ? .button : [.button, .notEnabled]
    button.accessibilityLabel = title
    button.accessibilityValue = current
    button.press = perform
  }
}
#endif
