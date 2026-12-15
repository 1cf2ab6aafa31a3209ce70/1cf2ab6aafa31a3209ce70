# Ending an attempt deliberately

On 2026-12-12, [work item 10.3b](../plans/continuous-improvement.md)
addressed an accidental exit in the three puzzle titles. Pause and End board
looked alike, sat next to each other and both acted on a single tap.

## What to check

- Pause takes effect immediately. In Blocky Marty and Few Tiles it follows
  the play heading, before the move list. In Panel Shift it shares the
  board heading or sits directly below it. Resume must restore the attempt.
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
The earlier Panel Shift capture shows both actions on the short board.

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

## Panel Shift · Pause by the board number · 2026-12-12

The [seven-board screenshots](panel-counts.md) at `8ec0e50` showed only
part of Pause on iPhone 12. The board, rack, legend and save information
all preceded it. The title now lays out its Pause button in the heading.
The shell supplies the same action inside the gameplay view during active
play. This keeps the board mounted on pause without storing a shell
callback on the session. Other titles keep their existing controls.

Repeat the two commands above with `UnscrewTitle`. In the
[UI tests](../../Tests/UnscrewTitleUITests/UnscrewTitleUITests.swift),
check `counts-05`, `counts-05b` and `counts-06` before moving a screw.
On boards 5–7, one enabled, hittable Pause fits in the window with at
least 44 points on each axis. At standard size the whole board, rack,
Undo and legend still fit. A grayscale preview of boards 5 and 6 on both
devices showed a legible Pause label and icon. End board remains last.

Take the bar first on board 2, then repeat on board 7 at AX5 after
relaunch. The test checks Pause before the tap helper can scroll and
checks that it disappears while paused. Resume preserves the missing
screw, recovery hint and Undo. Undo restores board 7's layout. Compare
`pause-06-AX5-opening`, `counts-06-recovery` and `paused-06-AX5`.
Pause stacks below the heading on iPhone and stays beside it on iPad.

On the AX5 phone the app name at the top is partly out of view after
starting from the scrolled menu. After pausing, the button to resume
is below the first screen. The phone test swiped up once to reach it.
On iPad the test tapped Resume without scrolling, but the bottom of the
button and label were cut off. Check the whole frame as well as whether
a tap works. Check focus separately in 10.3e. The AX5 override
applies to the app, so the system alert check is still open.

### Pause placement checks

