# SakugaSwift

For future library work, start with PORTING-PLAYBOOK.md and
COMPONENT-INVENTORY.md. They contain the complete component workflow, API
rules, motion policy, tests, release checks and handoff format. This repository
is self-contained for package work.

Swift Package for iOS 17+ and macOS 14+. Add this directory as a local package in Xcode. Pick the product that fits your app.

| Product | Swift import | Included |
| --- | --- | --- |
| SakugaNative | `import SakugaNative` | SwiftUI controls, local animation geometry, lettering and the painted toggle. Recommended for apps. |
| SakugaSwift | `import SakugaSwift` | The same controls plus the original web gallery for comparisons. Existing gallery clients can keep their import. |
| SakugaInk | `import SakugaInk` | Lightweight styling and motion preference modifiers. Add this product for scope-wide motion settings. |

Use only one of the first two products per target. After switching, check the built app's resources. The native-only build should contain `SakugaSwift_SakugaNative.bundle` and omit `SakugaSwift_SakugaSwift.bundle/Original`. Both animated products use JavaScriptCore for geometry. The native product includes the upstream MIT notice in its resources.

```swift
import SwiftUI
import SakugaNative

struct ContinueButton: View {
    let submitting: Bool
    let animations: Bool
    let submit: () -> Void

    var body: some View {
        SakugaButton(submitting ? "Starting…" : "Start quiz", action: submit)
            .motionEnabled(animations)
            .disabled(submitting)
    }
}
```

## Install 0.1.0

Use Xcode 16 or newer. In File → Add Package Dependencies choose Add Local and select
the directory containing `Package.swift`. Add **SakugaNative** to the application
target. Add **SakugaInk** as well to use `.sakugaMotionEnabled(false)` on a screen.
The system Reduce Motion preference always takes precedence.

For a versioned dependency, use the Git URL of a repository that contains the
`0.1.0` tag. For example, with a local clone named `ios-styling-lib` use these
entries in your Swift package manifest, substituting your own absolute path.

```swift
// Package dependencies
.package(url: "file:///path/to/ios-styling-lib", exact: "0.1.0")

// App target dependencies
.product(name: "SakugaNative", package: "ios-styling-lib"),
.product(name: "SakugaInk", package: "ios-styling-lib")
```

For shared builds use a reachable Git URL with the same repository name or
check in a snapshot produced by `Tools/export-native.sh 0.1.0 /path/to/app/Vendor/SakugaSwift`.
The snapshot contains both native products and their license. Add it as a local
package. Update by exporting a new tag to an empty directory and reviewing the diff.

This is the first versioned preview. Pin the exact version while the public API
evolves. The native controls require no services, app credentials or build plugins.

## Try the gallery

Open Examples/SakugaButtonDemo/SakugaButtonDemo.xcodeproj in Xcode, select
SakugaButtonDemo and an iPhone simulator or a connected iPhone, choose your
signing team for a device, and press Run. See
[Examples/SakugaButtonDemo/README.md](Examples/SakugaButtonDemo/README.md) for
signing, launch arguments and `./run-demo.sh` commands to build and install on
a simulator or iPhone. Use All 30 to search, or tap the arrows. Switch between
SwiftUI and Original web to compare the same component. Switching pages or
renderers resets the example. The web demos can scroll.

The SwiftUI controls own their layout, accessibility, bindings and gestures. The native effect layers use SwiftUI Canvas and Core Graphics. A local JavaScriptCore context runs the upstream geometry routines, including particle trajectories, smoke and crystals. It has no browser, network connection or HTML. The toggle plays the original painted sheet. Allow room around controls for artwork and avoid clipping the parent. Reduce Motion disables the particle layers.

The separate Original web mode loads the bundled HTML in WKWebView for comparison. Native control movement, text metrics, masking and gesture thresholds can still differ from WebKit. Random shard and smoke positions vary on each activation. The input estimates the caret at the end of the string. Menus and dialogs use SwiftUI transforms rather than deforming their entire outline like the web version. No frame-by-frame parity guarantee is implied.

## Native example

