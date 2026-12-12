# GameCore work log

Resume from the first ready item here. [Roadmap](../../ROADMAP.md) governs
epic order and acceptance. [Polishing](../polishing.md) owns deferred work.
Keep this log short enough to read before opening Xcode.

## How to continue

1. Check the branch, working tree and latest results. Reproduce the most
   important open player problem or pick the next missing behaviour in the
   current epic. Prioritize lost progress, impossible levels, inaccessible
   actions and confusing first runs. Work on one observable outcome at a time.
2. Record the expected player experience, then make the smallest complete
   change. Pair a rules change with a replay or negative test. For a visual
   change examine the actual screen on phone and tablet, including a stress
   case such as large text, an interruption or a dead end.
3. Run [the applicable checks](../../CONTRIBUTING.md). Capture the input,
   result, source and any unverified case below. Keep each change and its
   checks together in a local commit. A failed check stays open.
4. Turn a finding into a reproducible case and rank it against the queue.
   Record a concrete next action even on failure. If blocked, record what
   would unblock it and take independent work. Revisit an unchanged blocker
   only when new evidence is available.

After the current epic passes its gates, continue in roadmap order. After
Epic 12, use the polishing list and repeat first play → mistake → recovery →
finish → relaunch across the titles. Add work for observed friction or
missing functionality. Avoid speculative redesigns and duplicate entries.
Keep reversible choices provisional. Preserve the offline, original-content
and hardware release requirements. Publishing and distribution are separate
decisions.

## Queue

| ID | Player outcome | Evidence needed |
| --- | --- | --- |
| 10.3c | Read the system confirmation at accessibility sizes | The app override leaves the alert at the device size. Repeat the [system text checks](../audits/board-actions.md) on a responsive simulator. Check the copy against failed saves. |
| 10.4b | See how many screws a partly covered panel still needs | On boards 5 and 6 compare a grayscale preview with the existing VoiceOver layout summary. Expose the same counts visually, check that they update after Undo, and keep every exposed screw reachable at AX5. Leave the device filter check open until it runs. |
| 10.4c | Encounter progressively harder choices after the tutorial | Use the opening analysis to design and verify the next set, including multiple viable routes. |
| 10.5a | Detect regressions in Panel Shift responsiveness | The [baseline recorder](../../scripts/record-baselines.py) lacks an UnscrewTitle interaction and expects SpriteKit updates. Exercise a real removal and Undo. Record a meaningful SwiftUI measurement separately, keep missing samples fatal and verify the default all-title run. |
| 10.5 | Reach the last board and replay offline | Complete the [remaining accessibility checks](../../Games/UnscrewTitle/ACCESSIBILITY.md), rerun the full suite on a fixed revision, and check the epic exit criteria |

## Evidence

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
Board 2 needs a specific recovery hint after the bar screw goes in first.
The jump on board 6 calls for a legibility check before adding harder levels.

### 10.3b · Pause and End board · 2026-12-12

At `217118e` Pause acts immediately. End board asks first in all three games.
Cancelling preserved moves and Undo. The [audit](../audits/board-actions.md)
records the contrast fix, simulator failures and fresh runs. All 105 package
tests, four release builds and their checks, and 86 app and UI tests across
the three games passed on the recorded inputs. The phone and tablet runs
used iOS Simulator 26.0. No app-originated network activity was observed.
