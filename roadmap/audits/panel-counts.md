# Reading overlapping panels

On 2026-12-12 the last two Panel Shift boards offered nine opening screws
each, yet the number that could lead to a win without Undo dropped from
seven to three. The board showed only exposed screws. A player had to
infer which panel could fit in the three remaining holes.

## A step between the last two boards

`63fe528` inserts `level-05b` before the original final board. The new
board has three layers, like the final one. Either the star or square can
come off first. The last board still requires starting with the hexagon.
No existing board changes its ID, solution or geometry.

| Displayed board | Stable ID | Viable first screws / 9 | Viable first marks | Viable ordered pairs / 72 | Positions | Full racks | Need Undo before full |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | level-05 | 7 | 3 | 42 | 368 | 172 | 52 |
| 6 | level-05b | 5 | 2 | 20 | 462 | 256 | 119 |
| 7 | level-06 | 3 | 1 | 6 | 588 | 325 | 141 |

A viable opening or ordered pair allows at least one subsequent clear
without Undo. The table counts legal sequences. It says nothing about
which moves players choose. The new board still has many positions that
need Undo before the rack fills. Observe whether players notice the hint
and recover without abandoning the attempt.

For old saves with five or six completions, the first unfinished board
is now the new sixth board. The original final unlock and any previous win
remain. Completing the new board after six historical wins can lead back
to the already completed final board for replay. No save rewrite is needed.

## Recovery

Only finishing a panel can expose more screws or free holes. If none of
the fully exposed panels fits, a forward clear is impossible. If one fits,
removing it cannot reduce the space available for others. The game repeats
this check on a copy until the board clears or a move must be undone.
This catches both immediately blocked paths and delayed traps such as
taking the bar screw first on board 5, where short panels can still fit.

Run `swift test --package-path Games/UnscrewContent` and
`swift run --package-path Games/UnscrewContent UnscrewContentValidator`.
All nine tests passed. The independent search in
[PanelChoiceTests](../../Games/UnscrewContent/Tests/UnscrewContentTests/PanelChoiceTests.swift)
matched the recovery decision and screw totals for every one of the 1,540
reachable positions, including full racks and completed boards. Replaying
the solutions and undoing each nonterminal move restored the prior state.
The save compatibility test covers both historical completion counts.

## Visual checks

Run `bash scripts/test-mobile.sh --title UnscrewTitle <fresh-output>` and
export attachments from each result bundle with `xcrun xcresulttool export
attachments --path <model>.xcresult --output-path <directory>`.
Capture names follow stable IDs. `counts-05b` is board 6, and `counts-06`
is board 7. Compare both to `counts-05` in color and a grayscale preview.
On the final board, the fully covered plus panel should report two screws
left and two covered. Removing two hexagon screws must leave both uprights
partly hidden. Removing the third should expose both and empty the rack.
Undo should restore the overlap. Check focus and speech on hardware.

## Integrated checks on 2026-12-12

The [recorded inputs and results](panel-counts-evidence.json) cover
`8ec0e50`, including the alert wording in `b7cf56a` and the updated
baseline recorder in `af1c3c8`. Run `bash scripts/verify.sh <fresh-output>`
and both `python3 scripts/test-mobile-runner.py` and
`python3 scripts/test-record-baselines.py`. All 107 package tests, asset
inventories, release gates and rebuild comparisons passed for the four
apps. The only rebuild differences were debug-map paths. The recorder's
eight title and geometry combinations passed using mock data. Host load
precludes a meaningful new performance baseline.

For the digest, take the runner's `sourceSHA256` entries, drop Markdown
and Finder metadata, sort by relative path, then hash each UTF-8 path,
NUL, lowercase SHA-256 hex digest and LF in sequence. All 253 entries
matched the implementation revision before the documentation updates.

The initial simulator did not start an app process. I stopped it after
reviewing its pending launch, and the next simulator failed to boot when
`launchd` did not respond. Both builds compiled. The first attempt had
no in-app network samples and cannot establish offline behavior.

On a fresh iPhone 12 simulator all eight cases passed without a retry or
skip. The test took every opening screw on board 7 at AX5, checked it
disappeared, observed the appropriate hint, then undid it and compared the
whole layout summary. The runner found no app-originated network activity
in 718 samples. There was a 29-second gap between samples.

On the iPad (9th generation), all eight cases passed without a retry
or skip. No app-originated networking was observed in 839 samples, with
a maximum gap of 9.129 seconds. The grayscale preview showed the counts in
four columns at standard text size, with Pause and End board fully visible.
At AX5 the rack and Undo shared a row. Scrolling revealed all six marks and
counts in one column. On both devices the warning appeared for precisely
the six unsafe openings on the last board.

In grayscale previews of the iPhone screenshots, the plus, square,
triangle, star, bar and hexagon stayed distinct. The counts fit in three
columns at the default size. After two hexagon screws came out, the count
was one. The last screw released the panel, exposed a screw on each
upright and left the plus fully hidden. AX5 put the legend in one
column and required scrolling. The marks remained small beside the larger
numbers. On boards 5–7 the bottom of Pause was below the first viewport.
These are follow-ups in the [work log](../plans/continuous-improvement.md).

This is iOS 26.0 simulator evidence. Actual VoiceOver announcements, the
device grayscale filter, minimum-runtime execution, hosted CI and hardware
checks remain open. The offline browser review uses exported Swift states
and an independent rendering of the puzzles.

## Reveal feedback after a panel releases

