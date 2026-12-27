import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
  import UIKit
#else
  import AppKit
#endif

public struct SakugaHoldButton: View {
  @State private var motion = InkMotion()
  let title: String
  let action: () -> Void
  @State private var held = false
  @State private var charge = 0
  @State private var done = false
  public init(_ title: String, action: @escaping () -> Void) {
    self.title = title
    self.action = action
  }
  public var body: some View {
    Text(done ? "✓ Done" : title).frame(width: 196, height: 54)
      .background(alignment: .leading) {
        Rectangle().fill(Palette.lavender).frame(width: held || done ? 196 : 0).animation(
          .linear(duration: held ? 0.95 : 0.15), value: held)
      }
      .clipShape(RoundedRectangle(cornerRadius: 16)).inkCard(16)
      .onLongPressGesture(
        minimumDuration: 0.95,
        perform: {
          done = true
          motion.play("deploy")
          action()
        },
        onPressingChanged: {
          if $0 { done = false }
          held = $0
        }
      )
      .scaleEffect(x: charge >= 7 ? 1.06 : 1, y: charge >= 7 ? 0.79 : 1)
      .rotationEffect(.degrees(charge > 3 ? (charge % 2 == 0 ? -1.8 : 1.8) : 0))
      .inkStamp(done).inkEffects(motion)
      .task(id: held && !motion.reduced) {
        charge = 0
        guard held && !motion.reduced else { return }
        for i in 1...10 {
          guard !Task.isCancelled && !done else { return }
          charge = i
          motion.play("charge", 0, 0, Double(i))
          try? await Task.sleep(for: .milliseconds(94))
        }
      }
      .accessibilityAddTraits(.isButton).accessibilityAction {
        done = true
        action()
      }
  }
}

public struct SakugaCopy: View {
  @State private var motion = InkMotion()
  let value: String
  @State private var copied = false
  @State private var copies = 0
  @State private var flash = false
  public init(_ value: String) { self.value = value }
  public var body: some View {
    Button {
      #if os(iOS)
        UIPasteboard.general.string = value
      #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
      #endif
      copies += 1
      motion.play("copy")
    } label: {
      HStack {
        Text(value).font(.system(.body, design: .monospaced)).lineLimit(1)
        Spacer()
        Image(systemName: copied ? "checkmark" : "doc.on.doc").foregroundStyle(
          copied ? Palette.accent : Palette.ink
        ).symbolEffect(.bounce, value: copied).symbolEffectsRemoved(motion.reduced)
      }.padding(.horizontal, 16).frame(width: 248, height: 52).inkCard(26)
    }.buttonStyle(.plain).overlay {
      if flash && !motion.reduced { Capsule().fill(Palette.ink).allowsHitTesting(false) }
    }
    .overlay(alignment: .topTrailing) {
      if copied {
        Text("Copied!").font(.caption.bold()).padding(8).inkCard(12, shadow: 3).offset(y: -45)
          .transition(.scale)
      }
    }
    .inkStamp(copies).inkEffects(motion).task(id: copies) {
      guard copies > 0 else { return }
      copied = false
      flash = false
      do {
        if !motion.reduced {
          try await Task.sleep(for: .milliseconds(95))
          flash = true
          try await Task.sleep(for: .milliseconds(95))
          flash = false
        }
        withAnimation(.bouncy) { copied = true }
        try await Task.sleep(for: .seconds(2.2))
        withAnimation { copied = false }
      } catch {}
    }
  }
}
public struct SakugaSelect: View {
  let items: [String]
  @Binding var selection: String
  @State private var open = false
  public init(_ items: [String], selection: Binding<String>) {
    self.items = items
    _selection = selection
  }
  public var body: some View {
    MenuSurface(title: selection.isEmpty ? "Select" : selection, open: $open, scroll: false) {
      ForEach(Array(items.enumerated()), id: \.offset) { i, item in
        Button {
          selection = item
          open = false
        } label: {
          HStack {
            Text(item)
            Spacer()
            if selection == item { Image(systemName: "checkmark").foregroundStyle(Palette.accent) }
          }
        }.offset(y: open ? 0 : -18).opacity(open ? 1 : 0)
          .animation(
            .spring(duration: 0.24, bounce: 0.34).delay(open ? 0.14 + Double(i) * 0.042 : 0),
            value: open)
      }
    }
  }
}
public struct SakugaPopover<Content: View>: View {
  let title: String
  @Binding var open: Bool
  let content: Content
  public init(_ title: String, open: Binding<Bool>, @ViewBuilder content: () -> Content) {
    self.title = title
    _open = open
    self.content = content()
  }
  public var body: some View { MenuSurface(title: title, open: $open, scroll: true) { content } }
}