```swift
import SwiftUI
import SakugaSwift

struct Settings: View {
    @State private var value = 30.0
    @State private var enabled = true
    @State private var plan = "Basic"
    @State private var rating = 3

    var body: some View {
        VStack(spacing: 24) {
            SakugaToggle("Effects", isOn: $enabled)
            SakugaSlider("Volume", value: $value, in: 0...100, unit: "%")
            SakugaSegmented(["Basic", "Pro"], selection: $plan)
            SakugaStarRating(value: $rating)
        }
    }
}
```

| Group | Native views |
| --- | --- |
| Actions | SakugaButton, SakugaHoldButton, SakugaCopy, SakugaDropzone |
| Selection | SakugaToggle, SakugaPillToggle, SakugaCheckbox, SakugaRadio, SakugaTabs, SakugaSegmented, SakugaSelect |
| Values | SakugaSlider, SakugaStepper, SakugaDial, SakugaRating, SakugaStarRating, SakugaProgress |
| Text | SakugaInput, SakugaOTP, SakugaComposer, SakugaCommand |
| Feedback | SakugaToast, SakugaNotifyStack, SakugaAgentStatus, SakugaTooltip |
| Containers | SakugaDialog, SakugaAccordion, SakugaPopover, SakugaPullRefresh, SakugaSortable, SakugaSwipeDeck |

See the gallery source for working calls to every native view. Progress uses 0...1, the dial uses 0...2, and ratings use 0...5. Use unique strings for choices. The caller owns presentation and dismissal of native dialogs and toasts. For imported file URLs, obtain security-scoped access before reading when required.

### Progress in a task or a sequence

```swift
SakugaProgress(value: downloadFraction)

SakugaProgress(value: Double(page) / Double(max(1, pageCount)), style: .inline)
    .frame(maxWidth: 360)
    .accessibilityLabel("Page")
    .accessibilityValue("\(page) of \(pageCount)")
```

Supply a fraction from 0 to 1. The default style has the original 280 pt maximum width, percentage badge, rolling cloud, and completion burst. Allow vertical clearance for the artwork. It keeps the cloud or sparkle moving at rest. The inline style fills the available width, is 10 pt high and anchors the smaller cloud to the moving edge. Leave about 14 pt clear above the track. It starts at the supplied position, returns immediately on Back and stops rendering effects after a forward step. Reaching the last page carries no completion message. Pass `animated: false` for a static version. System Reduce Motion takes precedence.

### Let users choose their animation settings

Native controls animate by default. Bind the preference to your app's state. Put the modifier on one control, a group or the root of a screen. A child cannot turn motion back on when a parent or iOS Reduce Motion has disabled it.

```swift
import SwiftUI
import SakugaSwift

struct QuizActions: View {
    @AppStorage("quizAnimations") private var animate = true
    let next: () -> Void

    var body: some View {
        VStack {
            Toggle("Animations", isOn: $animate)
            SakugaButton("Continue", action: next)
                .fullWidth()
                .sakugaButtonEffectsDisabled([.lettering, .smoke])
        }
        .sakugaMotionEnabled(animate)
    }
}
```

Use `.motionEnabled(false)` on an individual button for a still version. To keep selected effects, pass a set to `.sakugaButtonEffectsDisabled(_:)`. An empty set leaves the defaults intact. Nested sets are combined. Changing the set cancels the current artwork. A subsequent tap uses the new choices.

| Button effect | What it controls |
| --- | --- |
| `.squash` | Press compression and rebound on either variant |
| `.pop`, `.tilt`, `.flash` | Primary release scale, rotation and color inversion |
| `.pressMarks`, `.accentMarks` | Primary marks on press and release respectively |
| `.burst`, `.shards`, `.smoke`, `.lettering` | Starburst, flying pieces, puffs and delayed rings, and impact lettering |
| `.cornerMarks` | Secondary corner strokes |
| `.completion` | Checkmark transition and sparkle. The completed state stays visible. |

`SakugaButtonEffect.allCases` supplies the list for a settings screen. These individual choices apply to buttons. The screen-wide setting controls native Sakuga animation. App navigation, custom label content and the original web view have their own behavior. For a web comparison, hide or pause the reference when `@Environment(\.sakugaReducedMotion)` is true. The library never changes the system setting.

### Switching between sources

```swift
@State private var source = "Video"

// In body
SakugaSegmented(["Video", "Text"], selection: $source,
    systemImages: ["Video": "link", "Text": "text.alignleft"], style: .inline)
```