On board 7, remove the three hexagon screws. The last press exposes
Square at cell 10 and Star at cell 14. The earlier iPhone capture kept
the opening prompt, “Look for a panel with all its screws visible.”
The new prompt names both marks. Compare `counts-06-uncovered` before
and after the change. Outside the iPhone status bar, only the hint
pixels differ. At accessibility text sizes a short prompt fits above
the board, with the mark names in its accessibility hint. A
successful release also requests an announcement when play is active.
The rack and Undo warnings take priority.

Using zero-based cells, remove Star 4 and 24, then press Star 14.
Releasing the full panel uncovers Bar 4, Plus 14 and Triangle 24.
The test sends a double tap to the original cell center.
The rules distinguish the disappearing
Star from the newly exposed Plus. If both physical contacts land on
valid screws, the extra move parks one Plus and shows the Undo hint.
The game accepts a deliberate press on Plus after the release.

The app goes to the background after the contacts. On return, press
Resume and check the layout, rack and target identity. Undo first
restores the earlier reveal if Plus was taken. Undoing the Star release
restores the two parked Stars and covers Plus again. Compare
`counts-06-repeat`, `counts-06-repeat-resumed` and `counts-06-plus`.
The [content test](../../Games/UnscrewContent/Tests/UnscrewContentTests/UnscrewContentTests.swift)
replays a stale upper screw identity and checks both Undo states.

### Local checks on 2026-12-13

On iPhone 12 and iPad (9th generation), the tested double tap removed
Star and left Plus in view. Backgrounding and Resume preserved that
position. The separate, deliberate Plus press produced the Undo
warning. Undo recovered the marked reveal and the empty rack.
The board's vertical center held within one point when Hexagon
released on both simulators.

All 14 Panel Shift app and UI cases passed on each model, with no
retries or skips, using Xcode 27.2 (27B52) and iOS Simulator 26.0
(23A5287g). The network observer saw no app-originated activity in
2,070 samples. All 111 package tests and the unsigned release
checks passed. Only debug-map paths differed in the rebuilds.

The [253-input digest](#integrated-checks-on-2026-12-12) for the
full mobile suite was
`84efaa35e9877d956bea18b3dd012570ce49969b506e22a01b22225a0c1beeb3`.
The focused run added the assertion that the AX5 hint fits before
capturing it. That case passed on both models without retries.
The observer saw no app-originated network activity in 1,236 samples.
Those inputs matched the committed code and tests,
with digest
`670a0ad724a4c26991d9defb6e4363d94e90a1369c46c043539b38068bfabc54`.

Backgrounding followed the test's contact and snapshot. Coverage
within the 160 ms animation window, hardware VoiceOver speech and
minimum-runtime execution remain open.

## Undo a revealed Plus on Board 7

Clear Hexagon and Star, remove the right Plus at cell 14 and press
Undo. The [hosted phone](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49415284255/job/152101187455)
and [tablet](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49415284255/job/152101187440)
both reported “2 screws left, 1 covered, 1 settling” when the test
expected the final count. On the phone, Undo began at 150.38 seconds
and the layout was read at 150.92. The game had processed the move.

During the reverse swing the rack is empty. Check for “Plus screw
returning.” A press on that moving screw must leave the rack and
input queue empty. Turning on Reduce Motion finishes the swing.
Once the button returns, check that it is tappable, reads “2 screws
left, 1 covered” and the tip names Bar, Plus and Triangle again.
The UI test now waits for that button before comparing the whole
layout. The session test checks the intermediate state synchronously.

At the largest text size on iPad, also press the top middle Bar at
cell 2 immediately after starting Board 7. The initial recording
showed the two-line tip giving way to a one-line Undo warning.
The contact reached the game and the board centre jumped from 607
to 545 points. Reserve the opening tip's height while showing the
warning. Check the board position within one point across all nine
opening targets, including the bottom row.

## See the rack and board together in landscape

Win board 1 and park the first Plus screw on board 2. Rotate the
simulator to landscape. Scroll to the rack. In the earlier phone
capture the top of the board was out of view. On two attempts the
board and rack measured 313 points together, beyond the test's
302-point viewport with 44 points of clearance from each edge.
The archived simulator trace identified no input fault.

The board width is capped at 300 points in compact height. In the
landscape replay, scroll until the complete board and rack fit
together. Check the parked Plus, covered Bar screw and available
Undo. The direct press on the second Plus frees the rack and
uncovers the Bar screw. Both states fit in the same view. Rotate
back and use Undo to restore the parked Plus and cover the Bar
screw again. Compare the `rotation-landscape-parked`,
`rotation-landscape-reveal` and `rotation-portrait-restored`
attachments. The landscape screw targets in the check measure at least
44 points on both axes.

The first revised test measured the combined frame at 239 points,
but small drags stopped two points below the viewport boundary.
Its retry stopped at a measurement of the menu's Play button.
The final case sets a minimum drag length, reads the final frame
and checks target size on the landscape screws.

### Local checks on 2026-12-13

Three focused cases at standard system text size and one rotation
case at system AX5 passed on each of iPhone 12 and iPad (9th
generation). The system size matched before and after each run.
All eight cases passed without retries or skips on Xcode 27.2
(27B52) and iOS Simulator 26.0 (23A5287g). The observer saw no
app-originated network activity in 751 samples.

The [253 tracked build inputs](#integrated-checks-on-2026-12-12)
matched the final code and tests. The digest was
`27ea1f16bee30455e3a6c6e2dca6b317143ad482141b9dcd0d97db73f4ed3804`.
All 111 package tests and the unsigned release checks passed.
The mobile checks cover the exercised board and sizes on the
simulators. The full matrix and hardware checks remain open.
