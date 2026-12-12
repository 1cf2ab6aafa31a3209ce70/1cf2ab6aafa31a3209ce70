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
