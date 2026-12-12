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
| 10.2 | Confirm the opening set on iPad after the iPhone run | Check the same pause, recovery and relaunch paths and the network report |
| 10.3 | Read the board and find recovery controls at large sizes | Review normal and AX5 screens on both geometries and exercise the accessibility tree |
| 10.3b | Distinguish pausing from abandoning a board | Compare the adjacent, identically styled Pause and End board controls in all three games. Make the consequences clear, keep Pause easy to reach and test both outcomes with large text. |
| 10.4b | See how many screws a partly covered panel still needs | Review boards 5 and 6 in grayscale. Make the counts available visually and to VoiceOver, then check whether the jump in losing openings needs a bridge board. |
| 10.4c | Encounter progressively harder choices after the tutorial | Use the opening analysis to design and verify the next set, including multiple viable routes. |
| 10.5 | Reach the last board and replay offline | Run the full release checks, update the title records and check the epic exit criteria |

## Evidence

The starting point is integration `1705064`, promoted unchanged to main
`9dad941`. Epics 09A and 09B are closed for rules, levels and play. Few
Tiles scoring remains proposed under ADR-011. It does not block Epic 10.

### 10.1 · Panel rules and opening set · 2026-12-12

At `bbb7c37`, Swift 6.4.2 on arm64 macOS passed
`swift test --package-path Games/UnscrewContent` (6 tests) and
`swift run --package-path Games/UnscrewContent UnscrewContentValidator`
(6 boards). The validator replays each solution. Tests cover a full rack,
illegal moves, exact undo, bad geometry, missing assets and progression.
On board 5, a lower screw can occupy a newly vacated cell. Keep both
panel and cell in the UI action identity to prevent stale input (10.2).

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
