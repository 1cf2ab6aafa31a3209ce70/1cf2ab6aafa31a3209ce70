# Panel Shift accessibility record

This is an opening-set check against the [accessibility checklist](../../docs/accessibility-checklist.md). The [board](PanelBoard.swift) gives each exposed screw a native button. A panel and its parked screws share a mark. A button states the mark, row and column. The layout summary gives the screws left and the number covered on each panel. The rack states its occupancy and names the parked screws.

## Reading the later boards

The legend below the rack uses the same six marks as the screws. Each
count includes the screws covered by other panels. The layout speaks the
full list, including completely hidden panels. Each exposed screw also
has its own panel's remaining and covered counts. Each legend entry
groups its panel name and visible counts as one accessibility element.

Enlarge the text and compare the shapes beside the counts. The symbols
and their backgrounds grow together. The backgrounds range from 28 to
64 points square to leave room for the covered count on narrow screens.
This keeps the names in the spoken description and avoids adding a third
line to each row.

On the last board, take the bar screw first. Check that the hint changes
to recommend Undo before the rack fills. Undo should remove the warning.
Taking the top three hexagon screws instead exposes two more screws.
Undo should put the panel back. The [layer checks](../../roadmap/audits/panel-counts.md)
explain the counts, saves and new board numbering.

## Reproduce

On iPhone at AX5, Play and Settings should fit in the opening menu
before scrolling. Confirm this on a fresh launch, after relaunching
with six or seven completed boards, and after Back to menu from
Pause. Scroll below the actions to read the instructions. The regular
width layout also keeps Play and Settings above the instructions.

Compare two saves with six wins. An older save missing the inserted
board should say “Play board 6”. A save missing only the final board
should say “Play board 7”. Activate the button and compare the label
with the board number. After clearing all seven and relaunching, check
for “Replay board 1”. With VoiceOver, listen for the full action and
number as a single button.

Check for a single Pause button by the board number. On boards 5–7, the
whole button should be visible before scrolling. At AX5, relaunch into
board 7. Check that all nine screws fit before scrolling. Look for one
disabled Undo next to Pause on iPhone or by the rack on iPad. Take
the bar screw. The recovery hint and the enabled Undo button should
both be fully visible. Pause and check that the whole Resume button
fits before any swipe. Press it directly and check that the screw stays
parked and the hint remains. Press Undo without scrolling. The screw
should return and the warning should disappear.

Now press the triangle in the middle of the bottom row. Check that it
leaves an empty hole without shifting the board. Undo should restore
the triangle in that hole.

On board 2, fill the rack with the bar and a plus screw. Select End
board, choose Keep playing and check that Undo releases one slot.
Ending the attempt should leave the completion count unchanged.
See the [board action checks](../../roadmap/audits/board-actions.md) for the current layout.

Win board 1 at AX5 and press Next board without scrolling. Remove the
bar screw on board 2, then confirm End board. Press Try again without
scrolling and check the screw is back and the earlier win is still
saved. Check both button frames before tapping. The phone places the
explanation below the primary action. The iPad keeps it above.

Clear the last board at AX5. On the result page, check that
“All 7 boards cleared” and “Replay board 1” are readable together
before scrolling. Replay should open the first board's two screws.
Close and reopen the app. The menu should still report seven
completions, and Play should start on board 1.

Run `bash scripts/test-mobile.sh --title UnscrewTitle`. The [UI tests](../../Tests/UnscrewTitleUITests/UnscrewTitleUITests.swift) keep portrait and landscape screenshots in each result bundle. Use `xcrun xcresulttool export attachments --path <model>.xcresult --output-path <directory>` to inspect them.

