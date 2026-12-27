# Sakuga demo app

A small, self-contained iOS app that showcases every native Sakuga control side
by side with the bundled original web renderer. It is the visual harness for the
library and works out of the box with a local checkout — no XcodeGen, no
backend, no app credentials.

The project file is checked in, so you can open it directly:

1. Open `Examples/SakugaButtonDemo/SakugaButtonDemo.xcodeproj` in Xcode 16 or newer.
2. Choose the **SakugaButtonDemo** scheme and pick an iPhone simulator or your
   connected iPhone in the destination menu.
3. For a physical iPhone, open **Signing & Capabilities**, select your Apple
   account / Team, and change the Bundle Identifier if `dev.sakuga.button-demo`
   is already registered to another team. Make sure **Automatically manage
   signing** is enabled and Trust This Computer / Developer Mode is enabled on
   the phone.
4. Press **Run** (⌘R). Product → **Test** (⌘U) runs the UI tests on a simulator.

## What you can try

- Use the **SwiftUI / Original web** picker to compare the same component.
- Tap **All 30** to jump to any family, or use the Previous / Next arrows.
- Interact with each control: press, hold, drag, type, swipe and reorder. Leave
  room around controls for the ink effects.
- System Reduce Motion and the app's motion settings affect the native controls.
  The Original web view is a reference only.

Focused launch arguments skip straight to a component: `--show-toggle`,
`--show-checkbox`, `tabs`, `stepper`, `select`, `swipe-deck`, `--original`,
`--embedded`, or any component raw value such as `progress` or `accordion`.
Set them in Xcode under Product → Scheme → Edit Scheme → Run → Arguments.

## Command line (simulator or iPhone)

From this directory, `./run-demo.sh` finds destinations automatically and uses
no machine-specific paths:

```sh
./run-demo.sh --list                          # available simulators and iPhones
./run-demo.sh --open                          # open the project in Xcode
./run-demo.sh --simulator                     # build, install and run on a booted iPhone simulator
./run-demo.sh --simulator "iPhone 16" -- --show-toggle
./run-demo.sh --test                          # run the UI test suite on a simulator
DEVELOPMENT_TEAM=YOUR_TEAM_ID ./run-demo.sh --device   # build, sign, install and launch on your iPhone
```

`DEVELOPMENT_TEAM` is only needed when the connected phone's team cannot be
resolved automatically; you can also select the team once in Xcode. Physical
device installs require your iPhone to be paired/trusted with Developer Mode
enabled and automatic signing enabled for your account.

`project.yml` is the XcodeGen spec used to regenerate the checked-in Xcode
project; most contributors do not need XcodeGen.

## Verification and evidence boundaries

The UI tests exercise gallery navigation through all 30 pages plus focused
interactions. They do not prove pixel or frame parity with the web reference.
Simulator screenshots and local handoff notes are ignored by Git so personal
device names and captures stay off the public repository.
