# ADR-012 — Panel Shift

2026-12-12 · Provisional playtest rules for [Epic 10](../epics/10-unscrew-title.md)

The working name is **Panel Shift**. The stable title ID is `unscrew`.
The first set tests whether a player can read an overlap and plan around a
limited number of spare holes. There is no timer, score or penalty for undo.

- A board has five columns and five rows. Straight panels start on
  contiguous horizontal or vertical cells. Each carries two end screws
  and may carry a third between them. A panel covers screws beneath its
  settled footprint, including any open holes in the panel.
- Tapping an exposed screw transfers it to the next empty hole in the rack.
  Holes are interchangeable. With one screw left, a panel hinges around
  the screw. It can rest against a strip in the same layer and continue
  swinging when that support moves or drops. A centered or already
  hanging panel stays in place. A swing can expose or cover screws
  without freeing rack space. With no screws left, the panel frees its
  rack space in the same move. Its falling edge can glance off a strip
  in the same layer and tip forward as it exits.
- An empty board wins, even if the last screw filled the rack. A full rack
  with panels remaining stops play. Undo restores one whole move, including
  any panel it released. End board records no progress. Restart resets the
  board. A win is final and unlocks the following board. After all wins,
  Next board wraps. Only completed levels persist.
- Native buttons expose each available screw by panel and position. The
  same rules guard every input. The collision solver walks each hinge
  toward gravity in one-degree steps and rechecks each support as
  neighboring strips move. Panels can overhang the board and cross
  at different depths. Recovery search keys on the removed screws
  and resting angles. Animation follows the synchronized contact
  path when multiple panels swing together. A free hinge can overshoot
  within its available clearance. Reduce Motion uses the same settled
  pose directly. The final fall can finish after the win is recorded.
- Author panels from back to front. Record a solution as the sequence of
  zero-based cells, numbered left to right, then top to bottom. The validator
  replays it through the play rules. A cell can refer to a newly uncovered
  screw later in the sequence. Same-layer overlap is invalid. Different
  valid solutions are welcome.

These are reversible design choices for local testing. The original six
boards gained an intermediate board on 2026-12-12. The [opening analysis](../audits/panel-counts.md)
records the new order and compatibility with earlier progress. Assess
difficulty and accessibility before settling the full level count or
marking the epic complete.
