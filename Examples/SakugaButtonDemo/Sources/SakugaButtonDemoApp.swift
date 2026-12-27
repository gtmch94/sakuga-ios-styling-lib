import SakugaSwift
import SwiftUI

#if !CARD_PILOT
@main
struct SakugaButtonDemoApp: App {
  var body: some Scene { WindowGroup { Gallery().preferredColorScheme(.light) } }
}
#endif

struct Gallery: View {
  #if CARD_PILOT
  @Environment(\.dismiss) private var dismiss
  @Environment(\.sakugaReducedMotion) private var reduced
  #endif
  static let args = CommandLine.arguments
  @State private var component: SakugaComponent =
    Self.args.contains("--show-checkbox")
    ? .checkbox
    : Self.args.contains("--show-toggle")
      ? .toggle : SakugaComponent(rawValue: Self.args.last ?? "") ?? .button
  @State private var original = Self.args.contains("--original")
  @State private var list = false
  @State private var query = ""
  var body: some View {
    VStack(spacing: 16) {
      HStack {
        #if CARD_PILOT
        Button("Close") { dismiss() }.frame(minHeight: 44)
        #else
        Text("SAKUGA").font(.system(size: 23, weight: .black, design: .rounded).italic()).tracking(1)
        #endif
        Spacer()
        Button {
          list = true
        } label: {
          Label("All \(SakugaComponent.allCases.count)", systemImage: "square.grid.2x2.fill").font(.headline)
        }
      }.padding(.top, 10)
      Picker("Renderer", selection: $original) {
        Text("SwiftUI").tag(false)
        #if CARD_PILOT
        if !reduced { Text("Original web").tag(true) }
        #else
        Text("Original web").tag(true)
        #endif
      }.pickerStyle(.segmented)
      #if CARD_PILOT
      .onChange(of: reduced, initial: true) { _, off in if off { original = false } }
      #endif
      if Self.args.contains("--embedded") {
        SakugaOriginal(.button, label: "Confirm") { event, _ in
          if event == "click" { query = "Tapped" }
        }
        Text(query)
      } else if original {
        SakugaOriginal(component, demo: true).id(component).clipShape(
          RoundedRectangle(cornerRadius: 22))
      } else {
        NativeSample(component: component).id(component).frame(
          maxWidth: .infinity, maxHeight: .infinity
        ).background(.white, in: RoundedRectangle(cornerRadius: 22))
      }
      HStack {
        Button {
          move(-1)
        } label: {
          Image(systemName: "chevron.left").frame(width: 44, height: 44)
        }.accessibilityLabel("Previous")
        Spacer()
        Button {
          list = true
        } label: {
          VStack {
            Text(component.title).font(.headline)
            Text("\(index+1) / \(SakugaComponent.allCases.count)").font(.caption.bold()).foregroundStyle(.secondary)
          }
        }.accessibilityIdentifier("gallery.page")
        Spacer()
        Button {
          move(1)
        } label: {
          Image(systemName: "chevron.right").frame(width: 44, height: 44)
        }.accessibilityLabel("Next")
      }.font(.headline)
    }.padding(.horizontal, 16).foregroundStyle(SakugaTheme.ink).tint(SakugaTheme.ink).background(
      Color(red: 0.96, green: 0.95, blue: 1).ignoresSafeArea()
    )
    .sheet(isPresented: $list) {
      NavigationStack {
        List(
          SakugaComponent.allCases.filter {
            query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
          }
        ) { item in
          Button {
            component = item
            list = false
            query = ""
          } label: {
            HStack {
              Text(item.title)
              Spacer()
              if component == item { Image(systemName: "checkmark") }
            }
          }
        }.navigationTitle("Components").searchable(text: $query).toolbar {
          Button("Done") { list = false }
        }
      }
    }
  }
  var index: Int { SakugaComponent.allCases.firstIndex(of: component) ?? 0 }
  func move(_ delta: Int) {
    let all = SakugaComponent.allCases
    component = all[(index + delta + all.count) % all.count]
  }
}

