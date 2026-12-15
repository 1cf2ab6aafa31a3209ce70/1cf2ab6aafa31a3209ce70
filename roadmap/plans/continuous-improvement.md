# GameCore work log

Resume from the first ready item here. [Roadmap](../../ROADMAP.md) governs
epic order and acceptance. [Polishing](../polishing.md) owns deferred work.
Keep this log short enough to read before opening Xcode.

## How to continue

1. Check the branch, working tree, open PRs and latest results. Reproduce the most
   important open player problem or pick the next missing behaviour in the
   current epic. Prioritize lost progress, impossible levels, inaccessible
   actions and confusing first runs. Work on one observable outcome at a time.
2. Record the expected player experience, then make the smallest complete
   change. Pair a rules change with a replay or negative test. For a visual
   change examine the actual screen on phone and tablet, including a stress
   case such as large text, an interruption or a dead end.
3. Run [the applicable checks](../../CONTRIBUTING.md). Capture the input,
   result, source and any unverified case below. Keep each change and its
   checks together in focused commits. A failed check stays open.
4. Turn a finding into a reproducible case and rank it against the queue.
   Record a concrete next action even on failure. If blocked, record what
   would unblock it and take independent work. Revisit an unchanged blocker
   only when new evidence is available.

Use focused subagents for independent review, rules exploration and fixes
in separate files. One integrator checks the combined changes, runs the
simulators one device at a time and records the outcome. Use a fresh output
directory for each run. Compare inputs before relying on an earlier result.
Finish every run with the [cleanup check](#cleanup-after-each-run), including
failed or interrupted runs. Check for unfinished cleanup when resuming.

After the current epic passes its gates, continue in roadmap order. After
Epic 12, use the polishing list and repeat first play → mistake → recovery →
finish → relaunch across the titles. Add work for observed friction or
missing functionality. Avoid speculative redesigns and duplicate entries.
Keep reversible choices provisional. Preserve the offline, original-content
and hardware release requirements. Publishing and distribution are separate
decisions.

## Deliver each change

Start each independent improvement on a fresh branch from the current
`origin/integration/first-party-foundation` per [Contributing](../../CONTRIBUTING.md#changes-and-ownership).
Use a separate worktree if the checkout is busy. Resume unfinished work on
its existing branch and review. If a change depends on an open review, take an
independent item first to avoid duplicating its commits.

Review the full diff against the target. Push only the work branch to the
GitLab repository configured as `origin` and open a merge request against
integration. Give each cohesive change one bullet, even when it spans
several commits. Include the checks run, evidence and remaining limits. Link the
merge request in the run report, verify its head and CI results, and follow up
on failures there. Leave it open for review unless the owner requests a merge.
After a merge, verify the included head and fast-forward the local integration
branch when safe. Promotion to `main` is separate.

Use `github-for-macos-workflows` when a change needs GitHub’s hosted
macOS runners. Before syncing those changes to GitLab, verify the Mobile
validation push run for the exact integration commit. The integration run
also checks iOS 18 on both geometries. A PR run alone skips those jobs.
Historical GitHub pull requests and CI runs remain linked in the work log.

## Cleanup after each run

1. Start with a fresh, private directory such as `mktemp -d /tmp/gamecore.XXXXXXXX`.
   Record the source revision and the exact output paths. Use explicit
   SwiftPM `--scratch-path` and Xcode `-derivedDataPath` directories for
   focused checks. Write logs and `-resultBundlePath` outside those directories.
2. Wait for the run's builds, tests, retries and captures to finish. Keep
   original `.xcresult` bundles, logs, inventories, source and runtime details,
   unique captures, failure diagnostics and any inputs needed to reproduce a
   failure. Keep evidence cited in reviews or audits in a durable location.
   Remove redundant exports only after matching their contents byte for byte
   against a retained copy or a fresh export from the original result.
3. Inspect the exact scratch paths and check for open files. Reclaim only
   idle, reproducible outputs owned by this run. For `verify.sh` these include
   `core`, `platform`, the individual content caches and the four derived data
   directories. For mobile tests check the per-title `build` directory. Check
   inside each for evidence first. Leave uncertain paths, links, other runs,
   shared caches, research and user files alone. Never sweep by age or prefix.
4. Only shut down and delete disposable simulator IDs created by this run.
   Preserve manual devices, apps, saves and launch helpers. If an installed
   app could depend on a build path, keep it until a cold launch succeeds
   with the path moved aside on an isolated test device. Restore the path
   on failure. Check that manual sessions remain available without restarting
   them or replacing their builds.
5. Record space reclaimed, evidence kept, simulator status and any deferred
   cleanup with the run's result. If interrupted, recheck ownership and use
   before resuming cleanup. Skip deletion when either is unclear.

## Queue

| ID | Player outcome | Evidence needed |
| --- | --- | --- |
| 10.24 | Read accurate counts during Board 7 Undo | On the final board undo the newly revealed Plus. Both hosted geometries saw “1 settling” before the test expected the restored layout. Check both the moving and settled states and when the screw can be pressed. |
| 10.25 | Read Music while scrolling Settings on iPad | Inspect both standard-size contrast reports from hosted job 152101187440 against the actual navigation bar and switch positions. Keep the audit enabled. |
| 10.5 | Verify the Epic 10 exit criteria at the minimum runtime | The local gates and mocked runner preflight passed. Run the iOS 18.0 checks for all titles on both geometries when a compatible runner is available for the reviewed inputs. Reconcile the result with the [epic criteria](../epics/10-unscrew-title.md). |
| 10.26 | Finish hosted Panel Shift playthroughs | Both geometries on PR 44 exceeded the 1,800-second suite limit. Compare completed cases, retries and time per case on each device before changing the schedule. Retain the existing audit coverage and per-case limits. |
| 10.5a | Measure Panel Shift on a host that stays quiet through play | The rehearsal pilot completed. Repeat timing when there is evidence that the host can stay within the measurement limits during XCTest. Qualify both geometries before recording the full title matrix. |
| 10.22 | Keep Undo still while recovering on iPad | Compare Board 5 at AX5 after Bar 2, Plus 5 and Plus 15, then Undo. The warning grows from one line to three. Keep the Undo target and rack steady through repeated presses, preserving full-size guidance and the phone layout. |
| 12 planning | Verify that restarting restores the excavation | The [restart comparison](epic-12-restart-check.md) is ready. After Epic 10 exits, calibrate both geometries, run the existing five-restart workload before and after scene reuse, and check that the rendered tile and marker reset. |

## Evidence

### 10.23 · Read the selected material in Settings · 2026-12-14

The default-size iPhone 12 audit in [PR 41](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49411500687/job/152087805225)
and [PR 42](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49415284255/job/152101187455)
reported Dynamic Type on the two separate text elements in the Materials
link and contrast on the selected name during scrolling. The picker
itself passed. Both suites ran out of time. The second retained an
unfinished result with a readable simulator log. The local baseline
passed with a transient contrast report, so the persistent hosted
failure still needs a rerun on iOS 26.5.

At `9354d8b` the native labeled row places the name alongside Materials
when there is room and stacks it at accessibility sizes. The audit now
requires the entire link to be visible and tappable and checks its
label and value separately. No audit exceptions changed.

Xcode 27.2 (27B52), iOS 26.0 (23A5287g), portrait. The row grew from
52 points to 223 on iPhone 12 and 161 on iPad (9th generation) at
DEBUG AX5. Both sizes showed the full name. All four phone checks
passed, including all four finishes and persistence. The tablet passed
three directly. The standard audit passed on one retry after a report
of inaccessible text with no element or frame. The capture and touch
logs did not identify a cause. Spoken VoiceOver remains unchecked.
All 44 GamePlatform tests, generation and foundation checks passed.
All 273 build inputs matched the tested snapshot.

Cleanup reclaimed 1.19 GiB of idle builds and verified duplicate exports.
The local `panel-shift-hosted-phone` folder holds four original local
results, hosted iPhone evidence, logs, captures and input inventories.
Both test devices were retired and both manual sessions kept their
original processes. Nothing was deferred.

Next investigate 10.24 and 10.25 from the [hosted tablet run](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49415284255/job/152101187440).
Separately check whether all 33 UI cases can finish within the runner's
1,800-second suite limit once the failures and retries are addressed.

### Starting point

The starting point is integration `1705064`, promoted unchanged to main
`9dad941` ([hosted checks passed](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39760602665)).
Epics 09A and 09B are closed for rules, levels and play. Few
Tiles scoring remains proposed under ADR-011. It does not block Epic 10.

### 10.1 · Panel rules and opening set · 2026-12-12

At `bbb7c37`, Swift 6.4.2 on arm64 macOS passed
`swift test --package-path Games/UnscrewContent` (6 tests) and
`swift run --package-path Games/UnscrewContent UnscrewContentValidator`
(6 boards). The validator replays each solution. Tests cover a full rack,
illegal moves, exact undo, bad geometry, missing assets and progression.
On board 5, a lower screw can occupy a newly vacated cell. Keep both
panel and cell in the UI action identity to prevent stale input (10.2).

### 10.2 and 10.3 · First play and recovery · 2026-12-12

The title and test inputs in the final simulator run match `9125aa4`.
Xcode 27.2 (27B52), iOS Simulator 26.0 (23A5287g), iPhone 12 and iPad
(9th generation) both passed three app-hosted and three UI tests without
retries or skips. The network observer saw no app-originated activity
during these flows. The [accessibility record](../../Games/UnscrewTitle/ACCESSIBILITY.md)
describes two fixed findings and the remaining coverage. Screenshot review
put 10.3b first. Pause and End board look equally prominent, and only Pause
preserves the attempt. The other puzzle titles use the same pair of controls.

The first `bash scripts/verify.sh` run passed the other titles but failed
Panel Shift's notice check. An edit between its two builds also invalidated
the comparison. After fixing the record and freezing the source, fresh
Panel Shift simulator Debug and Release builds and two unsigned iOS Release
builds passed. The project, foundation, privacy, bundle, capabilities,
localization, provenance and reproducibility checks passed on that rerun.
Only debug-map paths differed. The full script still needs a single run
on the final epic revision. Minimum-runtime, hosted and device coverage
remain open for Panel Shift.

### 10.4a · Opening choices · 2026-12-12

At `164b197`, all seven Swift package tests passed. Reproduce the analysis
with `swift test --package-path Games/UnscrewContent --filter PanelChoiceTests`.
The search visits each reachable set of removed screws once. Rack order
changes the presentation only. Each state must offer distinct screw targets
or a terminal outcome, and undo must exactly restore each unfinished move.

| Board | Reachable positions | First moves needing undo to win | Cells |
| --- | ---: | ---: | --- |
| 1 | 4 | 0 of 2 | — |
| 2 | 10 | 1 of 3 | 10 |
| 3 | 16 | 0 of 4 | — |
| 4 | 92 | 0 of 6 | — |
| 5 | 368 | 2 of 9 | 2, 22 |
| 6 | 588 | 6 of 9 | 0, 2, 4, 20, 22, 24 |

The search counts legal choices. Player behaviour still needs observation.
The bar-first mistake on board 2 now has a specific recovery hint.
The original board 6 is now board 7 after the legibility and difficulty pass.

### 10.3b · Pause and End board · 2026-12-12

At `217118e` Pause acts immediately. End board asks first in all three games.
Cancelling preserved moves and Undo. The [audit](../audits/board-actions.md)
records the contrast fix, simulator failures and fresh runs. All 105 package
tests, four release builds and their checks, and 86 app and UI tests across
the three games passed on the recorded inputs. The phone and tablet runs
used iOS Simulator 26.0. No app-originated network activity was observed.

### 10.4b and 10.4c · Overlap, Undo and difficulty · 2026-12-12

`63fe528` added a board between the last two puzzles and preserved prior
achievement IDs. The three boards each start with nine available screws.
Seven, five and three of those choices respectively can lead to a win
without Undo. All nine content tests passed. Exhaustive search agreed
with the recovery hint across 1,540 positions. `8ec0e50` exposes counts
visually and on each available screw. See the [audit](../audits/panel-counts.md)
for input identity, device coverage, compatibility and open questions.
The earlier six-board table uses the original board numbers.

All 107 package tests and all four titles' release checks passed. On iOS
Simulator 26.0, eight Panel Shift tests passed on iPhone 12 and the same
eight on iPad (9th generation), without retries or skips on the successful
runs. No app-originated networking was observed. Two earlier attempts
stalled at launch or boot. Grayscale screenshot review found the iPhone
Pause placement and small marks at AX5 now in the queue.

### 10.5a · Baseline recorder · 2026-12-12

At `af1c3c8`, the schema 2 recorder requires a passing interaction and
samples from the selected renderer. The default matrix of four titles on
two geometries passed with mocked commands. The probe compiled and the
negative cases rejected missing measurements and skipped play. A live
baseline is still open. SwiftUI callback timing includes idle periods and
does not measure tap latency or displayed frame rate.

On 2026-12-13 a Panel Shift run at `2536503` completed both
geometries on Xcode 27.2 and iOS Simulator 26.0. The 12-CPU host's
one-minute load rose from 4.83 to 164.42. These are diagnostics from
a loaded host. Keep 10.5a open and defer the all-title comparison.

| Device | Median process launch (five repeats) | Display-link p95 | Process footprint peak |
| --- | --- | --- | --- |
| iPhone 12 | 438.09 ms | 17.96 ms (1,260 intervals) | 48.99 MiB |
| iPad (9th generation) | 435.56 ms | 17.83 ms (1,197 intervals) | 45.67 MiB |

Each geometry passed one gameplay test. Raw logs identify six launch
processes and one gameplay process per device. The longest phone
launch was 2,395.89 ms, with most of the time before the first probe
log. The unsigned release payload ZIP measured 455,244 bytes. The
recorder digest was
`4fb16937cb19abd2869cf5621299b62a86856b1541e643a6eec8f5998ed4193b`
across 263 inputs. Only the pre-existing local marker was untracked
at run start.

A retry at `1c756a1` started at one-minute load 1.69 and ended at
82.56. Both Panel Shift interactions passed, with verified callback
p95 measurements of 17.58 ms on iPhone and 18.05 ms on iPad. The
quiet-host matrix remains open. An initial idle reading alone did
not describe the conditions during the run.

#### Post-install settling · 2026-12-13

At `159efad`, one-minute load on the 12-CPU Mac reached 76.78 by
the phone simulator’s install completion. It peaked at 101.14
during settling. CPU idle fell to 0% during boot. At cleanup, load was
33.17 and the last complete interval was 64% idle.

The local preflight used four-second `iostat` samples and discarded
the cumulative first row. It waited 120 seconds for two complete
intervals with at least 70% CPU idle and one-minute load at most 12.
These were diagnostic thresholds for this host. The wait ended
before the game launched. The owned simulator was deleted and the
timing matrix stays open. Use the fixed revision mobile suite for
the next acceptance pass.

#### Sustained measurement after settling · 2026-12-13

At `fff5e89`, the longer post-install check reached its launch threshold
on both geometries. It waited for two whole four-second intervals with
at least 70% idle and one-minute load at most 12. The launch and play
checks used a 50% idle minimum and the same local load ceiling.
The table uses whole sampling intervals.

| Device | Post-install wait | Peak load during launches | Play peak load | Play minimum idle |
| --- | ---: | ---: | ---: | ---: |
| iPhone 12 | 178.7 s | 11.61 | 52.57 | 22% |
| iPad (9th generation) | 198.3 s | 10.16 | 16.86 | 40% |

Both interaction tests passed, with six unique launch processes
and one gameplay app process per geometry. The probe recorded five
repeat launch samples after the first launch following install. The
largest gap between host samples was 4.02 s. The run used Xcode
27.2 (27B52) and iOS Simulator 26.0 (23A5287g). Its 263 recorder inputs
hash to `13c53bbab6d92c79c5e87135f107b4771cd2fd5fe91989e2e9285a45961f1270`.

The launch phase met the local criteria and the gameplay phase
exceeded them. The host check retained `loaded-observations.json`.
Keep quiet-host timing and the cross-title comparison open. Run the
Epic 10 exit checks while sustained quiet conditions are unavailable.

### 10.3d · Pause without scrolling past the legend · 2026-12-12

Pause now sits with the board number and wraps below it on a narrow
screen. On boards 5–7 the full button was visible at standard size.
It also stayed in view after a wrong opening on board 7 at AX5. The
recovery hint and Undo survived Pause and Resume. End board stays last.
All 107 package tests and four titles' release checks passed. All eight
Panel Shift tests passed on each of iPhone 12 and iPad (9th generation),
iOS Simulator 26.0. The [audit](../audits/board-actions.md#pause-placement-checks)
records the inputs, checks and limits. The AX5 phone needed a swipe to
reach Resume, making 10.3e the next action.

### 10.3e · Resume without scrolling · 2026-12-12

At standard size and AX5, the complete Resume button now appears above
the frozen board. Removing the bar screw, pausing and resuming preserved
the mistake and Undo. The full title appeared after starting from a
scrolled menu. Both iOS 26.0 simulators passed eight Panel Shift tests
and three navigation tests each. Both other puzzles passed focused
iPhone audits after a short swipe in the test helper was fixed. All
107 package tests and four titles' release checks passed. See the
[audit](../audits/board-actions.md#resume-before-the-board) for the
earlier failures and manual focus checks. In `paused-06-AX5-resumed`
the iPhone still separates the Undo hint from its action. Try 10.3f next.

### 10.3f · Undo beside the warning · 2026-12-12

On the iPhone 12 at AX5, Undo now shares a row with Pause. The iPad
(9th generation) kept Undo by the rack. On both, a direct press after
Resume restored the bar screw on board 7. A direct press cleared a full
rack warning on board 2. All nine openings worked after [reducing the
padding](../../Games/UnscrewTitle/ACCESSIBILITY.md#undo-beside-pause)
to fix two failed presses on the middle screw. The bottom row can still
require scrolling on iPhone.

With the board view and UI test changed from `bef5d91`, Xcode 27.2 ran
`bash scripts/test-mobile.sh --title UnscrewTitle` on iOS Simulator 26.0.
Both devices passed three app tests and five UI tests without skips or
retries. No app network activity was observed. Hardware and focus checks
remain open. Next, compare the small legend marks at AX5 in 10.4d.

### 10.4d · Read the six panel marks · 2026-12-12

On board 7 at AX5, the [legend symbols](../../Games/UnscrewTitle/ACCESSIBILITY.md#legend-at-the-largest-text-size)
now grow with their counts. All six were distinct in grayscale across
two swipes on iPhone 12 and one on iPad (9th generation). Removing the
hexagon and star exposed the right plus screw and changed the covered
count from two to one. The standard layout matched `3ac7f89`.

With the board view and both test files changed from that revision,
`bash scripts/test-mobile.sh --title UnscrewTitle` passed four app and
five UI tests per device without retries or skips on Xcode 27.2 and
iOS Simulator 26.0. No app network activity was observed. The longest
phone sampling gap was 14.9 seconds. Hardware speech and grayscale
remain open. Next, check the native End board alert at system AX5 (10.3c).

### 10.3c · Read the full End board warning · 2026-12-12

On iPhone 12 at system AX5, the native alert hid the last word while both
choices remained tappable. The [shorter warning](../audits/board-actions.md#native-confirmation-at-system-text-sizes)
fit on phone and iPad 9 in Panel Shift at AX5 and the other two puzzles
at AX3. Ending the next board after a failed save preserved the first
win in memory. Retry saved it and relaunch restored it.

All 20 Panel Shift tests, seven focused runs, 107 package tests and
four release checks passed locally. Few Tiles on iPad needed one retry
after a system banner covered its title. Hardware and keyboard checks
remain open. Next, make retry clear after a failed write (10.3g).

### 10.3g · Retry a failed save · 2026-12-12

The result and Settings now offer [Retry save](../audits/board-actions.md#retry-an-unconfirmed-save)
after a write error. Export stays unavailable while changes are pending.
On both simulators, retry and relaunch restored the first win and a
muted sound setting. The iPad Settings clipping audit remains open.

All 110 package tests, four release checks, 20 Panel Shift cases and
nine selected iPhone persistence tests passed. One phone case needed a
retry. The recorded contact landed at the bottom edge, with the screw
out of view. Next, check full target visibility before the press (10.3h).

### 10.3h · Reach the bottom row on board 7 · 2026-12-12

At AX5 the [bottom triangle](../../Games/UnscrewTitle/ACCESSIBILITY.md#bottom-row-on-board-7)
now fits above the phone edge. Both simulators accepted all nine
opening moves and restored each screw with Undo without scrolling.
The new [clipping audit](../audits/mobile-navigation-contact.md#bottom-screw-on-board-7)
caught a longer accessibility label. The explanation is now a hint.

On the modified `f3f6803` tree, all 20 Panel Shift cases passed on
iPhone 12 and iPad 9 combined, plus three focused runs, including both
devices at system AX5. No retries, skips or app networking were observed
on the final inputs (Xcode 27.2, iOS Simulator 26.0). The full rack and
legend still need scrolling on the phone. Hardware and focus checks
remain open. Next, isolate the iPad Settings clipping reports (10.3i).

### 10.3i · Read the Settings warning on iPad · 2026-12-13

Setting the native sheet to page size keeps the full warning and Retry
save visible under Feedback on iPad at AX5. The old layout hid the
button below the scroll edge. Keeping the page size at standard text
sizes also works when a player increases text size while the sheet is
open. Retry restored the setting after relaunch on both simulators.

The [Settings comparison](../audits/mobile-navigation-contact.md#space-for-the-settings-warning)
records the failed baseline, unfiltered clipping checks and verified
swipe dismissal. All 22 Panel Shift tests, 110 package tests and the
release checks passed. One Blocky Marty Pause audit passed on retry
and is tracked as P-14. The iPhone still needs a scroll at AX5.
Address that next (10.3j). iOS 18 runtime, hardware VoiceOver and Full
Keyboard Access remain unverified for this change.

### 10.3j · Find Retry save on iPhone · 2026-12-13

In compact Settings at accessibility text sizes, a failed save now
brings the warning and Retry save into view. The form keeps the
warning after Feedback. On iPhone 12 at system AX5, the whole warning
fit alongside Retry without a gesture after the failure and when
reopening Settings. Scrolling back reached Sound effects again.

The [phone and tablet checks](../audits/mobile-navigation-contact.md#finding-retry-save-on-iphone)
confirmed that retry saved the muted preference and relaunch restored
it. The simulator clipping, hit region and element description audit
passed on iPhone with the warning visible. All 44 GamePlatform tests
and four selected Panel Shift UI cases passed. The full release gates
remain open for milestone closure, along with hardware focus and the
iOS 18 runtime check. Next, record Panel Shift timing on a quiet host
(10.5a).

### 10.3k · Start on the first board after clearing progress · 2026-12-13

After clearing progress mid-board, all three puzzles now use the saved
progress to decide where Play begins. In Panel Shift the old path could
show zero completions yet keep board 2. Resetting or deleting data
now opens board 1 immediately on the next Play. A regular Restart
continues to replay the current board.

The [reset reproduction](../audits/board-actions.md#play-after-clearing-progress)
records the failed baseline, the phone and tablet checks, and the
relaunch result. All 34 selected simulator cases, 111 package tests,
and the unsigned release checks passed. The host was busy when this
run began, so the live timing baseline remains open (10.5a). The next
independent playthrough should cover the last board and make the wrap
back to board 1 clear in the game (10.5b).

### 10.5b · Complete and replay the Panel Shift set · 2026-12-13

The last win now shows **All 7 boards cleared** and **Replay board 1**.
The first layout placed the new message after the ordinary win text
and pushed replay below the phone viewport. The revised layout
keeps completion and replay in view together at AX5.

The [full-set checks](../audits/board-actions.md#finish-and-replay-the-panel-shift-set)
cleared all seven boards, pressed replay without scrolling, and
confirmed seven completions after relaunch on both simulators. Sixteen
Panel Shift cases, 111 package tests and the unsigned release checks
passed. Next run the complete mobile suite on a fixed revision and
check the remaining accessibility cases (10.5). The timing matrix
still needs a quiet host (10.5a).

### 10.5c · Reach Play and Settings at the largest text size · 2026-12-13

On iPhone at AX5, Play started below the screen even on a fresh
launch. The compact menu now places Play and Settings ahead of the
instructions. The title doubles as the menu heading when their
text matches. Save status and recovery actions appear first.

The [menu viewport check](../audits/board-actions.md#play-and-settings-on-the-large-text-menu)
checks both actions before any scroll on the fresh menu, two saved
relaunches and the return from Pause. It opens Play and Settings
using direct contact. The full instructions remain on the page.

All four focused Panel Shift cases, 111 package tests and the
unsigned release checks passed. The standard-size Blocky Marty
play contrast report also reproduced before this change (P-15).
Verify the ordinary result buttons at AX5 next (10.5d), then the full
mobile and accessibility checks. Keep timing open until the host
stays quiet during measurement.

### 10.5d · Continue from an ordinary result at AX5 · 2026-12-13

At `d7cc2a8`, the result heading and **Next board** or **Try again**
fit before scrolling on iPhone 12 and iPad (9th generation). Each
action opened board 2 with one saved win. Both full-set checks also
reached replay and reopened with seven completions.

The [result audit](../audits/board-actions.md#ordinary-results-at-the-largest-text-size)
records the clipped baseline and the system AX5 check with a blocked
write. Retry save restored the first win after relaunch on both
simulators. All 20 focused Panel Shift checks, 111 package tests and
four titles' unsigned release gates passed. Next cover rapid input
and interruption when releasing a layered screw (10.5e). Complete
the remaining mobile and accessibility checks for Epic 10.

### 10.5e · Identify screws after a panel releases · 2026-12-13

At `6344c07`, the board names newly exposed screws when a
panel comes off. On board 7 a large-text prompt fits above the
board. Its accessibility hint names the marks, and releasing
the panel requests a VoiceOver announcement. Undo restores the
earlier reveal and rack state.

The [reveal audit](../audits/panel-counts.md#reveal-feedback-after-a-panel-releases)
records the iPhone comparison and the same-cell input, background
and Resume checks on both simulators. All 28 Panel Shift cases,
two focused viewport checks, 111 package tests and unsigned
release checks passed. VoiceOver speech and the exact interruption
window during the animation remain open.

Next check the recovery explanation and Back to menu after ending
a board (10.5f). Finish Epic 10 with the full mobile matrix and a
quiet-host recorder run.

### 10.5f · Read the recovery advice after ending a board · 2026-12-13

At `2185595`, **Finish one panel first.** fits below Try again
in the opening iPhone 12 viewport at AX5 with one saved win.
After ending a board, Back to menu preserves completed progress.
Play opens a fresh attempt and the first screw accepts a press.

The [result audit](../audits/board-actions.md#recovery-advice-and-back-to-menu-after-ending-a-board)
records the clipped baseline and six focused passes across phone
and tablet at standard size and system AX5. All 111 package tests
and four titles’ unsigned release checks passed. The full mobile
matrix and interactive device checks remain open.

Next measure post-boot settling before recording Panel Shift
timing (10.5a). Run the full mobile checks on a fixed revision
while timing conditions are unavailable.

### 10.5g · See the rack and board together in landscape · 2026-12-13

At `f02488c`, short landscape screens show a smaller Panel Shift
board. On iPhone 12, the whole board 2 and its rack fit together
after scrolling. The case parks a Plus, rotates, uncovers the Bar
screw, and rotates back to Undo. It checks the rack, layout and
available moves in both orientations.

The [landscape audit](../audits/panel-counts.md#see-the-rack-and-board-together-in-landscape)
records the baseline viewport failure and eight passing focused
cases on phone and tablet at standard size and system AX5.
All 111 package tests and the unsigned release checks passed.
Next run the full fixed-revision mobile suite and check the Epic
10 criteria. The post-install pilot ended before the game launched
and timing remains open (10.5a).

### 10.5 · Fixed-revision mobile suite · 2026-12-13

At `7b1cb09`, Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g)
passed 162 app-hosted and UI cases on iPhone 12 and iPad (9th generation).
Each geometry passed 15 Panel Shift, 28 Practice, 17 Blocky Marty and 21
Few Tiles cases. No tests retried or skipped. The network observer found
no app-originated activity in these flows. Practice restored the same
fixture after shutting down and booting each device, verified its
unchanged save bytes, and removed the test fixture.

The recorded suites share the same 253 tracked build inputs (aggregate
SHA-256 `27ea1f16bee30455e3a6c6e2dca6b317143ad482141b9dcd0d97db73f4ed3804`). All 111
package tests and all four unsigned release checks passed on that source.
Panel Shift cleared the full seven-board set, replayed board 1, and
restored seven completions on relaunch. The remaining [Panel Shift
accessibility checks](../../Games/UnscrewTitle/ACCESSIBILITY.md) include
page audits and a seeded failure. Minimum-runtime and hardware checks
remain open, as does quiet-host timing (10.5a).

### Panel Shift materials · 2026-12-13

**Settings → Materials** is available from the menu and Pause. The
four finishes cover the board, panels, screw heads, rack and legend.
FutureMechanics keeps the original look. WoodCarpentry uses wood grain
and brass, Twigs&Berries uses sprigs and fruit, and SteelMagnolia uses
brushed metal and engraved flowers. The six panel marks still identify
the matching screw, panel and legend entry.

The setting shares Panel Shift’s offline save. Old saves open with
FutureMechanics. Changing materials takes effect on resume and keeps the
parked screws and completed boards. Reset progress keeps the preference.
Delete local data restores the default. An unrecognized identifier uses
FutureMechanics and survives edits to other preferences.

On iPhone 12 and iPad (9th generation), 11 focused cases per device
passed on iOS Simulator 26.0 (23A5287g) with Xcode 27.2 (27B52).
The largest-text phone capture showed breaks in the middle of the
names. With word boundaries supplied by the title, the selection and
largest-text cases passed again on both devices. The final untouched
board 2 matched the `7b1cb09` capture pixel for pixel below the
status area. Each device captured four distinct finishes with the
same Plus screw parked. No tests retried or skipped, and no app
network activity was observed during the runs.

At `fe249e5`, the final run matched 253 tracked build inputs (aggregate
SHA-256 `da9b74464b1ce5f7e94b8678333773b57e1040b6e8c6c5148d054b3abe2bf67f`).
All 112 package tests and all four unsigned release checks passed.

### 10.5 · Read the full-rack legend · 2026-12-13

On board 2 at standard text size, the iPhone audit repeatedly reported
visible text with no matching accessibility element. The failure
capture shows the full legend and no system banner. Exposing each
panel’s name and counts resolved that report, but the text scaling
audit then reported the legend when enlarging the text. The legend now
keeps the same entries mounted while it changes columns and wraps.
The standard iPhone audit passed with no findings after that change.

The audit fills the rack with Bar and Plus, reads both legend entries,
and checks that Undo frees a slot. It starts at the top and checks
overlapping viewports through End board. A disposable fixture proves
the same audit reports an unlabeled 20-point control. The unsigned
Panel Shift Release bundle and capability checks passed, and the
Release binary excludes the seed.

On iOS Simulator 26.0 (23A5287g) with Xcode 27.2 (27B52), both iPhone 12
and iPad (9th generation) passed four cases without retries or skips.
The full-rack audit reported no findings at standard text or the
DEBUG AX5 size. Both seeded runs reported a missing description, and
both Board 7 runs verified the fully covered Plus legend entry before
finishing and replaying the set. No app network activity was observed.
The final run used `90e23a2` plus this change, matching 253 tracked
build inputs (SHA-256
`fb5cbdb95c16e9865d6f0ac0574518701bd523434b4afd4a627b1d0352aec78c`).

Next audit the unseeded menu and the Settings and Materials pages at
both sizes. Start with each page’s first control and use the active
sheet viewport to reach Delete local data and SteelMagnolia. Then cover
ordinary play, Pause and result pages before reviewing the epic exit
criteria. Keep keyboard, VoiceOver speech and minimum-runtime checks
separate from the simulator audit.

### 10.5 · Read Settings and local-data disclosures · 2026-12-13

The original iPhone AX5 audit stopped partway through the long export
paragraph on both attempts. Reset, Delete and Materials were beyond
the captured viewport. The storage notice also exceeded the sheet’s
visible height, and scrolled text showed through the navigation bar.
Separate storage and export rows keep the backup, Files transfer and
retention details available in shorter blocks. The former export row
was 1,023 points tall in a 727-point viewport. The tallest new export
row measured 465 points. Settings now uses an opaque bar background
and a primary-colored language value.

The unseeded regression checks the menu through its last item, all six
disclosure rows and all three local-data buttons. It checks the selected
material, audits through SteelMagnolia and returns through Back and
Done. Settings audits retain the iOS 26 S-2 and S-3 reports alongside
direct viewport checks at standard and largest text sizes.

Both Panel Shift cases passed on both simulators with Xcode 27.2
(27B52) and iOS Simulator 26.0 (23A5287g). At standard size both
geometries passed on the first attempt. At DEBUG AX5 each passed
on retry after an unassigned element-detection report in the Settings
sheet. The first-attempt captures are retained and no input fault
matched either report. The menu and Materials had no findings on the
passing attempts. All nine Settings rows were fully visible during
each scan. No app-originated network activity was observed.

The Panel Shift run matched 251 tracked build inputs on the change
from `2a1a05b` (SHA-256
`d7dcd79bd3914115a270e55631f85ba2db75de12a242a9ac19448e9d68f8be1f`).
The two other titles’ audit test files were updated separately
after the Panel Shift build. All 112 package tests and all four
unsigned release checks passed.

Few Tiles passed its standard-size shell audit on both geometries.
The iPhone Practice tests passed native Files cancellation and the
reset and delete flows, including their cancellation checks.
Blocky Marty passed its iPad shell audit. Its iPhone audit reported
no unexpected Settings findings and still failed on the tracked
play-page contrast report [P-15](../polishing.md). Both attempts
matched the prior failure screenshots pixel for pixel below the
status area. None of the compatibility runs observed app-originated
network activity.

Next audit ordinary play, Pause and both result pages on the two
geometries. Keep the unresolved Settings report, device accessibility
and minimum-runtime checks open.

### 10.5 · Read Undo from the opening board · 2026-12-13

The first unseeded iPad audit at standard text size reported disabled
Undo on both attempts. Both screenshots show the same gray lettering
and arrow on the pale capsule. Solid rendered samples measured 3.97:1
contrast, with no simulator input fault. A darker label and a neutral
capsule signal disabled Undo with readable text. Undo stays in the
same position and becomes available after the first screw. The final
captures measured 7.70:1 on each device at both text sizes.

The [Play and results check](../../Games/UnscrewTitle/ACCESSIBILITY.md#play-pause-and-ordinary-results)
audits through End board and each Back to menu button. It resumes the
parked screw, saves a win, advances and retries the ended board with
the win intact. It verifies the remaining screw is hidden from
accessibility while paused.

On Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g), six cases
passed across iPhone 12 and iPad (9th generation). The iPad AX5 case
passed on retry. Its first attempt reported unassigned text after an
Apple Intelligence banner was captured over the result title. The
finding screenshot after the banner went away matched the passing
result. All 16 page audits had no persistent findings on their passing
attempts. No app-originated network activity was observed.

The iPhone AX5 result audit logged a contrast report while Back to
menu was cut by the scroll edge. The report cleared when the whole
button was in view. The full logs retain both observations.

The final simulator build matched 253 tracked inputs from `137703c`
plus this change (SHA-256
`63373b105d58204524c875bc8d0b3bf08e2c7efd7e8c4229603aa5ba24ebd2d2`).
Two unsigned Panel Shift Release builds passed required-reason,
bundle, capability, localization, provenance and reproducibility
checks. The reproducibility difference was limited to debug-map paths.

Next, check whether the opening lesson keeps the remaining screw and
the occupied rack in view at AX5 after the first move. Device focus,
VoiceOver speech, minimum-runtime execution and quiet-host timing
remain open.

### 10.5 · See the first screw enter the rack · 2026-12-13

On iPhone 12 at DEBUG AX5, the second instruction wrapped to four
lines at `f0c45fc`. It moved the remaining screw down 62 points and
pushed the occupied rack below the usable viewport. Undo brought the
opening back. On iPad (9th generation), the rack was fully visible
and the remaining screw stayed in place in all three captures.

The [opening lesson](../../Games/UnscrewTitle/ACCESSIBILITY.md#first-move-at-the-largest-text-size)
uses two shorter prompts and reserves room for both on compact
accessibility layouts. The full explanations remain in the active
accessibility hint. The regression presses a screw and Undo without
scrolling, checks the remaining screw and the occupied rack against the
viewport, and then clears the board.

The iPhone 12 test leaves a 44-point margin at the bottom of the
844-point window. The occupied rack ended at y=890.9 in the baseline
and y=766.9 with the shorter prompts, clearing that margin by 33.1
points. The remaining screw and rack held their positions when the
first screw was removed and restored.

Eight focused UI cases passed without retries on Xcode 27.2 (27B52)
and iOS Simulator 26.0 (23A5287g), four per device. All 16 Play, Pause
and result page audits had no persistent findings. No app-originated
network activity was observed. Below the status area, the openings at
standard text size matched the previous build pixel for pixel on both
devices. The iPad AX5 view after the first move also matched.

The revised simulator build matched 253 tracked inputs from `f0c45fc`
plus this change (SHA-256
`33024cd7e7c898dbf0d5153f05e96e9bf1101971937c9e74dc6cf27d3dd18fc0`).
The foundation check and both unsigned Panel Shift Release builds
passed. Required-reason API, bundle, capability, localization, provenance
and reproducibility checks passed for the title. The second build
differed only in debug-map paths.

Next, retry the quiet-host recorder with a longer post-install settle.
Review the full local exit gates if measurement conditions remain
unavailable. Minimum-runtime execution, hardware focus and VoiceOver
speech remain open.

### 10.5 · Current-revision local exit checks · 2026-12-13

At `fff5e89`, `scripts/verify.sh` passed all 112 package cases, the
content validators and the unsigned Release gates for all four titles.
The reproducibility checks found only debug-map path differences.
`scripts/test-mobile.sh` exercised each title on both geometries with
Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g). All 182 cases
passed with one retry and zero skips.

| Title | iPhone 12 | iPad (9th generation) |
| --- | ---: | ---: |
| Blocky Marty | 17 | 17 |
| Practice | 28 | 28 |
| Few Tiles | 21 | 21 |
| Panel Shift | 25 | 25 |

The four mobile inventories and the timing recorder matched the same
263 inputs (recorder SHA-256
`13c53bbab6d92c79c5e87135f107b4771cd2fd5fe91989e2e9285a45961f1270`).
Practice restored its settings and progress after simulator reboot on
both geometries. Panel Shift verified the seven-board set, material
selection and persistence, first move at AX5, and Undo after an
interrupted attempt. No app-originated network activity was observed.
The longest sample gap was 9.02 seconds on the Few Tiles iPad run.

The standard-size Panel Shift Settings case on iPhone passed on retry.
Both captures of the Language row matched pixel for pixel below the
status area. The row was completely visible and its rendered text
measured 19.35:1. The audit flagged the row twice on the first attempt
and once on retry. The Blocky Marty iPhone Play report [P-15](../polishing.md)
cleared on the repeat audit in the same viewport. The original
findings and captures remain available for comparison.

Local rules, opening boards and play passed the current-revision
checks. The Epic 10 exit review remains open for quiet-host timing
and the iOS 18.0 runtime check. Hardware accessibility remains in
[Polishing](../polishing.md). The installed local runtimes are iOS
17.4 and 26.0. While waiting for the remaining Epic 10 evidence,
prepare the Epic 12 restart comparison as test planning. The comparison
should measure the existing five restart cycles on both geometries
and check that previously dug tiles and collected markers reset.

### Epic 12 · Prepare the excavation restart check · 2026-12-13

The [restart comparison](epic-12-restart-check.md) records the existing
five-cycle workload, the unchanged budgets and the order for calibrating
the host. It pairs the timing run with a separate SpriteKit test that
checks the visible tile and collectible after Restart.

On `fff5e89`, a headless trace verified the proposed test target. Item 0
was collected and cell (10, 4) moved from depth band 0 to 8. Restart
restored both, and replay produced the same dug state. The eight mocked
verifier scenarios passed. Recomputing the historical results counted two
iPad runs and excluded both void iPhone runs. The rendered regression
and timing remain next steps for the Epic 12 implementation after the
Epic 10 exit checks.

### 10.5 · Minimum-runtime runner preflight · 2026-12-13

`python3 -B scripts/test-mobile-runner.py` passed nine mocked checks
at `76a9b87`. It selected all four titles on both modeled iOS 18.0
geometries, preserved retry and network evidence, and confirmed owned
device cleanup. The missing-runtime case stopped before device
creation. The workflow check confirmed the iOS 18.0 pin and both
matrix geometries. Actual iOS 18.0 execution remains open.

### 10.5 · Read the material marks in grayscale · 2026-12-13

Reviewed eight Board 2 captures from the passing `fff5e89` material
persistence test. Each finish showed the same position on iPhone 12
and iPad (9th generation), with one Plus in the rack. The grayscale
previews preserve the horizontal Bar, the cross on the exposed and
parked Plus, and the light occupied face beside the dark empty slot.
WoodCarpentry and SteelMagnolia have similarly light panel fills in
the preview. The marks and panel orientations still identify them.

Median luminance from 5 × 5 rendered pixel patches yielded sampled
ratios of 9.81:1–16.08:1 for the marks against their screw faces and
the occupied face against the empty slot. These captures cover two
marks at standard text size in light appearance. Live grayscale and
the other accessibility checks remain tracked under [P-12](../polishing.md).

### 10.5a · XCTest rehearsal timing · 2026-12-13

At `ac6d359`, the 263 recorder inputs matched the earlier post-install
run. Each geometry ran six launch processes, one uninstrumented
rehearsal of `testLargestTextAndReducedMotion`, and then the original
measured test with its own fixture after a second host check. The launch
gates required two whole four-second intervals at 70% idle or above with
one-minute load at most 12. The recording limits stayed at 50% idle or
above and load at most 12 throughout the whole intervals.

| Device | Post-install wait | Post-rehearsal wait | Launch peak load | Play peak load | Play min idle | Callback p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| iPhone 12 | 196.7 s | 73.9 s | 10.24 | 16.78 | 50% | 18.08 ms |
| iPad (9th generation) | 242.3 s | 102.2 s | 10.40 | 10.23 | 49% | 18.47 ms |

All four XCTest runs passed on iOS Simulator 26.0 (23A5287g) with Xcode
27.2 (27B52). Each geometry logged six launch PIDs, zero probe rows
during rehearsal and one measured app PID with display and memory
samples. The first attempt stopped before rehearsal because the plan
check rejected Xcode's test-runner libraries. The corrected check
accepted the stock runner configuration and confirmed the plans
differed only in the probe environment. Eight mocked cases passed
before the full rerun.

Both launch windows met the local timing criteria. During measured
play, the phone exceeded the load ceiling and the tablet fell one
percentage point below the idle floor. Keep the pilot in
`loaded-observations.json`. The earlier run had a different setup
history, so the comparison is descriptive. Quiet timing and the
iOS 18.0 run remain open.

### 10.5b · Resume during a panel release · 2026-12-13

The iPhone 12 screenshot showed the departing orange Plus artwork
covering part of the revealed Bar after Resume, even though the screw
and rack accessibility checks passed. Pausing now rebuilds the
decorative panel layer from the current rules. The screw controls and
rack stay outside that layer.

The Board 2 fixture slows the Plus release to sixteen seconds and
schedules the real removal after parking the first Plus. A sample
from the departing artwork must precede scene deactivation, followed
by a background event for the same scene. On Resume the test requires
the visible Bar, empty rack and saved Board 1 completion. Undo must
restore the overlapping orange panel and parked Plus. The test
samples the same image for visible Bar artwork and leftover Plus
color, then saves the images it checked.

With both pause-related artwork changes removed in an isolated
iPhone build, the Resume crop produced 444 orange samples, where
the test allows fewer than four. The eight-second fixture window
sometimes elapsed before the screenshot. The final test captures
the artwork sooner and uses a longer fixture window.

The timed overlap covers the slowed fixture on iOS Simulator 26.0.
The standard release is configured for 160 ms. The full Panel Shift
suites each passed 26 tests on iPhone 12 and iPad (9th generation)
with Xcode 27.2 (27B52), with zero retries and no observed
app-originated network activity. Both runs passed the artwork and
Undo assertions in the interruption test.
The unsigned iOS Release build passed capability and required-reason
API checks. Its executable contained none of the fixture markers.

### 10.6 · Complete the set from an original save · 2026-12-13

A fixture with the six original wins opened the inserted Board 6.
Clearing it saved all seven wins. The iPhone still showed “Board
cleared” and the real-host Next action opened the already-cleared
Board 7. The five-win fixture correctly advanced to an unfinished
Board 7 through the ordinary result.

The title now compares saved wins with the authored board IDs when
it records the clear. A clear that finishes the set offers “All 7
boards cleared” and “Replay board 1,” including when the last
unfinished board is the inserted one. Replay uses the first board.
The ordinary result remains available when more boards are needed
or when a player clears an early board on a completed-set replay.

On iPhone 12 and iPad (9th generation), 11 focused app-hosted and
UI tests passed per device on iOS Simulator 26.0 (23A5287g) with
Xcode 27.2 (27B52). The largest in-app Dynamic Type size showed the
set heading and Replay in the first viewport. The result passed
the hit region, element description and text clipping audits.
Replay opened Board 1 and relaunch retained all seven wins.
The nine content tests and unsigned Release build also passed.
The Release capability and API checks passed, and the fixture
flag was absent from the executable.

### 10.8 · Panel Shift launch and home · 2026-12-13

The simulator playthrough prompted a dedicated iOS launch screen and
home with a matching mark, original workshop artwork, Play and Settings.
The home puts actions first and omits the artwork at accessibility text
sizes. The shell still loads saved progress and material preferences.

### 10.9 · Swing from the last screw · 2026-12-13

When only one screw remains, a panel can pivot around it until the
center hangs below the screw. The settled panel can cover or expose
other screws. The last screw releases the panel and frees its rack
slots. Undo restores the previous pose, exposed screws and rack.
Panels occupy separate depth planes. Reduce Motion skips the animation
while applying the same gravity rules.

On Board 7, the iPhone 12 audit measured a 63-point shift in the
accessibility bounds during release. The playfield stayed in place.
Its accessibility summary now follows the fixed board dimensions
while the artwork swings and falls. The regression compares those
bounds before and after releasing the hinged Hexagon.

After Pause and Resume on Board 1, the sole remaining screw reported
the full board as its touch frame. Its reported center was an empty
cell, so a press missed. Each screw now keeps a one-cell frame at its
actual position. On short landscape screens the board width also
accounts for the extra rows used by gravity, leaving room for the rack
and keeping screw targets at least 44 points wide on iPhone 12.

All 11 content tests passed and all seven authored solutions still
clear their boards. The original level IDs, hints for blocked attempts
and saved completions still work. Continue with Board 7 in WoodCarpentry
at AX5 (10.7), plus the open iOS 18.0 and timing checks.

The simulator runs used Xcode 27.2 and iOS 26.0. At `8ac9129`,
six focused cases passed on iPhone 12 and eight on iPad (9th
generation), without retries. Both devices audited Play, Pause and
results at standard text and AX5, cleared the full set, checked Undo
and rotated through Board 2. The initial full iPhone run reproduced
the accessibility and rotation findings above. Its Settings audit
passed after one Language contrast report on the first attempt.

At `cd2b559`, the final iPhone checks verified that Settings stays
on one line at AX5 and the Board 2 hinge keeps the same screen
position after removing the upper screw. The unsigned iOS build
passed the bundle, capability, required-reason API, localization,
asset provenance and foundation checks. The updated iPhone 17 Pro
preview opened with the same save bytes and three completed levels.

### 10.10 · Panel collisions and pendulum motion · 2026-12-13

The Board 3 recording showed the Bar crossing through the Plus.
The Bar now stops against the Plus and keeps its last screw
accessible. Removing a support can let another hinged panel keep
swinging. Crossings at different authored depths stay playable.
When two hinges move at once, their animations follow the same
sequence of collision checks. A free hinge swings past vertical
within its clearance and settles. After a fall contact, the released
strip can tip over the support without occupying a rack slot.

All 15 rules tests and the seven authored solutions passed. The
search found additional resting states on Boards 3 and 5–7,
while the counts of safe openings and safe two-move sequences on the
last three boards stayed the same. Undo restores the supported and
unsupported poses, and Reduce Motion uses the same settled rules.

On Xcode 27.2 and iOS Simulator 26.0, five iPhone 12 and three
iPad (9th generation) cases passed at `d7ada8c`. They cover Board 3
contact, Undo, the saved win, and Reduce Motion. The phone also
completed all seven boards and resumed after an interrupted drop.
The final iPhone 17 Pro replay at `799ead6` passed with the revised
fall draw order and captured the resting Bar. The unsigned Release
and bundle checks passed. **Panel Shift Collisions** carries a
byte-for-byte copy of the saved progress from **Panel Shift Preview**.
The original simulator kept its open Board 4 attempt.

### 10.11 · Read the swing and the drop · 2026-12-13

A normal release now takes 740 ms of animation time, up from
460 ms. The strip travels far enough to clear the bottom of the
board, and the win view waits on that same duration. On a contact
release, the strip recoils and tips before continuing down. The
free hinge uses a longer, softer spring, with its rebound eased
into the available clearance. Coupled swings still follow their
shared collision path.

On the iPhone 17 Pro simulator with iOS 26.0, the recording shows
the Board 2 Plus pass vertical, come back, and settle. The
Board 3 final drop takes about 0.7 seconds on screen and reaches
the saved result. Four native cases passed, covering the two
boards, Reduce Motion, and resumed play after an interrupted
release. The unsigned Release, foundation, bundle, and capability
checks passed. **Panel Shift Collisions** was updated with the
existing save preserved byte for byte.

### 10.7 · Play the final wood board at the largest text size · 2026-12-13

The new replay seeds six authored clears in a disposable save and selects
WoodCarpentry through Settings. On Board 7, it presses two Hexagon screws
directly, sees the newly reachable Square screw, and checks both Undo
steps. Both system dark AX5 runs passed on Xcode 27.2 and iOS 26.0
on iPhone 12 and iPad (9th generation). The iPhone legacy-save replay
also passed. The empty rack rings were visible in both opening captures.
Their sampled outline contrast was 7.25:1 against the dark background.
The unsigned Release build excludes both fixture flags.

On both disposable devices, SpringBoard trapped in BaseBoard from
PaperBoardUI's appearance-change callback just after switching to dark
appearance at first boot. The iPhone event occurred at 05:38:43 UTC
and the iPad event at 05:41:05 UTC. The simulator IDs match the test
receipts. The supplied iPhone report confirms `com.apple.springboard`
exited with `EXC_BREAKPOINT (SIGTRAP)` on its main thread, in
`_BSCompoundAssertionAcquisitionReference.dealloc` called from
`PBUIPosterViewController._userInterfaceStyleTraitDidChange`. Both devices
recovered and reported the requested system traits. Panel Shift launched
afterward and the selected tests passed
without retries. The crash is a simulator setup observation. The
minimum-runtime and quiet-host checks stay open. Next check a fast
second contact during the first swing (10.12).

### 10.12 · Keep a rapid second tap through contact · 2026-12-13

On Board 3 the coupled path for Plus 16 begins at the Bar's settled
angle. Applying it while Bar 8 is still swinging could jump the
artwork to that angle before contact. Panel Shift now holds one tap
when it would enter or replace a coupled path on a moving panel.
It rechecks that screw when SwiftUI finishes the swing. Removals
that need no wait proceed immediately when the buffer is empty.
Undo, Pause, and restarting clear
the pending tap. Reduce Motion applies the same moves directly.

A disposable fixture dispatched Plus 16 60 ms after Bar 8 through
the normal removal handler. Both devices reported the tap waiting
during the swing, then showed both screws in the rack and Undo in
view. The first Undo restored Plus and the resting Bar. The second
restored the complete opening. Three focused iPhone 12 and two iPad
(9th generation) cases passed on Xcode 27.2 and iOS 26.0, including
Reduce Motion and the existing background-release regression. The
unsigned Release passed bundle and capability checks and excludes
the fixture. Pausing with a buffered tap still needs its own replay
(10.13). The iOS 18.0 and quiet-host checks remain open.

### 10.13 · Show and verify a waiting screw tap · 2026-12-14

When a screw is queued during a swing, its button shows an hourglass
and exposes a waiting status to accessibility. Other screws dim until
the slot clears. Pause and Undo remain available.

The Board 3 replay delivers Plus 16 during Bar 8's swing and confirms
that Plus is queued before invoking Pause or Undo. Resume keeps one
Bar in the rack and accepts a fresh Plus tap. Undo while waiting
restores the opening and empties the rack. The uninterrupted replay
verifies the waiting tap still plays at the end of the swing.

The two targeted UI cases passed on iPhone 12 and iPad (9th generation)
with Xcode 27.2 and iOS 26.0 in the default appearance. Recordings show
the hourglass on Plus 16 on both screen sizes. The unsigned Release
build omits the replay controls. Foundation, bundle and
capability checks passed. The iOS 18.0 and quiet-host runs remain open.
Next, check two quick Undos while the shared swing reverses (10.14).

### 10.14 · Finish a shared reverse swing before the next Undo · 2026-12-14

On Board 3, remove Bar 8, then Plus 16 to fill the rack. After the
coupled swing settles, Undo twice, 60 ms apart. The iPhone replay at
`e35906f` applied both Undos before the reverse finished. The Bar
returned to horizontal while the Plus was still reversing.

Panel Shift now keeps the active coupled path until the moving pieces
reach its endpoint. It accepts as many waiting Undos as there are
moves to undo and shows an hourglass on the control. Undo supersedes
a waiting screw. Pause clears waiting input, and enabling Reduce Motion
applies accepted Undos immediately.

The replay passed on iPhone 12 and iPad (9th generation) with Xcode
27.2 and iOS 26.0. Both recordings show the waiting Undo badge and the
strips reversing together before the second Undo restores the opening
board and empty rack. The session test confirmed that two pending Undos
drain with Reduce Motion. Five focused native cases passed on iPhone
and four on iPad. Fifteen content tests, the unsigned iOS Release
build, and foundation, bundle and capability checks passed. Release
excludes the replay controls. iOS 18.0 and quiet-host runs remain open.

The recordings also show Plus 16 briefly appearing off its strip
during the reverse. Check its artwork and tap target next (10.15).

### 10.15 · Keep a restored screw with its strip · 2026-12-14

On Board 3, fill the rack with Bar 8 and Plus 16, then Undo once.
The previous recording shows the restored Plus head at its final
cell while the orange strip is still angled. The head now travels
with its own strip, and the cell becomes a button once the matching
animation finishes. A stale tap at that cell is rejected while the
head is moving. Reduce Motion makes the restored cell available
immediately. Undoing a fully released strip still inserts it at its
settled pose.

On iPhone 12 and iPad (9th generation), the recordings show Plus 16
following the orange strip with no head at the fixed cell until it
lands. Both motion-mode replays return the enabled, hittable button
to its original board-relative position, and a real press refills
the rack. Xcode 27.2 and iOS 26.0 passed nine iPhone and four iPad
cases, including the layered boards at the largest text size, the
final WoodCarpentry board, and the previous rapid Undo and Pause cases.
All fifteen content tests and the unsigned iOS Release, foundation,
bundle and capability checks passed. Release excludes the
replay fixture. Reduce Motion was set before launch for its focused
cases. Live toggling, iOS 18.0 and quiet-host runs remain open.

Next, verify two rapid restores on the same three-screw strip on
Board 4 (10.16).

### 10.16 · Report screws still settling on a strip · 2026-12-14

On Board 4, clear panel 2 at cells 2 and 22 and panel 1 at 15, 17,
and 19. Park Bar 5 and 7 and let it hang from Bar 9. Undo twice,
60 ms apart. The Bar heads follow the same strip before their cell
targets return. The previous legend said “All visible” as soon as
the rules had restored the screws, including while their buttons
were still waiting for the strip to land.

The legend now counts screws still settling. Board and screw
accessibility values report that count alongside the number covered.
When the strip lands, the settling count clears and both original
targets become available.

On iPhone 12 and iPad (9th generation), the Board 4 replay showed
both heads riding the Bar. The recordings show the settling count
while the strip is angled. Both buttons returned to their original
cells and accepted new taps. Seven focused UI cases passed with
Xcode 27.2 and iOS 26.0, including Board 3 with Reduce Motion and the
iPhone largest-text audit. Unsigned iOS Release, foundation,
bundle and capability checks passed. Release excludes the fixture.
Live motion changes, iOS 18.0 and quiet-host runs remain open.

The [wood screw game inventory](../audits/wood-screw-games-inventory.xlsx)
tracks comparable mechanics, source evidence, and GameCore follow-ups.

The 14 Dec 2026 [product research](../../scripts/skills/product-research/SKILL.md)
pass added WS-39 through WS-83 and 15 sources. The six selected US store
reviews describe individual experiences from 2024–25. The three new
YouTube transcripts support narration only. Check the rolling wheel in
WS-81 against footage before drawing conclusions about input timing.

For the next rules experiment, compare WS-20 and WS-55 on the same full
rack. Panel Shift currently blocks play at capacity. In a separate trial,
allow a visible last screw that immediately frees space. Check that a
non-clearing move still fails, Undo restores the full rack, and players
can predict both outcomes. Keep the existing rule until playtesting shows
whether the exception improves recovery without removing the puzzle.

### 10.17 · Guide recovery through a motion change · 2026-12-14

On Board 3, park Bar 8 and Plus 16. The full rack warning and its
accessibility announcement now say “Rack full. Undo, then finish Bar.”
Undo names the last Bar screw. Reversing the order recommends Plus.
This uses Board 3’s two pairs and leaves the other boards unchanged.

The new replay starts Undo and queues Bar 5 while Plus 16 is returning.
It enables Reduce Motion through the DEBUG shell override 250 ms into
the reverse. Both recordings show the swinging panels settle with Bar
gone. Plus 16 returned to its opening position within one point, with
no settling count. A single Undo brought back Bar with only Bar 8
parked. A real tap on Plus 16 filled the rack again.

Xcode 27.2 and iOS 26.0 passed four UI cases each on iPhone 12 and
iPad (9th generation), including the largest-text audit. The queued
Undo module test, 15 content tests, unsigned iOS Release build,
foundation, bundle and capability checks passed. Release excludes the
fixture. System Settings, audible VoiceOver, iOS 18.0 and quiet-host
timing remain unverified.

Next, check Board 4 recovery (10.18). A rules replay of 2, 22, 5, 15, 7
left an unwinnable position after one Undo. After two, 7, 9, 15, 17,
19 cleared the board.

### 10.27 · Name the destination on Play · 2026-12-14

Two Panel Shift saves can both show six wins. The older one lacks
the inserted board and now says “Play board 6”. A save missing only
the last board says “Play board 7”. After a full clear, relaunching
shows “Replay board 1”. At `34673a5` the home button uses the same
selection as Play. If the catalog preview fails, Play can still retry.

On iOS 26.0 with Xcode 27.3, iPhone 12 and iPad (9th generation)
each passed 12 module and three UI tests with no skips. Reviewed the
ordinary and largest-text captures. Both actions fit without scrolling.
The replay menu passed hit region, description and clipping audits.
All 16 content tests, foundation, generated project, unsigned iOS Release
and its bundle, capability, privacy API, localization and asset checks
passed. Hosted checks, iOS 18.0 and spoken VoiceOver remain open.

Kept both original results, recordings, captures, logs and input
inventories in `panel-shift-destination`. Removed 895,164 KiB of idle
scratch including two sets of 11 attachments matched byte for byte
against fresh exports. Retired only the two test devices. Collisions
and Preview kept their original running processes. No cleanup deferred.

Next, isolate the DevelopmentTitle Release build mismatch on PRs
43 and 45. For the next playthrough, check whether Pause makes clear
what happens to an unfinished board when returning to the menu.

### 10.18 · Count back to a winnable rack · 2026-12-14

On Board 4, play 2, 22, 5, 15, 7. The warning now says “Rack full.
Undo twice.” The first Undo frees a slot but leaves a dead end. The
message changes to “Dead end. Undo once.” The second Undo restores
the hint to finish Bar. Starting with Plus 15 before Bar 5 leaves
Plus to finish. Taking both Bar screws before Plus 15 instead needs
only one Undo, despite the identical screw set.

The rules check earlier positions in order until a solution is possible.
The displayed count discounts queued Undos. Changes to the warning
request the same text as a VoiceOver announcement. At the largest
iPhone text size the warning icon pushed “twice” onto a third line.
Compact accessibility layouts now give the words the full width.

Xcode 27.2 and iOS 26.0 passed five focused UI tests on iPhone 12
and three on iPad (9th generation). At regular and largest text,
the board stayed within one point through recovery. Undo remained
visible and tappable. Finishing the recommended panel emptied the rack.
All 16 content tests passed. A separate traversal checked 3,954 counts
across 1,615 positions on seven boards against forward solvability.
Unsigned iOS Release, foundation, bundle and capability checks passed.
Release excludes the Board 4 fixture. Audible VoiceOver, iOS 18.0 and
quiet-host timing remain open.

Next, check the long recovery on Board 5 (10.19). The rules replay
confirmed that all seven Undos are needed to reach the opening again,
even though two panels have already fallen.

### 10.26 · Finish hosted Panel Shift playthroughs · 2026-12-14

The [timing audit](../audits/mobile-ui-stabilization.md#panel-shift-suite-duration-on-2026-12-14)
found both PR 44 jobs stopped before the rapid Undo cases. Even the iPad
with 24 passes and no retries ran out of time. At `e61b579` Panel Shift
gets 45 minutes for the suite and 60 for its hosted job. The minimum
runtime job gets 120 minutes for all four titles. Runner regression,
network, project, foundation and workflow checks passed locally.

Keep both hosted archives, logs, timing tables and input hashes in
`panel-shift-playthroughs`. Only empty SwiftPM locks and directories
needed cleanup (0 KiB). No simulator changes or deferred cleanup.
Verify complete hosted results for all 33 cases before closing 10.26.
Next, show which board Play will open after returning to the menu,
including a completed set and older saves.

### 10.19 · Offer Restart when Undo would erase every move · 2026-12-14

On Board 5, take 2, 5, 15, 9, 19, 10. One rack slot remains, but
recovery already needs six Undos. Taking Square 12 fills the rack
and raises the count to seven. Both warnings now mention Restart
from Pause. The option appears only if every move must be undone
and more than two Undos remain. This compares the number of taps
with Pause followed by Restart board. It leaves the decision with
the player.

Taking 5, 15, 2, 9, 19, 10, 12 instead fills the same rack but saves
the first two moves. The warning recommends five Undos so the player
can keep Plus off the board. A separate traversal of all seven boards
found positions eligible for the shortcut on Boards 5–7.

Pause now explains that Resume keeps the attempt and Restart is below
the puzzle. The iPhone preview previously pushed part of Restart below
the screen. A smaller frozen preview now leaves the entire button in
view at regular size. Play keeps its usual dimensions.

On iPhone 12 and iPad (9th generation) with Xcode 27.2 and iOS 26.0,
the Board 5 tests passed at regular and largest text. Resume kept
the warning, rack and exposed screws. Restart restored the opening
layout, empty rack and disabled Undo with four earlier wins intact.
At largest text, Resume stayed visible and Restart took one swipe.
Both devices passed the five-Undo case. All 16 content tests, the
restart module test, unsigned iOS Release, foundation, bundle and
capability checks passed. Release excludes the Board 5 fixture.
Audible VoiceOver, iOS 18.0 and quiet-host timing remain open.

Next, shorten the Board 5 opening hint at the largest iPhone text
size so the lower screws are visible after Restart (10.20).

### 10.25 · Read Music while scrolling Settings · 2026-12-14

At `a758950` the [Settings check](../audits/mobile-navigation-contact.md#feedback-switches-at-the-settings-scroll-edge)
requires Sound effects and Music to stay below the toolbar when
Delete local data comes into view on a full-size iPad at default text.
The local Music row moved from y=103 to y=203.5. The toolbar ended at
y=146. The inline title stayed visible at standard and largest text.

Xcode 27.3, iOS 26.0, portrait. The menu and Settings audits at both
sizes and the largest-text interaction passed on iPhone 12 and iPad
(9th generation). The phone also caught the seeded violation. One
earlier tablet log lacked the new assertions, so the final checks used
fresh installs and verified the logged frames. All 44 GamePlatform
tests, generation and foundation checks passed. Other titles, spoken
VoiceOver, iOS 18 and the original hosted iOS 26.5 case remain open.

CoreSimulator shut down both manual devices during its version change.
Relaunching their installed builds with their bundled frameworks restored
the menus with five and three wins. All six saved file hashes matched.
Retired only the five disposable devices. Cleanup reclaimed 3.40 GiB
of build output and verified duplicate exports. The local folder
`panel-shift-settings-contrast` keeps 11 original results and recordings,
the hosted archive, captures, diagnostics, logs and input inventories.
No cleanup deferred.

Next investigate 10.26. [PR 44](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/pull/44)
passed verification but both title jobs timed out. The tablet job on
PR 43 also timed out. Its separate verification failure reported a
DevelopmentTitle binary difference. Panel Shift passed that comparison.

### 10.20 · Reach the bottom Bar on Board 5 · 2026-12-14

At AX5 on iPhone 12 the bottom Bar button began at y=866 on an
844-point screen. The compact two-line tip now leaves all nine screws
and the rack in view. The full explanation stays in the accessibility
label. The regular phone opening matched the previous capture below
the top 160 pixels.

On iPhone 12 and iPad (9th generation), the three Board 5 UI cases
passed on iOS 26.0 with Xcode 27.2. The first tablet run was interrupted
(SIGTERM and a missed Play press). After checking the simulator log,
the unchanged suite passed on retry. All nine AX5 targets fit before
scrolling, measured at least 44 points and were hittable on opening,
after pressing Bar 22 and Undo, and after Restart. The three captures
matched below the top 160 pixels on each device.

All 16 content tests, foundation checks, unsigned iOS Release, bundle
and capability audits passed. Only the accessibility guide changed
among the recorded inputs after the build. Spoken VoiceOver remains
unchecked. Next, keep the rack in view when the longer warning appears
after the third move (10.21).

### 10.24 · Follow Board 7 through Undo · 2026-12-14

The [Board 7 audit](../audits/panel-counts.md#undo-a-revealed-plus-on-board-7)
reproduces the hosted mismatch from PR 42. At `dde805d` the rack empties
while the tip says “Plus screw returning.” The reveal and its tap target
return together. The first iPad run then exposed a 62-point jump as
the opening tip changed to a warning at AX5. At `2303fc2` the board
stayed within one point for all nine opening presses on both devices.

Xcode 27.2 (27B52), iOS 26.0 (23A5287g), portrait. The seven-board
playthrough with AX5 relaunch, WoodCarpentry Undo and the mid-swing
session test passed on iPhone 12 and iPad (9th generation). Recordings
showed the tip and count changing during the reverse swing. The phone
passed all 12 module tests. Foundation checks passed and all 273 input
hashes matched. Hosted iOS 26.5, the minimum runtime and spoken
VoiceOver remain unverified for this change.

Cleanup reclaimed 935 MiB of idle builds and two duplicate diagnostic
exports. All 465 files matched a fresh export. The local folder
`panel-shift-plus-recovery` retains five original results, four
recordings, captures, logs and input inventories including the failure.
Retired three disposable devices. Both manual sessions kept their
original processes. No cleanup deferred.

Next inspect Music contrast while scrolling Settings on iPad (10.25,
hosted job 152101187440). Both integration runs for Panel Shift also
hit the 1,800-second suite limit. Check how much time retries consumed
before adjusting the test schedule.

### Simulator relaunch · 2026-12-14

Relaunching the installed Collisions build after shutdown produced
a dyld “Library missing” abort before the game started. Both comparison
builds contained the GameCore frameworks but searched a temporary
build directory. Launching with their respective bundled Frameworks
directories restored the menus with five and three wins. The save
hashes matched before and after launch. The old binaries remain unchanged
and still need that launch environment.

Generated Debug simulator apps now search their own Frameworks directory.
The foundation check caught the missing path before regeneration and
passed afterward for all four targets. The foundation self-test passed
after correcting a stale expected plist diagnostic. No signing or Release
settings changed. With the build directory moved away, a normal launch
of the new Panel Shift build reached Play on an iPhone 12 and iPad
(9th generation), including a tablet reboot. Other titles have only
the configuration check. Next player-facing check remains 10.21.

### 10.21 · Keep the rack in view during recovery · 2026-12-14

On Board 5, take Bar 2, Plus 5 and Plus 15. At `c036159` the third
press moved the rack to y=850 on an 844-point iPhone 12. The failing
test recorded the correct warning and rack contents. The first layout
trial still moved the rack by 15 points. A second reserved too much
space. The simulator logs showed the presses reaching the game.

At `bbc0587`, compact Board 5 uses smaller, scaled text for advice
requiring more than two undos at AX4 and AX5. It reserves two headline
lines without clipping the message. In the AX5 iPhone test the rack
stayed within one point of its position through two moves, three and
Undo. Plus left the rack and returned. Pause and Undo stayed reachable,
and the full rack still showed the seven-move count and restart route.

Xcode 27.2, iOS 26.0, portrait. All three Board 5 UI cases passed on
both iPhone 12 and iPad (9th generation), including ordinary text, the
AX5 reduced-motion fixture and recovery that preserves useful moves.
Foundation checks passed. The iPad kept all controls visible, but its
Undo button moved with the longer warning. Compare `restart-two-AX5`,
`restart-three-AX5` and `restart-back-AX5` for 10.22. AX4, Bold Text,
narrower phones and spoken VoiceOver remain unchecked.

Cleanup removed the idle build and verified redundant exports, including
the temporary copies used for comparison (1.69 GiB total). The local
`panel-shift-rack-view` evidence retains six original result bundles,
recordings, captures, logs and input hashes. Both disposable devices
were retired. Both manual Panel Shift sessions kept their original
processes. No cleanup was deferred.