| Case | Expected observation |
| --- | --- |
| First move | The left screw identifies the bar panel and has a target at least 44 points on each axis. Either screw starts the puzzle. In portrait at AX5 on iPhone 12 and iPad (9th generation), remove one screw without scrolling. The remaining screw stays in place and the rack shows one Bar screw in two holes. Undo restores the opening. |
| Overlap after relaunch | On board 2 the bar has one hidden screw. Removing both plus screws exposes it. Undo covers it again. |
| Full rack | Take the bar screw and one plus screw. Further removal stops. The legend reports one screw left on each panel, with Bar's remaining screw covered. Undo restores one turn and the hint explains how to free the other rack hole. End board leaves completed progress unchanged. |
| Largest text | DEBUG overrides request AX5 and reduced motion. Check Undo above the hint on compact screens, including when the rack is full. Scroll for the full legend and result explanation. |
| All nine openings | Clear the first six boards. Relaunch at AX5 with reduced motion and press each initial screw on board 7 without scrolling. After each press the screw disappears, Undo is enabled and using it restores that screw and the opening counts. |
| Ordinary result | The heading and Next board or Try again fit before scrolling on both simulators. Press directly and verify Board 2 of 7, one saved win and the original bar screw. |
| Return from a failed board | Read “Finish one panel first.” Scroll if needed until the advice and Back to menu fit together. Press Back to menu, then Play. Check the saved wins, empty rack and first screw. Verify at standard text size and system AX5. See the [result audit](../../roadmap/audits/board-actions.md#recovery-advice-and-back-to-menu-after-ending-a-board). |
| Failed result save | Block the first win's write on a disposable fixture. Check the warning and Retry save, remove the block, retry and verify the win after relaunch. See the [result audit](../../roadmap/audits/board-actions.md#ordinary-results-at-the-largest-text-size). |
| Completed set | Finish board 7. Read the completion heading and replay button, then verify board 1 on replay and after relaunch. The ordinary result still says Next board after earlier wins. |
| Six marks | Compare `counts-06` with `counts-06-plus`. Take the three hexagon screws and then the three star screws. The right plus screw should appear and its covered count should fall from two to one. |
| Returning Plus on board 7 | Clear Hexagon and Star, take the exposed Plus and press Undo. The rack clears as the panel swings back. Check for “Plus screw returning.” and one settling screw. The Plus target and reveal message should return together when it lands. With Reduce Motion enabled the target is available immediately. |
| Board materials | Open Materials under Settings at standard and largest text sizes. Check all four names and the selected state. With a Plus parked on board 2, change each finish from Pause and resume. Check that the rack and moves survive the change. Relaunch to confirm the saved finish and progress. |
| Reveal and resume | After removing the hexagon panel on board 7, read the prompt for the new Square and Star screws. At accessibility sizes, check the shorter prompt and the mark names in its accessibility hint. Background after a same-cell release, return through Resume, then check the rack, exposed screw and Undo. See the [reveal checks](../../roadmap/audits/panel-counts.md#reveal-feedback-after-a-panel-releases). |
| Rotate with a screw parked | Park the first Plus on board 2. Rotate, scroll until the whole board and rack fit together, and remove the second Plus. Rotate back and Undo to restore the parked screw and cover Bar again. See the [landscape checks](../../roadmap/audits/panel-counts.md#see-the-rack-and-board-together-in-landscape). |

## Findings and limits

### First move at the largest text size

On compact screens at accessibility text sizes, board 1 shows
“Tap either screw.” and “Tap the last screw.” The layout reserves the
same space for both. The active prompt keeps the full explanation as
its accessibility hint. The regular-width layout keeps the full text
on screen.

Compare `first-move-before-AX5`, `first-move-parked-AX5` and
`first-move-undone-AX5`. Read the empty and occupied rack, compare
the remaining screw's frame, press Undo and finish the board directly.

### Menu, Settings and Materials

The unseeded audit opens Settings from the menu and follows it through
Delete local data, then opens Materials through SteelMagnolia. It keeps
the native audits on the menu and Materials separate from the Settings
sheet’s tracked reports. On both text-size runs, the Materials link,
each storage and export disclosure and all three local-data actions
must fit in the visible sheet at least once. Compare
`materials-summary-default` and `materials-summary-AX5`. The selected
finish should sit beside the label when it fits and wrap at larger sizes.
Check that VoiceOver reads “Materials” and the full name as one link.
The flow returns through Back and Done.

The storage and export disclosures use shorter rows so each can be
read in one viewport at the largest text size. The Settings bar keeps
its own background when text scrolls below it, and the English value
uses the primary text color. The default-size audit still records
reports covered by the shared [S-2 and S-3 findings](../BlockTitle/ACCESSIBILITY.md#tracked-actions).
On iOS 26 the Panel Shift test tracks them only on Settings and for
the named labels or unresolved elements captured in the audit.

### Full rack and legend

The board 2 audit starts above the warning and checks successive
viewports through End board. It checks both legend entries and confirms
Undo releases a rack slot. At standard text size the original hidden
legend produced a repeated inaccessible-text report. In the revised
layout each legend entry stays available as Dynamic Type changes.

The DEBUG fixture puts an unlabeled 20-point control on the menu. The
same audit must report that control. Keep menu contrast checks on a
separate, unseeded run because the fixture overlaps the Settings area.
The audit attaches opening and final screenshots, the findings, and
the full log for each run. Actual VoiceOver speech and hardware focus
remain part of the device check.

### Play, Pause and ordinary results

Start a fresh game and read Undo alongside the empty rack on iPad,
or beside Pause at the largest text size on iPhone. Disabled Undo
uses a neutral capsule and readable lettering. After the first screw,
Undo is enabled. Pausing hides the frozen board from accessibility,
and Resume keeps the screw parked.

The unseeded audit checks overlapping viewports from the opening
board through End board, and from Pause and both result pages through
Back to menu. It clears board 1, waits for the win to save, advances,
ends board 2 and starts it again with one saved win and an empty rack.
The regular-size case includes Dynamic Type scaling. The largest-size
case checks the layout with the DEBUG AX5 and reduced-motion settings.

### Bottom row on board 5

On compact screens at accessibility text sizes, “Hidden screws count
too.” leaves room for the bottom Bar screw. The accessibility label
still explains that each mark’s count includes covered screws, even
when VoiceOver hints are off.

In `testBoardFiveRestartGuidanceAtLargestText`, compare
`restart-initial-AX5`, `restart-undone-AX5` and `restart-opening-AX5`.
All nine targets must fit before scrolling. The test presses the lower
Bar and Undo directly, then checks the same opening after a full rack
and Restart. Listen for the full count explanation in each state.

Take the upper Bar screw and both Plus screws. Compare `restart-two-AX5`,
`restart-three-AX5` and `restart-back-AX5` after Undo. On iPhone the rack
should stay in place as the advice changes from two undos to three and
back. Check that the Plus leaves the rack and returns, Pause and Undo
stay reachable, and the longer warning still names the move count and
the restart route. Confirm the same information at a full rack.

### Bottom row on board 7

On compact screens at accessibility text sizes, the last board uses
shorter prompts and six points between rows. The full explanation
about exposed screws remains available as an accessibility hint.
The earlier [edge press](../../roadmap/audits/mobile-navigation-contact.md#bottom-screw-on-board-7)
prompted a test that checks all nine targets before any move. Each
target must measure at least 44 points on both axes and fit in the
scroll viewport, clear of the top and bottom 44 points of the window.

Compare `bottom-target`, `bottom-removed` and `bottom-restored` on
iPhone 12 and iPad (9th generation). On both simulators the board
stayed in place when the hint changed. The first and last captures
matched below the top 50 points. The standard-size view on both and
the iPad AX5 opening also matched the earlier captures at `f3f6803`.
On the AX5 phone scroll down for the full rack and legend.

### Legend at the largest text size

Compare board 7 against `3ac7f89`. At standard text size the rendered
pixels in `counts-06` matched below the top 50 points on each device.
At AX5 the colored squares in `counts-06-AX5-scroll` grew from 28 to
64 points. The symbols grew too. On the iPad, for example, the dark
part of the bar grew from about 12 to 28 points wide.

On the iPhone 12 the first swipe showed the hexagon, star, square and
triangle. The next capture, `counts-06-AX5-bottom`, showed the triangle,
plus and bar. On the iPad (9th generation) one swipe showed all six.
In the grayscale preview the six shapes remained distinct. The counts
matched the board, including the fully covered plus. The app-hosted
test checks the rendered size of each square. The UI test checks the
Plus legend entry names the panel and says two screws are left and covered.
Hardware grayscale and VoiceOver speech still need a device check.

### Undo beside Pause

At compact widths with accessibility text, a single Undo stays in the
heading for the whole attempt. The two labels share a row when they fit
and stack otherwise. The iPhone 12 showed both words on one line at AX5
after we reduced the padding. At standard size and on the full-width
iPad, Undo stayed by the rack.

Compare `counts-06-recovery`, `paused-06-AX5-resumed` and `rack-full-AX5`.
On both simulators the warning and Undo were fully visible. A direct
press after Resume restored the bar screw. A direct press on the full
rack restored the plus screw. The [bottom row](#bottom-row-on-board-7)
previously required scrolling on iPhone. Verify keyboard and VoiceOver
focus separately.

#### Earlier stacked layout

The first AX5 layout stacked two bordered buttons on the iPhone 12.
In `pause-06-AX5-opening` the middle screw on the hexagon panel was
below the visible board. XCTest still reported it as hittable. The
screw stayed in place on both attempts. The simulator log recorded
both presses as edge touches delivered to the app, with no input fault
reported by the runner. Keep the nine-screw test and its ordinary press
behaviour when changing this layout.

### Before moving Undo

In 10.3e, both portrait simulators showed the entire Paused heading and
Resume button on board 2 at standard size and board 7 at AX5. The iPhone
also showed the full title after starting from a scrolled menu. Compare
`counts-06-recovery`, `paused-06-AX5` and `paused-06-AX5-resumed`. The
resumed iPhone view needed one swipe for Undo. The iPad showed Undo
alongside the rack. Touch tests leave keyboard and VoiceOver focus open.

### Before moving Resume

In 10.3d, the iPhone 12 stacked Pause below the board number at AX5.
The iPad (9th generation) kept both on one line. After a wrong first
move on board 7, the whole Pause button was visible on both. On iPhone,
Resume still required scrolling. On iPad it was partly visible.
Compare `paused-02` and `paused-06-AX5`
from the [action audit](../../roadmap/audits/board-actions.md#pause-placement-checks).

### Before moving Pause

At `8ec0e50`, the seven-board version passed three app-hosted tests
and five UI tests on each of iPhone 12 and iPad (9th generation),
iOS Simulator 26.0. The AX5 test checked all nine opening targets
on the last board. On the phone, scrolling was needed for the complete
legend and Pause. See the [current work log](../../roadmap/plans/continuous-improvement.md)
for the remaining checks and the [board action audit](../../roadmap/audits/board-actions.md)
for the confirmation and contrast changes.

### Earlier six-board version

On 2026-12-12 the inputs committed in `9125aa4` passed three app-hosted and three UI tests on each geometry without retries or skips. The runs used Xcode 27.2 and iOS Simulator 26.0, iPhone 12 and iPad (9th generation), in portrait. On both, the overlapping panels, full rack and first move were legible. At AX5 the iPhone put Undo below the rack and the iPad kept them on one line. The controls stayed reachable. The matching appearance of Pause and End board is tracked as [10.3b](../../roadmap/plans/continuous-improvement.md).

The initial default and AX5 iPhone audits each reported a missing description on the artwork. Grouping the panels into one layout summary resolved that finding. The next audit isolated a five-point decorative dot as a small hit region. The grid now draws in a single canvas. Both failures repeated on retry and the simulator log scan found no input fault or launch timeout. Neither finding has a test exception.

The checks cover hit regions, descriptions and clipping on the opening play screen. The [module tests](../../Tests/UnscrewTitleTests/UnscrewTitleModuleTests.swift) exercise interruption, restart, the reduced-motion setting and all six solutions. Full page-by-page audits, system text sizes, rotation, dark appearance and keyboard traversal remain open. A requested announcement does not verify audible VoiceOver output. Follow [P-12](../../roadmap/polishing.md) and the [hardware check](../../docs/hardware-check.md) before distribution.