private struct NativeSample: View {
  let component: SakugaComponent
  @State private var count = 0
  @State private var enabled = true
  @State private var open = false
  @State private var choice = "Home"
  @State private var quantity = 4
  @State private var volume = 30.0
  @State private var amount = 0.4
  @State private var text = ""
  @State private var result = ""
  @State private var rows = ["01 · Keyframes", "02 · In-betweens", "03 · Compositing"]
  @State private var messages = ["Build complete"]
  let items = ["Home", "Files", "Team"]
  var body: some View {
    VStack(spacing: 32) {

      controls

    }.multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity).overlay(
      alignment: .topLeading
    ) {
      Text(component.title).font(.custom("AvenirNext-HeavyItalic", size: 26)).padding(18)
        .allowsHitTesting(false)
    }.overlay(alignment: .bottom) {
      if !result.isEmpty {
        Text(result).font(.caption.bold()).lineLimit(2).padding(18).allowsHitTesting(false)
      }
    }
  }
  @ViewBuilder var controls: some View {
    switch component {
    case .button:
      SakugaButton("Confirm") {
        count += 1
        result = "BUTTON ACTIVATIONS · \(count)"
      }

    case .toggle: SakugaToggle("Enable effects", isOn: $enabled)
    case .checkbox: SakugaCheckbox("Accept the mission", isChecked: $open)
    case .radio:
      VStack(alignment: .leading, spacing: 16) {
        ForEach(items, id: \.self) { item in SakugaRadio(item, value: item, selection: $choice) }
      }
    case .slider: SakugaSlider("Volume", value: $volume, in: 0...100, unit: "%")
    case .input: SakugaInput("Type something", text: $text)
    case .otp: SakugaOTP(code: $text) { _ in result = "Code entered" }
    case .composer: SakugaComposer(text: $text) { result = "Sent · " + $0 }
    case .copy: SakugaCopy("npm i sakuga-vfx")
    case .stepper: SakugaStepper(value: $quantity)
    case .rating: SakugaRating(value: $count)
    case .starRating: SakugaStarRating(value: $count)
    case .progress:
      SakugaProgress(value: amount)
      Slider(value: $amount).frame(width: 200)
    case .dial:
      SakugaDial(value: $amount)
      HStack(spacing: 8) {
        ForEach(["Calm", "Turbo", "Overdrive"], id: \.self) { preset in
          Button(preset) { amount = preset == "Calm" ? 0.4 : preset == "Turbo" ? 1.8 : 2 }
            .font(.caption.bold()).padding(8).overlay(
              RoundedRectangle(cornerRadius: 9).stroke(
                preset == "Overdrive" ? SakugaTheme.accent : SakugaTheme.ink, lineWidth: 2))
        }
      }
    case .holdButton:
      SakugaHoldButton("Hold to confirm") {
        count += 1
        result = "Confirmed · \(count)"
      }
    case .tabs:
      SakugaTabs(items, selection: $choice)
      Text(choice)
    case .segmented: SakugaSegmented(items, selection: $choice)
    case .select: SakugaSelect(items, selection: $choice)
    default: actions
    }
  }
  @ViewBuilder var actions: some View {
    switch component {
    case .accordion:
      SakugaAccordion("Tool trace · 3 steps", open: $open) {
        Text("Read files\nBuild package\nRun tests").multilineTextAlignment(.leading)
      }
    case .agentStatus:
      let states = SakugaAgentStatus.State.allCases
      SakugaAgentStatus(states[count % states.count])
      Button("Next state") { count += 1 }
    case .command: SakugaCommand(["Open file", "New project", "Show settings"]) { result = $0 }
    case .dialog:
      if !open { Button("Open dialog") { withAnimation(.bouncy) { open = true } } }
      SakugaDialog("Deploy release?", message: "This is a demo.", open: $open) {
        result = "Confirmed"
      }
    case .dropzone: SakugaDropzone { result = $0.lastPathComponent }
    case .notifyStack:
      SakugaNotifyStack(messages: $messages)
      Button("Clear all") { messages = [] }.disabled(messages.isEmpty)
      Button("+ Incoming") {
        count += 1
        messages = Array((["Update \(count)"] + messages).prefix(3))
      }
    case .popover:
      SakugaPopover("Actions", open: $open) {
        ForEach(["Share", "Rename", "Duplicate"], id: \.self) { item in
          Button(item) {
            result = item
            open = false
          }
        }
      }
    case .pullRefresh:
      SakugaPullRefresh(onRefresh: {
        try? await Task.sleep(for: .seconds(1))
        count += 1
      }) {
        VStack(spacing: 18) {
          Text("Feed · \(count)")
          Divider()
          Text("Pull down to refresh")
        }
      }
    case .sortable:
      SakugaSortable(items: $rows)
      Text("Drag a row to reorder")
    case .swipeDeck:
      SakugaSwipeDeck(["Impact Frame", "Yutapon Cubes", "Kutsuna Bolt", "Focus Cut-In"]) {
        name, right in result = name + (right ? " →" : " ←")
      }
      Text("Swipe left or right")
    case .toast:
      Button("Save") {
        withAnimation(.bouncy) { open = true }
        count += 1
      }.task(id: count) {
        try? await Task.sleep(for: .seconds(2.6))
        if !Task.isCancelled { withAnimation { open = false } }
      }
      if open { SakugaToast("Saved!") }
    case .tooltip: SakugaTooltip("Tap for help", text: "Helpful hint!")
    default: EmptyView()
    }
  }
}