private struct MenuSurface<Content: View>: View {
  let title: String
  @Binding var open: Bool
  let scroll: Bool
  @ViewBuilder var content: () -> Content
  @State private var height: CGFloat = 120
  @State private var motion = InkMotion()
  var body: some View {
    Button {
      open.toggle()
    } label: {
      HStack {
        Text(title)
        Spacer()
        Image(systemName: "chevron.down").rotationEffect(.degrees(open ? 180 : 0)).animation(
          .bouncy, value: open)
      }
      .padding(16).frame(width: 196).inkCard()
    }.accessibilityIdentifier("sakuga.menu.trigger").overlay(alignment: .top) {
      VStack(alignment: .leading, spacing: 16) { content() }.padding(17).frame(
        width: 196, alignment: .leading
      ).inkCard()
        .onGeometryChange(for: CGFloat.self) {
          $0.size.height
        } action: {
          height = $0
        }
        .mask(alignment: .top) {
          Rectangle().frame(height: open ? height + 10 : 0).animation(
            motion.reduced
              ? nil
              : open
                ? .timingCurve(0.33, 1, 0.67, 1, duration: 0.285).delay(scroll ? 0 : 0.14)
                : .easeInOut(duration: 0.21), value: open)
        }
        .allowsHitTesting(open).accessibilityHidden(!open).offset(y: 66)
    }.buttonStyle(.plain).inkEffects(motion).onChange(of: open) { _, show in
      motion.reset()
      motion.play(scroll ? (show ? "unroll" : "roll") : (show ? "select" : "clap"), 0, 39, height)
    }.zIndex(open ? 2 : 0)
  }
}
public struct SakugaTooltip: View {
  @State private var motion = InkMotion()
  let title: String
  let text: String
  @State private var open = false
  public init(_ title: String, text: String) {
    self.title = title
    self.text = text
  }
  public var body: some View {
    Button {
      open.toggle()
    } label: {
      Text(title).padding(16).inkCard()
    }.buttonStyle(.plain).overlay(alignment: .top) {
      if open {
        Text(text).padding(14).frame(minWidth: 120, maxWidth: 220).inkCard(12, shadow: 4)
          .fixedSize().offset(y: -68).transition(.scale(scale: 0.1, anchor: .bottom))
      }
    }.onHover { open = $0 }.animation(
      .interpolatingSpring(stiffness: 460, damping: 16), value: open
    ).inkEffects(motion)
      .onChange(of: open) { _, show in motion.play(show ? "tip" : "puff", 0, show ? 0 : -56) }
      .accessibilityHint(text)
  }
}
public struct SakugaDialog: View {
  @State private var motion = InkMotion()
  let title: String
  @State private var landed = false
  let message: String
  @Binding var open: Bool
  let confirm: () -> Void
  public init(
    _ title: String, message: String, open: Binding<Bool>, onConfirm: @escaping () -> Void
  ) {
    self.title = title
    self.message = message
    _open = open
    confirm = onConfirm
  }
  public var body: some View {
    ZStack {
      VStack(spacing: 18) {
        Text(title).font(.title3.bold())
        Text(message).font(.body)
        HStack {
          Button("Cancel") { open = false }.padding(12).inkCard(12, shadow: 3)
          Button("Confirm") {
            open = false
            confirm()
          }.padding(12).inkCard(12, fill: Palette.violet, shadow: 3)
        }
      }.buttonStyle(.plain).padding(22).frame(width: 280).inkCard()
        .rotation3DEffect(.degrees(landed || motion.reduced ? 0 : 56), axis: (x: 1, y: 0, z: 0))
        .offset(y: landed || motion.reduced ? 0 : -250)
        .opacity(open ? 1 : 0).inkStamp(landed, delay: 0.115)
    }.frame(height: open ? nil : 0).allowsHitTesting(open).accessibilityHidden(!open)
      .inkEffects(motion).onChange(of: open, initial: true) { old, new in
        if new {
          motion.play("dialog")
          withAnimation(.easeIn(duration: 0.145)) { landed = true }
        } else if old {
          landed = false
          motion.play("zip")
        }
      }
  }
}
public struct SakugaCommand: View {
  @State private var motion = InkMotion()
  let items: [String]
  let execute: (String) -> Void
  @State private var search = ""
  public init(_ items: [String], onExecute: @escaping (String) -> Void) {
    self.items = items
    execute = onExecute
  }
  public var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Image(systemName: "magnifyingglass")
        TextField("Search commands", text: $search).textFieldStyle(.plain)
      }
      Divider()
      ForEach(
        items.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }, id: \.self
      ) { item in
        Button {
          motion.play("execute", 0, Double(items.firstIndex(of: item) ?? 0) * 35 - 12)
          execute(item)
          search = ""
        } label: {
          HStack {
            Text(item)
            Spacer()
            Image(systemName: "return")
          }
        }
      }
    }.buttonStyle(.plain).padding(18).frame(maxWidth: 310).inkCard().inkEffects(motion)
      .onAppear { motion.play("command") }
  }
}
public struct SakugaToast: View {
  @State private var arrived = false
  @State private var motion = InkMotion()
  let message: String
  public init(_ message: String) { self.message = message }
  public var body: some View {
    HStack {
      Image(systemName: "checkmark").foregroundStyle(Palette.accent)
      Text(message)
    }.frame(width: 236, height: 56).inkCard().scaleEffect(
      x: arrived || motion.reduced ? 1 : 1.65, y: arrived || motion.reduced ? 1 : 0.54
    )
    .offset(x: arrived || motion.reduced ? 0 : -355).inkStamp(arrived, delay: 0.14)
    .inkEffects(motion).task {
      withAnimation(.easeOut(duration: 0.16)) { arrived = true }
      try? await Task.sleep(for: .milliseconds(150))
      if !Task.isCancelled { motion.play("toast") }
    }.transition(.asymmetric(insertion: .identity, removal: .scale))
  }
}
public struct SakugaNotifyStack: View {
  @State private var motion = InkMotion()
  @Binding var messages: [String]
  public init(messages: Binding<[String]>) { _messages = messages }
  @State private var ghost: Int?
  @State private var flight = 0
  public var body: some View {
    VStack(spacing: 6) {
      if messages.isEmpty {
        Text("All caught up").font(.subheadline.bold()).frame(width: 224, height: 44)
      }
      ForEach(Array(messages.enumerated()), id: \.offset) { i, message in
        HStack {
          Text(message).lineLimit(1)
          Spacer()
          Button {
            if messages.indices.contains(i) { messages.remove(at: i) }
          } label: {
            Image(systemName: "xmark")
          }.accessibilityLabel("Dismiss")
        }.font(.system(size: 14, weight: .heavy)).padding(.horizontal, 14).frame(
          width: 224, height: 44
        ).inkCard(12, shadow: 4)
          .opacity(ghost == i && !motion.reduced ? 0 : 1).inkStamp(ghost == i)
      }
    }.buttonStyle(.plain).inkEffects(motion)
      .onChange(of: messages) { old, new in
        ghost = nil
        flight += 1
        guard !motion.reduced else { return }
        if !new.isEmpty && new.count >= old.count {
          let target = new.first == old.first ? new.count - 1 : 0
          ghost = target
          motion.play(
            "incoming", 0, Double(target) * 50 - Double(new.count - 1) * 25, label: new[target])
        } else {
          for i in old.indices where !new.contains(old[i]) {
            let direction = new.isEmpty && i % 2 == 1 ? -118.0 : 124.0
            motion.play(
              "dismiss", 0, Double(i) * 50 - Double(old.count - 1) * 25, direction, label: old[i])
          }
        }
      }.task(id: flight) {
        guard ghost != nil else { return }
        try? await Task.sleep(for: .milliseconds(310))
        if !Task.isCancelled { ghost = nil }
      }
  }
}