Use distinct titles. The regular style measures intrinsic title widths. The inline style fills the proposed width, shares it between choices and limits the launch and tilt. Leave space for the offset shadow. Selection changes drive the dash. Reselecting the active title keeps it quiet. Accessibility text sizes and `animated: false` use the selected endpoint immediately.

### Expanding a section

```swift
@State private var details = false

// In body
SakugaAccordion("Details", open: $details, summary: "Three steps",
                systemImage: "list.bullet", style: .inline) {
    VStack(alignment: .leading, spacing: 12) {
        Text("Search").sakugaAccordionRow(0)
        Text("Parse").sakugaAccordionRow(1)
        Text("Answer").sakugaAccordionRow(2)
    }
}
```

The regular style has a 256 pt face and room for full-size effects outside the card. Inline fills the proposed width, measures the content and shortens the motion for adjacent sections. Give the content a finite intrinsic height. For a group that opens one section at a time, derive the bindings from a single optional selection and keep drafts in the parent. The row modifier staggers the reveal and is optional. Use `animated: false` on an instance or `.sakugaMotionEnabled(false)` on a parent to change state immediately.

### Ongoing work

```swift
SakugaAgentStatus(.streaming, label: "Writing questions", inline: true)
```

Supply the phase from your model. Available phases are `.idle`, `.thinking`, `.tool`, `.streaming` and `.done`. Omitting the label uses the original gallery text. Use `.done` only when the displayed item is usable. Handle errors with your app’s own recovery interface. Thinking and writing continue while visible and active. Other effects settle on their own. Use `animated: false` or the shared motion setting for a static indicator.

The regular capsule is at least 176 × 54 pt. Allow space outside its bounds for the effects. The inline variant has a 148 × 34 pt minimum and smaller effects. A 54 pt slot suits short labels at default type size. Allow extra vertical space for wrapping and Dynamic Type. Both styles disable motion at accessibility text sizes.

### Pull to refresh in an existing scroll view

Keep the system refresh handler in charge of accepting a pull and awaiting the data. Feed positive overscroll into the header, measured outside the parts that move. Set `refreshing` when the handler starts and reset it on completion or cancellation.

```swift
SakugaRefreshHeader(
    phase: refreshing ? .refreshing : overscroll > 0 ? .pulling(overscroll) : .idle,
    inline: true
) {
    Text("Browse").font(.headline)
} content: {
    Text(refreshing ? "Refreshing…" : status).padding(12)
}
```

This passive view takes no gestures. Inline layout fills the available width (minimum 232 pt) and stretches upward into the pull gap. Leave room for the system spinner above it. The regular comparison card is 256 pt wide and extends downward. The top bar is 46 pt high. Use short labels there and put wrapping content below. Set `animated: false` or use the inherited motion preference for a static header. For a standalone draggable card outside a scroll view, `SakugaPullRefresh(onRefresh:content:)` still owns its gesture.

Use `compact: true` for a dense list. It implies inline layout and reserves a 26 pt bar, a 4 pt gap and at least 18 pt for the status. Choose a short title and allow the status to wrap.

### Raised tabs

`SakugaTabs(["Recap", "Understand", "Beyond"], selection: $choice)` takes a string binding. Use unique titles and start with a value in the list. Use `SakugaTabStrip(count:selected:animated:onSelect:label:)` for custom content. Its index is zero-based and only a different selection calls the handler. The label receives its index and selected state. Flexible labels fill the available width. Leave space for the 6 by 7 pt shadow and landing effects. Both APIs support `animated: false` and inherited motion preferences. Switch to rows if long titles cannot fit at large text sizes.

### Paging through a finite deck

```swift
SakugaSwipePager(item: questions[index], position: index,
    canGoBack: index > 0, canGoForward: index + 1 < questions.count,
    onStep: { index += $0 }) { question in
    Text(question).frame(maxWidth: .infinity, minHeight: 150)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
}
```

Provide a nonempty collection and a valid index. The host owns the index. A step of +1 means next, including in right-to-left layouts. Supply an immutable Equatable item containing the face state and render only from that argument. Use `onTap` for reveal, `behind` for up to two inactive faces and `animated: false` for local motion opt-out. Keep separate accessible navigation buttons. `SakugaSwipeDeck` preserves the gallery's circular behavior where both directions advance.

