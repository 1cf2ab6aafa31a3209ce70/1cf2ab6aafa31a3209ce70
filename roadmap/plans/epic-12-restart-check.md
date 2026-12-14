# Epic 12 excavation restart check

[Epic 12](../epics/12-dig-title.md) starts with the 2D SpriteKit prototype
once Epic 10 exits. A player who restarts should see flat ground and the
original collectibles, and be able to dig and collect them again. The
existing restart cases check the rule digest, replay and node counts.
Check the rendered terrain and marker too.

## Comparison

The two counted iPad runs grew by 12.31 and 12.25 MiB from cycle 1 to
cycle 5, with four consecutive increases above 1 MiB in each run. Both
iPhone runs stayed void after three attempts each. Use the iPhone reports
as diagnostics. [Spike 11 restart results](../audits/spike-11-dig-feasibility.md#restart-cycles-and-correctness)

Test whether reusing the presented scene and tile map reduces that
growth. [SpriteDigEngine](../../experiments/dig-feasibility/Sources/Engine/SpriteDigEngine.swift)
currently recreates both on reload. Active node and subscription counts
stayed constant in the measured runs. Compare the existing restart path
with a candidate that resets the reused renderer. Keep the rules, trace,
timing harness and snapshot points fixed. Preserve the reload epoch so a
late tile update from before Restart cannot restore the old excavation.

### Rendered restart regression

Add one SpriteKit case to [DigSessionTests](../../experiments/dig-feasibility/AppTests/DigSessionTests.swift).
Use the [fixture’s first trench](../../experiments/dig-feasibility/Sources/DigCore/Spike11Fixture.swift)
and run with Reduce Motion so collection hides the marker immediately.

1. Capture the initial tile group and visible marker for item 0 at grid
   column 10, row 4. The SpriteKit map inverts the fixture row.
2. Drive the fixture’s first 100 commands through the session and let
   the renderer catch up. Verify that the actual tile group changes and
   the marker is hidden. Verify both preconditions before testing Restart.
3. Restart through a new shell load request. After tile installation,
   verify scene and tile map identity, the initial tile group, and a
   visible marker with its initial appearance. Verify the rule digest
   matches the opening state. Repeat the dig and check that the tile
   updates and the marker can be collected again.

Run this case separately from the timing tests. The timing tests use
one app process for all five restarts and take the same snapshots after
each settle and two seconds idle. Keep screenshot capture and any
retained renderer references in the correctness check.

### Simulator measurement

1. In one host session, run the unchanged Spike 00
   `PlatformBaselineUITests/PlatformBaselineUITests/testBoardPanelTerrainAndLifecycle`
   test once each on an owned iPhone 12 and iPad (9th generation) using
   the [calibration commands](../../experiments/platform-baseline/README.md#build-and-run).
   Use a fresh result bundle for each geometry and retain its test log.
   Read `SPIKE00 TERRAIN` for p95 ≤ 20 ms, p99 ≤ 25 ms and at most 0.5% of
   intervals above 33.3 ms. Divide the reported count above 33.3 ms by
   the terrain interval count. Record a calibration miss and defer the
   comparison when the host fails this check.
2. On that host and runtime, run the existing verifier for the baseline
   and the candidate in separate fresh evidence directories. Select
   both geometries by leaving `--model` unset. The verifier owns and
   cleans up its simulator for each geometry and runs both
   `SpriteTimingTests` cases with optimized Debug code.

   ```sh
   GAMECORE_SIM_RUNTIME_VERSION=26.0 python3 experiments/dig-feasibility/scripts/verify.py \
     "$evidence" --candidate sprite --runs 2
   ```

   Set `evidence` to a new absolute path for each source variant. Each
   restart case performs five Pause → Restart cycles. Each cycle runs
   the first 100 commands of trace S at 10 per second, settles, and
   samples `phys_footprint` after two seconds idle. Read the recorded
   reload time through the renderer’s tile installation completion signal.
3. Use `measurements.json` and `receipt.json` together. An idle-window
   miss voids the attempt, including its restart measurements. The
   verifier makes up to two additional attempts for a void run. Keep
   those reports and any XCTest retries, and use the performance verdict
   alongside the test result. Compare runs with matching inputs and
   host conditions, two counted runs per geometry for each variant.
   Record unknown results when calibration or attempts leave a gap.

### Restart evidence

| Check | Existing expectation for each counted run |
| --- | --- |
| Footprint | Cycle 5 minus cycle 1 is at most 8 MiB. Fewer than four consecutive deltas exceed 1 MiB. Report snapshots above 133 MiB. A zero sample can mean the sampler failed. |
| Reload | Each reload takes 0–500 ms. Entity and subscription counts equal cycle 1 throughout. |
| Rules | Every restart restores the initial state. The run matches the headless replay and refuses no input. |
| Rendering | The separate regression confirms the terrain tile and collectible reset, and scene and map identities survive Restart. |

Keep the unchanged [Spike 11 workload and budgets](../audits/spike-11-dig-feasibility.md#workload-and-budgets-fixed-before-the-runs).
Report the sustained scene-update and visual lag results alongside the
restart verdict. The prior iPad sustained interval miss remains open.
Retain the calibration logs, XCTest bundles for failures or retries,
per-cycle JSON, both source inventories, toolchain and runtime, and the
before/after restart results. Remove successful derived builds once the
receipts are secure. If measured growth persists after verified reuse,
record that result before investigating other resource lifetimes.

## Planning checks

On `fff5e89`, a host-side replay of the first 100 commands collected
item 0 and changed the rule-derived depth band of cell (10, 4) from
0 to 8. Restart restored the opening digest, band 0 and the uncollected
item. Repeating the prefix reproduced band 8 and the same dug digest.
The verifier passed its eight mocked scenarios. Recomputing the
archived verdict counted the two iPad runs and excluded both void
iPhone runs. The SpriteKit regression and the timing comparison await
the Epic 12 implementation.
