# SakugaSwift component inventory

This inventory is library-owned. It describes the native API and comparison
coverage without assuming a client application.

| Family | Native API | Source |
| --- | --- | --- |
| Actions | SakugaButton, SakugaHoldButton, SakugaCopy, SakugaDropzone | Sources/SakugaSwift |
| Selection | SakugaToggle, SakugaPillToggle, SakugaCheckbox, SakugaRadio, SakugaTabs, SakugaSegmented, SakugaSelect | Sources/SakugaSwift |
| Values | SakugaSlider, SakugaStepper, SakugaDial, SakugaRating, SakugaStarRating, SakugaProgress | Sources/SakugaSwift |
| Text | SakugaInput, SakugaOTP, SakugaComposer, SakugaCommand | Sources/SakugaSwift |
| Feedback | SakugaToast, SakugaNotifyStack, SakugaAgentStatus, SakugaTooltip | Sources/SakugaSwift |
| Containers | SakugaDialog, SakugaAccordion, SakugaPopover, SakugaPullRefresh, SakugaSortable, SakugaSwipeDeck | Sources/SakugaSwift |

The gallery currently covers all 30 public web families and includes native
calls for every matching family. The Original product contains the bundled web
reference. The native product does not contain the web reference.

This is a coverage map. Passing a gallery test does not prove a client
application's layout, data flow, accessibility or navigation. Client adoption
must preserve the caller's state and callbacks.

When a component changes, add a focused test and name the evidence in
SESSION_LOG.md. Count a family once even when it has multiple placements.