### Counting in a compact row

```swift
@State private var count = 8

// In body
SakugaStepper(value: $count, in: 5...20, style: .inline, label: "Questions")
    .frame(width: 110)
```

The regular style has a 208 × 60 pt face. Give it about 170 pt above and below for the entire number trail. Inline fits two-digit values in 88–164 pt and shortens the trail. Reserve at least 44 pt in height for taps and a little space for the shadow. Reflow very narrow rows or large text vertically. Each button announces its action, label and current value. The host owns the initial value and should clamp it when the range changes. Use `animated: false` on one instance or `.sakugaMotionEnabled(false)` on an ancestor to keep the control still.

### Editing a URL on iOS

```swift
@State private var url = ""

// In body
SakugaInput("Paste a video link", text: $url, keyboard: .URL,
            submitLabel: .go, fillsWidth: true)
    .textInputAutocapitalization(.never)
    .autocorrectionDisabled()
```

The focus outline remains visible with motion disabled. The compact field takes its width from the parent. For a custom text editor, apply `.sakugaInputStyle(text: url, editing: isFocused, fillsWidth: true)` with your own focus state. Dust follows the edited prefix, an estimate when text scrolls horizontally.

### Fitting a button to the available space

For a row-wide action, use the button's own layout option. This expands the paper face and hit target and limits side-to-side stretch and tilt. The wide primary draws the impact behind the face so a long title remains readable. The default button keeps its intrinsic size and full motion. Allow room outside the face for the shadow and effects.

```swift
SakugaButton("Continue") { advance() }
    .buttonSize(.compact)
    .fullWidth()
    .impactScale(0.55)
    .padding(.horizontal, 16)
    .padding(.bottom, 9)
```

For an intrinsic secondary action, use the quieter corner effect.

```swift
SakugaButton("Submit", variant: .secondary) { submit() }
    .buttonSize(.compact)
    .impactScale(0.8)
    .padding(.trailing, 8)
    .padding(.bottom, 9)
```

`buttonSize` selects compact, regular (default) or large typography and padding. The face stays at least 44 points high, grows with Dynamic Type and leaves label wrapping to SwiftUI. Reserve space for the offset shadow as shown. In a tight horizontal row, use `ViewThatFits` with an ideal-width button and a stacked fallback. `impactScale` changes decorative effects independently of the button footprint. Use `motionEnabled(false)` for a local still preview. System Reduce Motion always takes precedence.

### Radio choices in an existing row

Use `SakugaRadio("Basic", value: "Basic", selection: $plan)` for a standalone choice. When a button already handles selection, put the noninteractive marker in its label.

```swift
Button { plan = "Basic" } label: {
    HStack {
        SakugaRadioIndicator(selected: plan == "Basic", size: 24, impactScale: 0.22)
        Text("Basic")
    }
    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    .contentShape(Rectangle())
}
.accessibilityAddTraits(plan == "Basic" ? .isSelected : [])
```

`size` sets the ring diameter in points. `impactScale` adjusts only the burst. The defaults are 32 and 1. The marker starts quietly and plays the burst when selection changes from false to true. Set `animated: false` for instant changes. System Reduce Motion takes precedence. Keep the row's accessible name, state and tap target on the button.

### Pill toggle in a header

```swift
SakugaPillToggle("Study mode", isOn: $studyMode)
SakugaPillToggle("Notifications", isOn: $notifications, trackWidth: 38, animated: true)
```

The compact pill and full-size `SakugaToggle` share the original painted switch. Set `trackWidth` to change the visible housing in points (default 30 for the pill). The label, optional SF Symbol and artwork occupy separate slots. The pill keeps a 44 pt minimum hit area. Leave room for the splash above the track, about 0.82 times its width from the top of the housing. Avoid clipping the parent.

User taps play frames 0 through 42 for On and 11 down to 0 for Off. The next tap interrupts playback. Programmatic binding changes, system Reduce Motion and `animated: false` show the endpoint immediately. A custom button can use `SakugaToggleIndicator(isOn: enabled, flipID: flipCount, width: 36)` in its label. Increment the counter in the same action as a user flip. Keep the accessible label and On/Off value on the parent button.

## Original renderer on iOS