public struct SakugaDropzone: View {
  @State private var motion = InkMotion()
  let onFile: (URL) -> Void
  @State private var choosing = false
  @State private var targeted = false
  @State private var error: String?
  public init(onFile: @escaping (URL) -> Void) { self.onFile = onFile }
  public var body: some View {
    Button {
      choosing = true
    } label: {
      VStack {
        Image(systemName: "tray.and.arrow.down").font(.title)
        Text(error ?? "Drop a file or browse")
      }.frame(width: 252, height: 140).inkCard(18, fill: targeted ? Palette.lavender : .white)
        .overlay(
          RoundedRectangle(cornerRadius: 12).inset(by: 10).stroke(
            Palette.violet, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
        )
        .rotation3DEffect(.degrees(targeted ? 26 : 0), axis: (x: 1, y: 0, z: 0)).animation(
          .bouncy, value: targeted)
    }.buttonStyle(.plain)
      .inkEffects(motion).onChange(of: targeted) { _, active in if active { motion.play("hover") } }
      .dropDestination(for: URL.self) { urls, _ in
        guard let file = urls.first else { return false }
        error = nil
        motion.play("drop")
        onFile(file)
        return true
      } isTargeted: {
        targeted = $0
      }
      .fileImporter(isPresented: $choosing, allowedContentTypes: [.item]) { result in
        do {
          error = nil
          let file = try result.get()
          motion.play("drop")
          onFile(file)
        } catch { self.error = error.localizedDescription }
      }
  }
}
