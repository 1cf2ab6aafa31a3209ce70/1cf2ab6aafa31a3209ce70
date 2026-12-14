# Game research

## Identify the player's decision

Compare the same decision under different rules. For example, moving a bolt to a vacant hole, parking it in a rack and sorting it into a color tray create different failure states. Keep their capacity and victory rules separate, even when titles or art look alike.

Sample an introduction, a later constraint and a failed attempt or recovery when evidence allows. Look for the smallest action that changes the player's options.

| Question | Evidence to capture |
| --- | --- |
| What can the player choose? | Visible targets, selection, cancellation, invalid inputs, hint cues and timing |
| What changes after the action? | Previous state, input, intermediate motion, settled state and newly legal moves |
| Where does difficulty come from? | Added constraints, dependencies, resource limits, time pressure and the cost of a mistake |
| What happens on failure? | Deadlock detection, undo depth, retries, checkpoint loss, assists and payment or ad gates |
| Who can read the board? | Shape cues, motion settings, text scaling, touch targets and sound-independent feedback |

## Read footage conservatively

Use YouTube titles and chapters to locate examples. A description supports only its author's claims. A transcript supports what the narrator says. Label each separately. If playback is unavailable, keep a visual check open and continue with other evidence.

For accessible footage, cite the video and time interval. Inspect the state before input, the transition and the settled result. Sample consecutive frames around fast contacts. Check for cuts, speed changes and occlusion. Distinguish a visible overlap from a collision that changes motion. Avoid inferring physics constants or hidden logic from rendered motion alone.

Example test for a pivoting strip: hold the layout fixed, change one support and compare which fasteners remain reachable after settling. Check whether undo restores the same choices. When timing matters, repeat with reduced motion and compare legal moves separately from animation duration.

## Turn evidence into a test

Describe the pressure or choice worth exploring in an original design. Keep a reference-only or out-of-scope disposition for mechanics that conflict with the product's constraints. Propose a small, reversible test with a baseline and a failure case. For balance, compare equivalent states or routes and report the measured range and sample. Separate calculated solvability from a player's ability to discover a solution.
