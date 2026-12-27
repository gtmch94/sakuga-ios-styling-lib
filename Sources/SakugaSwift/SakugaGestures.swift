import SwiftUI

public struct SakugaSortable: View {
  @State private var motion = InkMotion()
  @Binding var items: [String]
  @State private var active: Int?
  @State private var dy: CGFloat = 0
  private var slot: Int {
    min(items.count - 1, max(0, (active ?? 0) + Int((dy / 58).rounded())))
  }
  private func shift(_ i: Int) -> CGFloat {
    guard let active else { return 0 }
    if active == i { return dy }
    if active < i && i <= slot { return -58 }
    if i < active && i >= slot { return 58 }
    return 0
  }
  public init(items: Binding<[String]>) { _items = items }
  public var body: some View {
    VStack(spacing: 10) {
      ForEach(items.indices, id: \.self) { i in
        HStack {
          Image(systemName: "line.3.horizontal")
          Text(items[i])
          Spacer()
        }.padding(.horizontal, 14).frame(width: 224, height: 48).inkCard(12, shadow: 4)
          .scaleEffect(active == i ? 1.05 : 1)
          .rotation3DEffect(.degrees(active == i ? 12 : 0), axis: (x: 1, y: 0, z: 0))
          .rotationEffect(.degrees(active == i ? -4 : 0))
          .offset(y: shift(i))
          .animation(
            active == i ? nil : .interpolatingSpring(stiffness: 480, damping: 22), value: slot
          ).zIndex(
            active == i ? 1 : 0
          )
          .gesture(
            DragGesture(coordinateSpace: .global).onChanged {
              if active == nil {
                motion.play("lift", 0, Double(i) * 58 - Double(items.count - 1) * 29)
              }
              active = i
              dy = $0.translation.height
            }.onEnded { g in
              let target = min(
                items.count - 1, max(0, i + Int((g.translation.height / 58).rounded())))
              motion.play(
                "lock", 0, Double(target) * 58 - Double(items.count - 1) * 29, 0,
                -Double(target) * 58)
              withAnimation(.bouncy) {
                active = nil
                dy = 0
                if items.indices.contains(i) {
                  let item = items.remove(at: i)
                  items.insert(item, at: target)
                }
              }
            })
      }
    }.overlay(alignment: .top) {
      if active != nil {
        HStack {
          Image(systemName: "chevron.right")
          Spacer()
          Image(systemName: "chevron.left")
        }.font(.title.bold()).foregroundStyle(Palette.accent).frame(width: 286, height: 48).offset(
          y: CGFloat(slot) * 58
        ).animation(.snappy, value: slot).allowsHitTesting(false)
      }
    }.inkEffects(motion)
  }
}
