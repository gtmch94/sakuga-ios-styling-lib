# SakugaSwift component porting playbook

This repository is the complete working context for native component work. A
future contributor should be able to follow this document with only this
checkout and the upstream Sakuga VFX checkout when source comparison is needed.
Do not require an application repository, a private handoff or a machine-specific
path to understand or test a library change.

## 1. Choose a component

Start with the request and the current component inventory. Choose one
component or one related animation fix. Record its public web identifier, the
matching native type, the product that exposes it and the behavior that must
remain unchanged.

Use SakugaNative for the native package. Use SakugaSwift only when a client
needs the optional bundled web comparison. SakugaInk contains motion and
styling primitives. The native target must never import WebKit.

Before editing, answer these questions.

- What is the control's value, event or gesture?
- Which state belongs to the caller and which state belongs to the effect layer?
- What exact event starts each visible effect?
- What happens on repeat input, cancellation, disappearance, disabled state and Reduce Motion?
- Can a caller resize the control without changing effect code?
- What accessibility label, value, traits and hit target are required?

## 2. Inspect the source of truth

The original web sources belong in the sibling sakuga-vfx checkout when
available. The committed Sources/SakugaReference/Original copy is sufficient
for package builds and identifies the comparison asset. Read markup, styles and
script together. Trace the event from input to every animation phase and final
state.

For effects, write down the trigger, origin, order, duration, easing, repeated
input behavior and settling state. Do not use a screenshot as proof of motion
parity. If source material is unavailable, mark the comparison as incomplete
and verify the native behavior independently.

## 3. Design the public API

Keep product semantics in the caller. The library owns presentation, gestures
and decorative effects. Prefer bindings or callbacks that mirror SwiftUI
conventions. A native control must not submit requests, navigate, mutate
application data or create a second source of truth.

Public controls should provide sensible defaults, an explicit size or layout
modifier, an animation switch where needed, a 44-point minimum hit target,
VoiceOver labels and traits, Dynamic Type, right-to-left layout and system
Reduce Motion support.

Changing layout size must not require changing the animation implementation.
Use measured bounds for artwork origins. A visual scale transform alone does
not change the layout footprint and is not a sizing API.

## 4. Implement the native effect

Put reusable controls under Sources/SakugaSwift or Sources/SakugaInk. Keep the
optional web bridge under Sources/SakugaReference. Use one motion clock per
active control. Reuse the checked-in JavaScriptCore geometry when the source
effect depends on trajectories, lettering, particles, smoke or crystals.

Respect motion settings at every layer.

    SakugaButton("Continue", action: continueAction)
        .motionEnabled(animationsEnabled)
        .sakugaButtonEffectsDisabled([.lettering])

For a containing screen or app scope use sakugaMotionEnabled. System Reduce
Motion always wins. Turning motion off must stop decorative work and leave the
correct settled state. It must not disable the underlying action or change the
value binding.

Avoid nested buttons, stacked Pow effects, delayed callbacks and duplicated
animation clocks. Keep artwork outside content hit testing. Allow shadow,
outline and overshoot clearance in layout.

## 5. Test the library

Run these checks from the library root.

    swift test
    node Tools/check-effects.mjs
    swift build

Package tests must cover public API construction, resource loading, finite
geometry, reduced motion and invalid input guards where relevant. Add a
focused test for every bug fixed. Test default and compact or expanded sizes,
long text, large text, right-to-left layout, disabled state, repeat input and
interrupted input where applicable.

The gallery in Examples/SakugaButtonDemo is the shared visual harness. Every
component should have a native gallery call and an Original web call when a
source reference exists. Use the same starting values and viewport for both.
Inspect the first burst, maximum expansion and settled frame. Capture motion
when the animation changes.

SESSION_LOG.md preserves older handoffs with previous paths and smaller
galleries, so its narrative status sections are archival. Verify current
coverage mechanically before stating it: count `SakugaComponent.allCases`,
check that every case has an explicit branch in `NativeSample` in
`Examples/SakugaButtonDemo/Sources/SakugaButtonDemoApp.swift` (a missing branch
falls through to `default` and silently shows an empty or unrelated page), and
compare the list with COMPONENT-INVENTORY.md and the page count asserted by the
gallery UI tests (`/ 30`).

When a control's visible text or accessibility grouping changes, run the full
gallery UI suite (`Examples/SakugaButtonDemo/run-demo.sh --test`). XCTest matches
individual SwiftUI `Text` views, so an assertion written for a combined string
can silently go stale (for example, `[ 05 ]` vs. separate `[`, `05`, `]` views).
For changes to the demo harness itself, also verify a device build
(`DEVELOPMENT_TEAM=YOUR_TEAM_ID Examples/SakugaButtonDemo/run-demo.sh --device`)
because simulator builds skip signing.

The verify-port.py helper proves test execution and resource identity. It does
not prove pixel or frame parity. Record visual limitations separately.

## 6. Check release boundaries

Native clients should link only SakugaNative and, when needed, SakugaInk. The
native build should include SakugaSwift_SakugaNative.bundle and exclude the web
comparison bundle. The comparison product may include
SakugaSwift_SakugaSwift.bundle/Original.

Before a release run git diff --check, swift test, node Tools/check-effects.mjs
and git status --short. Review the staged file list. Exclude simulator captures,
personal logs, credentials, machine paths and generated build directories.
Use Tools/export-native.sh TAG DESTINATION for a clean native snapshot and
export into a new empty destination.

Use a SemVer tag only after package tests, effect checks and a clean consumer
build pass. Record the tag and commit in release notes. Publishing requires
write access to the configured remote and is separate from local preparation.

## 7. Handoff

Update COMPONENT-INVENTORY.md with the public type, gallery coverage, tests and
known limitations. Append a dated entry to SESSION_LOG.md with source review,
implementation, verification and release decision. Keep private prompts and
device-specific screenshots out of the public commit.

Use this handoff format.

    Component and public API
    Source event and native effect mapping
    Motion, accessibility and sizing decisions
    Tests and commands that passed
    Visual evidence and known deviations
    Release or adoption decision
    Next component

If a lower-capability contributor could produce a wrong result while following
these steps, add the missing check immediately and record the symptom and
evidence in SESSION_LOG.md.
