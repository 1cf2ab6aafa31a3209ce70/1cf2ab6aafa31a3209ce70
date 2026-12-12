# Panel Shift accessibility record

This is an opening-set check against the [accessibility checklist](../../docs/accessibility-checklist.md). The [board](PanelBoard.swift) gives each exposed screw a native button. A panel and its parked screws share a mark. A button states the mark, row and column. The layout summary gives the screws left and the number covered on each panel. The rack states its occupancy and names the parked screws.

## Reproduce

Pause acts immediately. End board opens a confirmation. With a full rack,
choose Keep playing and check that Undo releases one slot. At AX5 pause
mid-board, resume, confirm the first screw stays parked, then end the
attempt and check that no completion was recorded.
See the [board action checks](../../roadmap/audits/board-actions.md) for the current layout.

Run `bash scripts/test-mobile.sh --title UnscrewTitle`. The [UI tests](../../Tests/UnscrewTitleUITests/UnscrewTitleUITests.swift) keep portrait screenshots in each result bundle. Use `xcrun xcresulttool export attachments --path <model>.xcresult --output-path <directory>` to inspect them.

| Case | Expected observation |
| --- | --- |
| First move | The left screw identifies the bar panel and has a target at least 44 points on each axis. Either screw starts the puzzle. |
| Overlap after relaunch | On board 2 the bar has one hidden screw. Removing both plus screws exposes it. Undo covers it again. |
| Full rack | Take the bar screw and one plus screw. Further removal stops. Undo restores one turn and the hint explains how to free the other rack hole. End board leaves completed progress unchanged. |
| Largest text | DEBUG overrides request AX5 and reduced motion. Undo, replay and completion stay reachable by scrolling. |

## Findings and limits

On 2026-12-12 the inputs committed in `9125aa4` passed three app-hosted and three UI tests on each geometry without retries or skips. The runs used Xcode 27.2 and iOS Simulator 26.0, iPhone 12 and iPad (9th generation), in portrait. On both, the overlapping panels, full rack and first move were legible. At AX5 the iPhone put Undo below the rack and the iPad kept them on one line. The controls stayed reachable. The matching appearance of Pause and End board is tracked as [10.3b](../../roadmap/plans/continuous-improvement.md).

The initial default and AX5 iPhone audits each reported a missing description on the artwork. Grouping the panels into one layout summary resolved that finding. The next audit isolated a five-point decorative dot as a small hit region. The grid now draws in a single canvas. Both failures repeated on retry and the simulator log scan found no input fault or launch timeout. Neither finding has a test exception.

The checks cover hit regions, descriptions and clipping on the opening play screen. The [module tests](../../Tests/UnscrewTitleTests/UnscrewTitleModuleTests.swift) exercise interruption, restart, the reduced-motion setting and all six solutions. Full page-by-page audits, system text sizes, rotation, dark appearance and keyboard traversal remain open. A requested announcement does not verify audible VoiceOver output. Follow [P-12](../../roadmap/polishing.md) and the [hardware check](../../docs/hardware-check.md) before distribution.
