# Ending an attempt deliberately

On 2026-12-12, [work item 10.3b](../plans/continuous-improvement.md)
addressed an accidental exit in the three puzzle titles. Pause and End board
looked alike, sat next to each other and both acted on a single tap.

## What to check

- Pause takes effect immediately. In Blocky Marty and Few Tiles it follows
  the play heading, before the move list. In Panel Shift it stays below the
  board and rack. Resume must return to the same position.
- End board explains what will be lost. Keep playing dismisses the prompt
  without sending an event to the game session. The destructive choice uses
  the existing failure path. Neither choice should credit a win.
- Reproduce a blocked position, cancel, undo one move, then repeat the
  blocking move and deliberately end the board. The prior completion count
  must survive.

| Game | Blocked position | Large text check | Screenshot names in XCTest |
| --- | --- | --- | --- |
| Blocky Marty | No group left on board 2 | AX3 | `audit-stuck-default`, `block-end-default`, `block-end-large-text` |
| Few Tiles | Seven tiles in the tray on board 3 | AX3 | `audit-full-default`, `tile-end-default`, `tile-end-large-text` |
| Panel Shift | Both rack holes occupied on board 2 | AX5 | `rack-full`, `end-confirmation`, `end-confirmation-AX5` |

## Finding

The first iPhone 12 run of Few Tiles reported low Pause contrast at AX3
on the full tray in both audit passes. The simulator log showed the input
sequence reaching the game. The Panel Shift screenshot also showed a teal
label against pale teal. The hierarchical foreground style inherited the
button tint. Using `Color.primary` gives the label and pause symbol the
system text color. The audit criteria and exceptions are unchanged.

On the iPhone, the audit can leave part of End board below the viewport on
a stuck board or a full tray. Undo stays in view and a short scroll reveals
End board. The screenshots are scroll positions, not cropped mockups.
Panel Shift shows both actions together at standard text size.

The app's DEBUG text-size override enlarges the play view. Screenshots
show that the native alert still follows the simulator's system text size.
To repeat the system check, use a fresh simulator and set
`xcrun simctl ui <udid> content_size accessibility-extra-large` for Blocky
Marty and Few Tiles or `accessibility-extra-extra-extra-large` for Panel
Shift. Read back `xcrun simctl ui <udid> content_size` before and after the
selected test. The tests are `testAuditsPassOnResultPagesAtAccessibilityTextSize`
and `testPauseAndEndDecisionAtLargestTextSize`, respectively.

## Run history

The code in `217118e` passed a fresh `scripts/verify.sh` run on all four
targets, including 105 package tests and all release checks. Only debug-map
paths differed between the clean builds. The runner and baseline self-tests
also passed. These use mocked inputs. No performance numbers were recorded.

The first Blocky Marty phone boot stalled and was stopped before the tests.
The first iPad attempt installed the app but no process sample saw it.
On the next iPad, the launch log reported a failed process spawn. XCTest
timed out launching the shell and then lost the accessibility server.
The runner found no simulator touch fault. A simultaneous supplementary
phone audit timed out waiting for the accessibility audit on the success
page. These attempts do not count as passes.

The fresh run of Blocky Marty on the iPad passed all 16 tests including the
two affected cases. A separate system-size check on iPhone timed out setting
the simulator orientation before the app launched. The test manager log
showed a delayed portrait update. No app inputs or timeouts were changed.

| Game | iPhone 12 | iPad (9th generation) |
| --- | ---: | ---: |
| Blocky Marty | 16 | 16 |
| Few Tiles | 20 | 20 |
| Panel Shift | 7 | 7 |

These 86 results are from the successful app-hosted and UI runs on iOS
Simulator 26.0 (23A5287g), Xcode 27.2 (27B52), in portrait. No cases
were skipped or retried in those runs. No app-originated network activity
was observed. This covers the app-level text overrides. It does not certify
system text sizes, hardware, VoiceOver speech, keyboard focus, iOS 18 or
hosted CI. The Panel Shift results predate the additional board and legend.

Review found that a previous win can remain in memory when writing it to
disk fails. At `b7cf56a` the prompt says “Earlier wins won’t change.”
This describes the exit action without promising that a save succeeded.
The [later Panel Shift run](panel-counts.md) includes this wording.
Recheck the system text sizes separately on a responsive simulator. A
second app launch stalled after the portrait timeout and was interrupted.

## Reproduction

Run `bash scripts/verify.sh <fresh-output>` and
`bash scripts/test-mobile.sh --title <target> <fresh-output>` for each of
`BlockTitle`, `TileTitle` and `UnscrewTitle`. Use a new absolute directory
for each invocation. Export screenshots with
`xcrun xcresulttool export attachments --path <model>.xcresult --output-path <directory>`.
The [input inventory and results](board-actions-evidence.json) identify the
tested source, test counts, retries and network samples.
The tests began on a modified tree at `17a13a4`. All 252 executable,
resource, test, workflow and project inputs matched `217118e` by SHA-256
before subsequent changes. Markdown and Finder metadata are excluded.