```swift
SakugaOriginal(.button, label: "Confirm") { event, _ in
    if event == "click" { print("Confirmed") }
}
.frame(height: 240)

SakugaOriginal(.slider, attributes: ["value": "30", "label": "Volume"]) { event, data in
    if event == "change" { print(data["value"] as Any) }
}
.frame(height: 180)
```

Pass HTML attributes as strings. Omit a Boolean attribute to turn it off. Use options for option-based elements such as radio and tabs. Event payloads include detail, value, checked and selected where provided. Pass a new SakugaOriginal.Invocation via the invocation parameter for each imperative action, such as .init(.show, text: "Saved!") on a toast. Set demo to true only for the bundled standalone demo page, which supplies its own controls and ignores configuration and callbacks.

The offline scripts and example HTML under Sources/SakugaReference/Original come from [Sakuga VFX](https://github.com/finktheartist/sakuga-vfx) and are distributed with their MIT notice. No server is needed.

## Animation reference

| Component | Trigger and motion to check |
| --- | --- |
| Button | Hold to flatten, release for inversion, opposing springs, crystals, lettering and three delayed smoke rings. Secondary buttons use a corner fan. |
| Toggle | Switch on for 43 painted frames at 30 fps. Off plays the shorter 11-to-0 dash. |
| Pill Toggle | Same painted sequence as Toggle, scaled to the requested track width with space for the label. |
| Checkbox | Twin crescents, a delayed ink stroke, dotted lettering and a late glint. Uncheck for a puff. |
| Radio | A spring-loaded dot, wedges and two staggered puffs. |
| Slider | Drag quickly to lean the number, stretch the thumb, and build clouds. A fast release throws a crescent. |
| Input | Focus for wedges, type for small dust kicks. |
| Tabs | Raised indicator travels to the selection, followed by a landing puff. |
| Progress | Look for rolling lobes, lifting pebbles and ground lines. Drag to 100% to see the burst and check. |
| Rating | Staggered stars with 60 ms spacing. Five stars adds a burst. |
| Toast | Fast horizontal arrival, dust, dotted lettering and shrinking dismissal. |
| Tooltip | Speech bubble with a ring and puffs after 120 ms. |
| Accordion | Wind spears, opening fold, paired vortices and a closing clap. |
| Command | Radial focus lines, row slash, then impact on execute. |
| Composer | Typing pulses, ignition, exhaust beam and a trailing smoke wisp. |
| Copy | Pinch, flash at 95 ms, debris, badge and glints. |
| Dial | The needle sweeps from −124° to +124°. Turbo begins at 1.4 and a full burst fires at 1.95. |
| Dialog | A tilted 145 ms drop lands with plumes. Dismiss for a blade and vortex. |
| Dropzone | Drag a file over the target to tilt it. Import for a crater burst. |
| OTP | Each digit stamps in. Lightning links digits and the fourth triggers a full-row burst. |
| Popover | A moving roller follows the opening mask and rolls up on close. |
| Segmented | Afterimages at 72 ms, brake dust at 172 ms and a late sparkle. |
| Select | Seam slash, staggered rows at 42 ms intervals and closing smoke ring. |
| Sortable | Drag to tilt, move siblings and track the target. Release for the exhaust jets. |
| Stepper | A directional number roll, three springs, a cap flash, pink wedges, bezel dust and カチャッ lettering. |
| Agent status | Advance through floating rocks, lightning, writing streaks and the completion glint. |
| Hold button | A 0.95 s charge pulls debris inward before the release burst. Let go early to cancel. |
| Notification stack | Incoming cards ride a curved contrail. Dismiss or clear for flying cards and impact clouds. |
| Pull refresh | The liquid neck narrows under drag and breaks into droplets at release past 56 points. |
| Star rating | A Z-shaped slash, then a nova after 210 ms for a five-star score. |
| Swipe deck | Flick for tapered brush marks and wind ribbons trailing the card. |

## Verification

Run `swift test` for native resource loading and motion guards and `node Tools/check-effects.mjs` to check the local display lists. In the demo project, Product → Test runs navigation and interaction tests. These checks do not compare reference pixels. Use `python3 Tools/import-effects.py` from this directory to regenerate geometry and lettering with the sibling sakuga-vfx checkout present. The imports are checked in, so building the package does not require Node, Python or the original repository.
