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
| 10.1 | Understand the first move and clear the first panel | Replay all boards, reject invalid content, verify undo and a blocked rack |
| 10.2 | Play the opening set, recover from mistakes and keep progress | Run the actual title on both geometries, including pause, restart and relaunch |
| 10.3 | Read the board and find recovery controls at large sizes | Review normal and AX5 screens on both geometries and exercise the accessibility tree |
| 10.4 | Encounter progressively harder choices after the tutorial | Inspect the opening levels for forced moves and traps, use the results to design the next set |
| 10.5 | Reach the last board and replay offline | Run the full release checks, update the title records and check the epic exit criteria |

## Evidence

The starting point is integration `1705064`, promoted unchanged to main
`9dad941`. Epics 09A and 09B are closed for rules, levels and play. Few
Tiles scoring remains proposed under ADR-011. It does not block Epic 10.