Relative to `389728b`, the runner inputs changed in `ModuleShellView.swift`,
`PanelBoard.swift`, `UnscrewTitleModule.swift` and `UnscrewTitleUITests.swift`.
All 253 inputs matched this change. The [input digest](panel-counts.md#integrated-checks-on-2026-12-12)
excluding Markdown and Finder metadata was
`64d5770213d425361de06a12055ded033aac8ff982719605d9f9ac2dc750b517`.
Xcode 27.2 (27B52) on arm64 macOS 27.3 (26C60) passed 107 package
tests and all four titles' build, privacy, asset and release checks.
Rebuild differences were confined to debug-map paths. The verification
script logged its final pass. A zsh wrapper then failed assigning to its
read-only `status` variable. Checking the individual logs confirmed all
16 builds, 24 release checks and six package test totals.

Both portrait runs used iOS Simulator 26.0 (23A5287g). Each passed three
app-hosted tests and five UI tests without retries or skips. No network
activity from the app was observed during these flows.

| Simulator | Samples | With app running | Longest gap |
| --- | ---: | ---: | ---: |
| iPhone 12 | 758 | 688 | 2.431 s |
| iPad (9th generation) | 680 | 618 | 3.736 s |

## Resume before the board

At `8a93e93` the phone needed a swipe to reach Resume on board 7 at AX5.
On iPad, tapping worked even though part of the button was cut off.
The shared shell now shows the paused heading, message and Resume before
the frozen board. Save details still precede Restart, Settings and Back
to menu. The shell scrolls to the top on entering play or pause, including
after starting from a scrolled menu. A move or a save does not trigger it.

Run `bash scripts/test-mobile.sh --title UnscrewTitle <fresh-output>`.
Remove the bar screw on board 2 at standard size and on board 7 at AX5
after relaunch. Compare `paused-02` and `paused-06-AX5` with the earlier
captures. Both cases check the full frames of the paused heading and
Resume inside the viewport before a direct press. In the `-resumed`
captures the screw is still out, the hint recommends Undo and the
board number and Pause are visible. On iPhone the full title is visible
in `pause-06-AX5-opening`. One swipe is still needed for Undo on board 7.
On iPad the rack and Undo fit. The tests exercise touch. Full Keyboard
Access, VoiceOver, minimum-runtime and hardware checks remain separate.

### Local checks on 2026-12-12

Xcode 27.2 (27B52), iOS Simulator 26.0 (23A5287g), portrait. Run
`bash scripts/test-mobile.sh --navigation-only <fresh-output>` for the
practice title, including backgrounding, explicit resume and rotation.
For the two other puzzles, the local runner passed `-only-testing`
selectors to xcodebuild for `testAuditsPassOnShellPagesAtDefaultTextSize`
and `testAuditsPassOnShellPagesAtAccessibilityTextSize` in each title's
accessibility suite on iPhone 12. These were focused checks.

| Suite | iPhone 12 | iPad (9th generation) | Network samples, phone / tablet |
| --- | ---: | ---: | --- |
| Panel Shift | 8 | 8 | 744 / 706 |
| Practice navigation | 3 | 3 | 243 / 204 |
| Blocky Marty shell | 2 | — | 384 / — |
| Few Tiles shell | 2 | — | 293 / — |

The table covers passing runs with no skips, retries or observed
app-originated networking. The first Blocky Marty audit exposed a
[short test gesture](mobile-navigation-contact.md#n11-short-swipes-on-the-paused-page)
on both attempts at default size. After the helper change, one launch
stalled before a test began. It was interrupted after four minutes with
no app process in 477 samples. A fresh simulator passed both audits.

Using the [253-file digest](panel-counts.md#integrated-checks-on-2026-12-12),
the Panel Shift, practice and first Blocky Marty runs on the modified
`8a93e93` tree used
`edce82bb30d118e0140667da6a8c837c9f0cfd078d4081f6aa756c905ac09728`.
Only `BlockUITestSupport.swift` and `TileUITestSupport.swift` changed
between that inventory and the final one,
`8c89929c54781969e3d2cb6400e7288f2ff8919d1ce51fa6a9ccdf8ea5b7478c`.
On those inputs `bash scripts/verify.sh <fresh-output>` passed all 107
package tests and the four titles' build and release checks. Only
debug-map paths differed on rebuild.

## Native confirmation at system text sizes

At `be2988e`, the iPhone 12 passed the AX5 test even when the native
alert hid the last word of the warning below its button area. Both
buttons worked. The app's large-text override alone left the alert at
the default size and missed the problem.

The shared message now says “You can’t resume this attempt.” It applies
before the first move and makes no claim about writes to disk. On both
devices the complete message fit above both choices at AX5. Keep playing
preserved the missing screw and Undo. The test opened the alert again,
chose End board and reached the failure result.

### Reproduce

Use fresh portrait simulators. Follow the [system size commands](#finding)
after boot and before `xcodebuild test-without-building`. Read back
`content_size` again after each run. Use `-only-testing:` with the UI test
target, class and method separated by slashes. Keep the runner's device
cleanup, network observation and retry reporting.

| Title | System size | UI test | Screenshot |
| --- | --- | --- | --- |
| Panel Shift | AX5 | `UnscrewTitleUITests.testPauseAndEndDecisionAtLargestTextSize` | `end-confirmation-AX5` |
| Blocky Marty | AX3 | `BlockAccessibilityUITests.testAuditsPassOnResultPagesAtAccessibilityTextSize` | `block-end-large-text` |
| Few Tiles | AX3 | `TileAccessibilityUITests.testAuditsPassOnResultPagesAtAccessibilityTextSize` | `tile-end-large-text` |

### Earlier win after a failed save

For the extra iPhone run at standard size, start
`testBlockedRackUndoAndFailure` on a new simulator. In the new UI test
fixture only, create an empty directory named `unscrew/save.pending`
before the first win. This blocks the staging write while leaving reads
available. Use only disposable test storage. Compare `end-confirmation`
and `end-board-result`. The first completion remained in memory and no
`save.json` existed. Cancelling allowed Undo and confirming left the
warning and retry available. A simulator notification covered the top
of the result capture, above the warning.

The app-hosted `testEndingNextBoardKeepsUnsavedWinAvailableForRetry`
repeats the write failure in temporary storage on both devices. Ending
board 2 before making a move leaves the first win in memory. A separate
reader finds no win on disk. After removing the obstruction, retrying
and relaunching restores the win and opens board 2. The original warning
suggested resetting or deleting data. See the
[retry checks](#retry-an-unconfirmed-save) for the updated flow.

### Run details on 2026-12-12

Xcode 27.2 (27B52), iOS Simulator 26.0 (23A5287g), iPhone 12 and
iPad (9th generation). All six system-size runs read back the expected
size before and after the selected test. The three titles showed the
complete message and choices. The Few Tiles iPad result audit
[passed on retry](mobile-navigation-contact.md#system-banner-over-the-few-tiles-title).
Panel Shift exercised both choices at AX5. The two AX3 audits captured
both choices and selected End board.

The [253-file digest](panel-counts.md#integrated-checks-on-2026-12-12)
for the new runs on the modified `be2988e` tree was
`72812b580851ef4d83d24c3a4377add4584af423f32010c8855a255a35a7d723`.
Only the shared shell view and the Panel Shift app and UI tests
changed among those inputs. `bash scripts/verify.sh <fresh-output>`
passed 107 package tests and all four titles' release checks. Rebuilds
differed only in debug-map paths.

`bash scripts/test-mobile.sh --title UnscrewTitle <fresh-output>`
passed five app tests and five UI tests on each device without retries
or skips. The network observer found no app-originated activity in
801 phone and 747 tablet samples or in the seven focused runs. The
longest gap was 1.132 seconds. These are local touch checks. Hardware,
VoiceOver, keyboard focus, iOS 18 and hosted CI remain separate.

## Retry an unconfirmed save

At `b7d61db` a failed write suggested resetting or deleting data and
included a system error number. Now the result says “Save not confirmed”
and offers **Retry save**. Settings shows the same action below the
feedback controls. A write can fail after the replacement reaches disk,
so the warning makes no claim about which revision survived.

Retry uses the current settings and progress. The player can continue
to play, but closing the game before a successful retry may lose the
changes. Export is disabled until the changes are saved.
Otherwise a first failed write could produce a file with no progress.
A late error from Files cannot displace the save warning.

### Reproduce the recovery

- Run `testEndingNextBoardKeepsUnsavedWinAvailableForRetry` in
  `UnscrewTitleModuleTests`. Win board 1 with staging blocked and retry
  while it is still blocked. The warning and progress must survive the
  second failure and ending board 2. A fresh reader must see no win.
  Unblock, retry and relaunch. The win should now open board 2.
- In `LocalSaveStoreTests`, interrupt confirmation after promotion,
  then retry and export. Discovering a future version on retry must
  leave its bytes and warning intact. Failed loads and deletions must
  keep their own messages.
- For a visual check, use the [disposable fixture](#earlier-win-after-a-failed-save)
  above on a fresh simulator. At standard size, end the second board and
  check the retry action with the write still blocked. At system AX5,
  win the first board in a new fixture. In another, turn off Sound
  effects in Settings. Check the warning and button together, then
  remove only the empty fixture obstruction and tap **Retry save**.
  After relaunch, check the board number or the switch respectively.

### Retry checks on 2026-12-12

Xcode 27.2 (27B52), iOS Simulator 26.0 (23A5287g), iPhone 12 and
iPad (9th generation). From `b7d61db`, the shared shell view and
controller, local store tests and Panel Shift app tests changed.
The [253-file digest](panel-counts.md#integrated-checks-on-2026-12-12)
was `415a7fab4323df0e17c95054949afbd7ff85e664edfc54206e81dd7bbf3d618f`.
`bash scripts/verify.sh <fresh-output>` passed 110 package tests and
all four release checks. Rebuilds differed only in debug-map paths.

The standard-size captures came from the first pass, before moving
the Settings warning and guarding export. That tree had digest
`a371e6389ac028059fe8cbd2495c17aa5b40af24c3de1d2ab79fe758300d7fa9`.
On both devices, ending board 2 left one completion in memory and
no committed file. The result showed the retry action without an
error number or advice to delete the save.

For the AX5 checks, a copy of the final inputs added two temporary
tests to `UnscrewTitleUITests.swift` only. Each used its own UUID
fixture in a disposable simulator container. The host blocked
staging until the warning capture, then removed its empty directory.
Neither the app nor the project gained a fault switch. Both result
screens passed the hit region, description and clipping audit. On
both devices the warning and button were visible together without
scrolling on the result and after scrolling in Settings. Each retry
wrote a file and relaunch restored board 2 or the muted switch.
The extra [iPad Settings audit](mobile-navigation-contact.md#settings-retry-at-the-largest-text-size)
failed on unnamed clipping findings even though the retry worked.
The observer found no app networking during these extra runs, with
a sampling gap of up to 15.063 seconds.

`bash scripts/test-mobile.sh --title UnscrewTitle <fresh-output>` passed
five app tests and five UI tests on each device. The phone needed
[one retry on board 7](mobile-navigation-contact.md#bottom-screw-on-board-7).
The iPad passed without retries. Neither skipped a test. The recorder
found no app-originated network activity in 1,284 phone and 747 tablet
samples. Its longest gap was 2.717 seconds.

On iPhone 12, the same runner selected the six DevelopmentTitle
`SavePersistenceTests` plus the UI cases for settings and progress,
reset and delete cancellation, and export to Files with cancellation.
All nine passed without retries or skips. Restarting the simulator
also preserved the settings and progress. No app networking appeared
in 503 samples. Hardware, VoiceOver, keyboard focus, iOS 18 and hosted
CI remain separate checks.

## Play after clearing progress

In Panel Shift, clear board 1, open board 2, then Pause → Settings.
Confirm Reset progress or Delete local data. Close Settings and press
Play without quitting. Before the fix the menu showed zero completions,
yet Play opened board 2. Clearing it recorded only level-02 and
unlocked level-03. Both real-host tests reproduced this on iPad
(9th generation), including on retry, with no simulator input fault.
The same selection rule was present in Blocky Marty and Few Tiles.

Each puzzle title now chooses the first unfinished board from the
current progress. That makes either clear action start at board 1.
Once the full set is complete, an uncleared replay can still be
restarted on its own board. Clearing that replay advances through the
catalog as before. The change uses the existing save format and the
existing confirmation controls.

On iPhone 12 and iPad (9th generation), the Panel Shift checks
confirmed both actions in Settings. Play opened board 1 without
relaunching. After winning it, the saved completion count was one
and relaunch correctly opened board 2. Both device runs passed seven
app-hosted cases plus the temporary UI case. No cases retried or
skipped, and no app-originated networking appeared in 582 samples.
The widest sampling gap was 2.625 seconds.

The simulator used Xcode 27.2 (27B52) and iOS 26.0 (23A5287g).
The temporary copy matched all tracked build inputs except for the
added UI test. The chooser and its permanent regression tests were
the same as the checkout.

Blocky Marty passed eight module cases and Few Tiles passed ten on
iPad, including their new reset and deletion cases. Neither retried
or skipped. Both confirmed regular Restart holds the current board.
Panel Shift also checked restarting board 2 after completing the set
and wrapping back to board 1.

`scripts/verify.sh` passed all 111 package tests and the unsigned
release checks for all four targets. Release rebuilds differed only
in debug-map paths. iOS 18 runtime, hardware and the full mobile
suite remain separate from these focused checks.

## Finish and replay the Panel Shift set

Clear the first six boards. Relaunch into board 7 at the largest
accessibility text size and clear it through the normal screw
controls. The real-host baseline wrapped to board 1 but the result
never identified the completed set. A test expecting final result
copy failed twice on iPad with no input fault.

A first attempt added a sentence below the generic win message. The
AX5 iPhone capture showed only its first line at the bottom and left
Next board below the viewport. The revised success screen uses
“All 7 boards cleared” and “Replay board 1” in place of the generic
heading, body, and action. It omits the duplicate completion count
while leaving save status and any Retry save action in place. Other
results keep their ordinary labels and any score summary.

On iPhone 12 and iPad (9th generation), the final heading and replay
button fit in the first viewport at AX5. Each title run used the real
17-move solution for board 7, audited the result for clipped text,
small targets and missing descriptions, then pressed Replay board 1
without a scroll. Both devices reopened the initial two screws after
replay and after relaunch. Each relaunch read seven saved completions.

The final iOS Simulator 26.0 runs passed all 16 selected Panel Shift
cases with no retries or skips. All 253 tracked build inputs matched
the checkout. The observer found no app-originated networking in
1,114 samples, with a maximum sampling gap of 2.486 seconds. Xcode
27.2 also completed all 111 package tests and the unsigned release
checks. These simulator checks do not establish hardware VoiceOver
focus, speech, or iOS 18 runtime behavior.

The AX3 success and failure audit for Blocky Marty passed on iPad.
Few Tiles passed on retry. The first run reported contrast on the
app title and unassigned text. Its capture shows an Apple
Intelligence notification over the title. The pixels below the
top 120 points matched the later captures, and the simulator log
showed no input fault. This matches the system banner described
in the [Epic 08 checks](epic-08-release-baseline.md). No audit
exception was added.

## Play and Settings on the large-text menu

Open Panel Shift on iPhone 12 in portrait at AX5 and let the local
save finish loading. Before the change, the menu repeated the game
title and put the instructions above both actions. Play started at
y = 858.3, below the 844-point screen. Both baseline attempts failed
the opening viewport check before touching Play. The simulator log
showed no input fault. The earlier set-replay test reached Play on
relaunch only because its helper scrolled the menu.

The compact accessibility layout makes Play and Settings the first
menu actions after save information. The full original instructions
follow. When the menu heading already matches the title, the visible
title becomes the page heading. Returning to this menu starts at the
top. The menu audits now follow whichever comes last in the rendered
layout, Settings or the instructions.

On iPhone 12 and iPad (9th generation), both controls fit before
scrolling at AX5 with zero, six and seven completed boards. They
also fit after Back to menu from a paused game. The two Panel Shift
UI cases passed on each simulator without retries or skips.
The network observer saw no app-originated activity in 1,242 samples.
The widest sampling gap was 0.948 seconds.

Xcode 27.2 and iOS Simulator 26.0 ran those tests with 253 tracked
build inputs matching the checkout. The unsigned release checks and
all 111 package tests passed. The full mobile suite, hardware
VoiceOver and iOS 18 runtime remain separate checks.

The large-text shell audits and their seeded checks passed on
iPhone for Blocky Marty and Few Tiles. Few Tiles also passed the
default-size shell audit. The new menu endpoint reached the
instructions below Settings in the large-text layout.

### Blocky Marty play contrast at standard text size

The default shell audit reported contrast without an element on
the first Play view. It failed in both attempts on the menu change.
The same report appeared on an untouched copy of `1c756a1` and
passed on that run's retry. The three failure screenshots matched
pixel for pixel below the top 50 points. No input fault appeared
in either simulator log.

The audit also reported contrast on the partially visible control
at row 3, column 1. Its frame ran from y = 794.3 to 871 on a
844-point screen. The existing audit handled that identified
clipped control. The unassigned report remains open as P-15.
Next compare the starting view with a scroll that fully exposes
the bottom row, using the same text size. No exception was added.

## Ordinary results at the largest text size

On iPhone 12 at AX5, launch Panel Shift with a clean test save. Remove
both screws on board 1. Before this change the Next board button ran
from y = 771.7 to 857 on an 844-point screen. The test checks the scroll
viewport inside the top and bottom 44 points of the window. Both
baseline attempts failed that check. The simulator log had no input
fault. Try again fit on the earlier layout at its retained offset.

At compact widths with accessibility text, the result opens at the
top. On an ordinary result the primary action follows the heading and
precedes the explanation. Save status and recovery controls appear
above the result heading.

Run `testResultActionsAtLargestTextSize` in UnscrewTitleUITests. Check
the heading and button frames before pressing Next board. On board 2,
take the bar screw and confirm End board. Check the heading and button
before pressing Try again. Each press reaches board 2 with one saved
win and the bar screw restored. The test reports any use of the scroll
helper as a failure. Compare the `result-success-AX5` and
`result-failure-AX5` attachments on both models.
`testCountsOnLayeredBoardsAndLargestTextRelaunch` verifies reaching
the last board from a fresh save and reopening it at AX5.
`testBoardSevenRecoveryAndReplayAtLargestText` checks every opening
screw, finishes the set and plays board 1 after reopening the app.

### Failed write and relaunch

The supplementary UI case used a scratch copy of the app with an
extra test. At system AX5 on each simulator, it opened a fresh
`UIAutomationFixtures/<uuid>/unscrew` save and put an empty directory
at `save.pending`. Clearing board 1 then showed **Save not confirmed**,
the instruction to retry before closing, and **Retry save**. The
warning and full retry button fit before scrolling. The harness
confirmed that no save had been written, removed its empty directory
and pressed Retry save. The status changed to **Local data saved** and
the full **Next board** appeared without a swipe. After relaunch, menu
progress showed one completed board and Play opened board 2.
The app-hosted `testEndingNextBoardKeepsUnsavedWinAvailableForRetry`
covers the related branch that ends the next board before retrying.

### Local checks on 2026-12-13

Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g), in portrait.
Each model passed seven app-hosted and two selected UI tests from the
checkout and one failed-write case from the scratch copy. No retries or
skips were recorded. The network observer saw no app-originated traffic
in 1,509 samples across these four runs. The widest gap was 2.483 seconds.

The 253 [build inputs](panel-counts.md#integrated-checks-on-2026-12-12)
matched the checkout. The digest was
`04464cdadb8455b57ddff346e329838c258ecf8689927da8dbf3afb7d175d39c`.
The earlier failing run preceded the shell change and the final
heading assertion. The supplementary copy added the fixture test to
the same app inputs. All 111 package tests and unsigned checks for
all four titles passed. The rebuilds differed only in debug-map paths.

Blocky Marty and Few Tiles each passed the focused AX3 result-page
audit and the first win and relaunch case on iPhone 12. The latter
cases assert the score on the result and open board 2 on relaunch.
These four cases passed without retries or skips. The observer found
no app-originated network activity in 486 samples.

The mobile coverage for this change was focused. Full page coverage,
hosted iOS 18 execution, hardware VoiceOver and Full Keyboard Access
remain separate checks.

## Recovery advice and Back to menu after ending a board

On iPhone 12 at system AX5, win board 1 and enter board 2. Take the
bar screw and confirm End board. With one win on record, the old
advice began at y = 665.7 and ended at y = 915 on an 844-point
screen. Both baseline attempts exceeded the test's inset viewport,
whose bottom is y = 800. The simulator trace had no input fault.
The original case could still scroll to the advice and Back to menu.

The new advice is **Finish one panel first.** Read it from the top
of the result. At compact widths with accessibility text it follows
Try again. On iPhone 12 at AX5 with a saved win, one swipe brings
Back to menu into view alongside the advice. On iPad (9th generation)
the advice and both actions fit on entry. Compare
`result-failure-AX5` and `end-board-result-saved-AX5-advice`.

The standard-size test fills the rack on board 2 after one win.
The AX5 tests end board 1 after a move and board 2 after one win.
Each checks the result for clipped text, rechecks full frames after
any scroll, and presses Back to menu. The menu shows the same saved
progress and Play opens the correct board with an empty rack. A
direct press parks the restored screw and enables Undo.

### Local checks on 2026-12-13

On Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g), one
standard-size and two AX5 cases passed on each geometry. The system
size was read back before and after each run. All six cases passed
without retries or skips. The observer saw no app-originated
network activity in 792 samples. All 111 package tests and the
four titles’ unsigned release checks passed.

Both final runs matched the 253 tracked build inputs. The
[digest](panel-counts.md#integrated-checks-on-2026-12-12) was
`36b76476c17aed43ee6e327d6553fccba22cd9fc03b48f330a259574c56c26bb`.
The phone baseline used the app inputs from `08f3a15` with the
new test checking the original advice. Hardware VoiceOver speech
and keyboard focus remain open.
