# Navigation contact-duration investigation

**Date:** 2026-10-04; recurrence recorded 2026-10-16. **Status:** Full hosted acceptance passed at `0b85d51`; U10 addressed for that revision. A same-source iPad recurrence at `2dc849e` (N06) is the first instrumented failure and shows a Pause action that was not entered. Earlier failures remain recorded; the mechanism is still unobserved.

Two hosted failures retained a centered 50 ms XCTest tap without the expected shell transition. The trial changes only the shared UI-test helper to one native 150 ms press. It changes no production source, fixture selection, retries, scrolling, waits, assertions or timeout allowances. The existing existence/reachability and caller transition checks remain mandatory. A press request does not itself prove delivery or SwiftUI action entry.

## Failure evidence

| Run / checkout | Observation | Identity and retained evidence |
| --- | --- | --- |
| [PR 7 required run 37076170694](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37076170694), actual merge checkout `e32f2cb5078142dbbe58cf835ba8a28ba3590010`, PR head `c9e9000e1ce1e8a12a5a0efe3cd88b61ee430fe4` | Navigation test's first Pause targeted `(195,607.6667)`, centered within `(24,574.7,342,66)`. The playing screen remained visible; `Missing heading shell.paused`. Case 91.430 s, below its 180 s cap. | Clean 58-input inventory matches PR-head bytes. The merge object was unavailable locally, so no independent merge-object comparison is claimed. Artifacts `/private/tmp/gamecore-pr7-navigation-evidence`; hierarchy and video `/private/tmp/gamecore-pr7-navigation-attachments`. |
| [Post-merge integration run 37074780990](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37074780990), `a4b431aaf2f6d2cc921f796e4ead590c4894007c` | Large Text test's Resume targeted `(195,469)`, centered within `(24,434,342,70)`. The paused screen remained visible; `Missing control shell.complete`. 23/24 app/UI tests passed. UUID fixture setup succeeded; this was not the prior destructive-setup failure. | Clean 39-input inventory verified against the merge revision, earlier PR merge and head. Receipt/attachments `/private/tmp/gamecore-postmerge-integration-failure`. |

Both used Xcode 26.6 (`17F113`) and iOS Simulator 26.5. Video and AX establish the observed screen and advertised control location, not callback entry. Existing logs have no action journal to distinguish delivery/recognition failure from a later lifecycle/audio state reversal. No retained touch-rejection or hang record was found in the narrow console query; that absence is not proof that such events did not occur. Do not attribute the failures to an OS defect, hosted load or short-touch suppression without further evidence.

## Unchanged local baseline

At clean `c9e9000e1ce1e8a12a5a0efe3cd88b61ee430fe4`, the original input helper passed Navigation, Foreground/Rotation and Large Text on each iPhone 12 and iPad (9th generation): **six executions**, zero failures/skips/expected failures/runtime warnings. Xcode 27.0 (`27A266a`), iOS Simulator 26.0 (`23A5287g`). This toolchain/runtime differs from the failing hosted environment and does not supply changed-source acceptance.

Inventory: `/private/tmp/gamecore-navigation-baseline-20261004/inventory.json`; summaries `/private/tmp/navigation-baseline-iphone-summary.json` and `/private/tmp/navigation-baseline-ipad-summary.json`. Original UI-source SHA256: `2d5b467e4ca8c9f1f1dd977997bce1ee1ac421f16b98d23980a1f7fa97d9556c`.

## Controlled single-change trial

The shared helper at `Tests/DevelopmentTitleUITests/DevelopmentTitleUITests.swift` sends `button.press(forDuration: 0.15)` instead of its default tap, once per helper invocation. Existing direct native exporter/alert actions and scrolling gestures are unchanged. Independent review `/private/tmp/navigation-contact-review.md` accepts this as a narrow input hypothesis, not a demonstrated product correction. No action-entry instrumentation was enabled during the original trial because it would alter timing and confound the single change. The later diagnostic follow-up below is a separate source revision.

| Evidence | Result |
| --- | --- |
| Changed-source local focus: `/private/tmp/gamecore-navigation-contact-20261004`; captured checkout `c9e9000…` with reviewed test change uncommitted, 58 inputs, Xcode 27.0/iOS 26.0 | Six executions passed: Navigation, Foreground/Rotation and Large Text on both geometries. Zero failures/skips/expected failures/runtime warnings; owned shutdown/delete succeeded. All 58 captured input bytes match code commit `a72a1645bcbbb7e9e21f5c8217606c4584e18d06`. |
| [Hosted run 37253122290](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37253122290) on Xcode 26.6/iOS 26.5 | Code commit `a72a164`; canceled before acceptance completed at the user’s explicit request to stop tests. Duplicate push run 37253119779 was also canceled. This canceled execution supplies no hosted acceptance. PR 7 was subsequently merged with the user’s authorization; its later verified run is recorded separately below. |

Captured changed UI-source SHA256: `b46bcaf9cc8315660606f8dd500ba0afd4c68cec65ac78728ccd78362a0a036d`. All 58 changed-source input hashes match committed `a72a164`; only this UI file differs from the unchanged baseline. A green unchanged baseline or historical CI run cannot replace current hosted acceptance.

If the trial fails, return to action-entry/state diagnostics before another targeting or product change. If it passes, record acceptance for the tested input and revision while leaving the original delivery/recognition mechanism explicitly unproven. Keep ordinary state, persistence, geometry and explicit-resume postconditions; do not retry activation or rerun until green as a substitute for evidence.

The [local evidence receipt](mobile-navigation-contact-evidence.json) preserves the 58 input hashes, per-model summaries and cleanup verification, separately from canceled hosted acceptance.

## Subsequent hosted evidence

[PR 7](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/pull/7) merged as `cb11d713f0641d47bd59b85fe64dbe4401d70486` with user authorization after the testing stop. Its [later complete hosted run 37255509103](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37255509103) passed both geometry jobs: 72 distinct package checks, 11 CLI rejection cases and three mobile builds per job; 26 app/UI tests per geometry; six selected restart invocations and both save-byte-preservation/fixture-removal proofs. All summaries reported zero failures, skips, expected failures and runtime warnings. Each clean artifact’s 58 inputs matched `cb11d71` and the later `d4cb256` foundation inputs. Owned shutdown/delete logs were empty and the native steps/jobs succeeded; no final hosted device-list snapshot was retained. Receipt: `/private/tmp/gamecore-navigation-cb11-receipt.json`.

The [later integration run 37259795034](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37259795034) at `d4cb256d31a3043c3566c4ce9549ebbe19b088b6` passed iPad, but iPhone passed 25 of 26 app/UI tests. `testForegroundRequiresExplicitResumeAndRotationPreservesPlay` returned from Home, reached Paused and sent a centered 150 ms Resume contact at `(195,593.6667)` inside `(24,560.7,342,66)`. Paused remained visible and `Missing heading shell.play` failed before rotation began. The case took 101.505 seconds, below its 180-second cap; no skips or runtime warnings were reported. Its clean 58-input inventory matched the exact revision and the prior passing foundation input bytes. iPhone restart proof was not reached; owned shutdown/delete logs reported no error. Diagnosis: `/private/tmp/gamecore-navigation-d4-diagnosis.json`.

These two same-input executions establish a passing historical run and a later failure, not repeat reliability or a repaired activation mechanism. Without action-entry/state records, the failure cannot distinguish missed SwiftUI action entry from a refused transition or subsequent lifecycle/audio pause. Spike 06 [PR 8](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/pull/8) is merged; its focused experiment evidence remains separate from foundation navigation acceptance.

## DEBUG diagnostic follow-up

Revision `26f7664` adds a fixture-only [action/state journal](../../Packages/GamePlatform/Sources/GamePlatform/ShellActionJournal.swift), real controller decision tags and two focused app-hosted tests. Revision `e8158f2` adds the bounded [collector](../../scripts/run-mobile-tests.py) and manual three-case [workflow selection](../../.github/workflows/mobile.yml). Journal construction requires the existing validated UI-test UUID namespace; absent or invalid selection creates no diagnostic observer. Release excludes the diagnostic API, journal and wiring. The original action executes exactly once; pause/resume acceptance/refusal and existing audio recovery branches are recorded without extra recovery calls. Published snapshots use emitted flow values. Native contacts, scrolling, strict UI postconditions and timeout allowances are unchanged.

Records contain only generated fixture/launch/request identities, fixed event/state/pause-reason tags, readiness flags, sequence and `Date` wall time. They contain no save bytes, preferences, free-text errors or user content. No `ProcessInfo` uptime API was introduced. Capture caps the whole journal at 512 records/128 KiB and reserves a truncation marker before enqueueing; a serial utility queue owns the private writer. File protection and backup exclusion follow the existing mobile policy, including the documented absent-metadata simulator limit. The collector runs before restart/container changes and owned cleanup, accepts only canonical UUID paths under the known owned app container, refuses symlinks/nonregular files and caps collection at 64 entries/128 KiB aggregate. Optional failures are retained as diagnostic errors and do not gate actions or replace the native result.

Local validation executed two journal test methods on one owned iPhone 12 simulator with matching before/after compiled source hashes, zero failures/skips/expected failures/runtime warnings and successful shutdown/delete. Four collector filesystem scenarios passed: regular, symlink, oversized and missing journal. Static foundation policy and generated-project currency passed. Debug and Release simulator builds passed with two build jobs and one architecture. Raw packaged Mach-O inspection found DEBUG diagnostic markers in Debug and none in Release; an initial strings-only probe did not observe every debug symbol name and is not the retained proof. Swift attribute casts and test initialization were corrected before passing execution. Release proof: `/private/tmp/gamecore-navigation-diagnostic-release-proof.json`.

The [manual hosted diagnostic run 37268374149](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37268374149) passed both jobs at clean `e8158f2`; all 60 inventoried inputs matched that revision. Navigation, Foreground/Rotation and Large Text passed on iPhone 12/iPad (9th generation): six executions, zero failures, skips or runtime warnings, with successful owned cleanup. All three case-mapped journals per geometry were complete and contiguous, without collection/writer errors or truncation. Each case recorded `button.resume` → `resume.entered` → `resume.accepted` with playing state → `resume.returned` with playing state. This proves accepted Resume transitions in these instrumented executions. The run deliberately omitted package verification and restart proofs. Default push/PR validation still runs the full checks; full acceptance for that diagnostic revision was still pending at this stage. Instrumentation changes timing, so this pass does not establish the cause of earlier uninstrumented failures.

Missing action records remain inconclusive without a later committed same-launch event bracketing the contact and no writer error, truncation or tail-loss uncertainty. Wall time can change; sequence defines capture order within a launch. Published state is not proof of rendered UI/AX state. Interpret journals together with retained contact geometry, screenshots, video and AX. Do not force callbacks, clear blockers, retry activation or relax postconditions.

The [full hosted acceptance run 37269199562](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37269199562) was dispatched once at `e8158f2` with `navigation_only=false`. The iPad job passed package/build checks but failed the full app/UI suite: 27 of 28 tests passed, with no skips or runtime warnings. Large Text failed its initial Start → playing assertion in 45.931 seconds; Resume and rotation were not reached. The final hierarchy showed Ready to practice, Local data saved and Start at `(85,403.5,640,70)`. Its 60 clean input hashes matched `e8158f2`; restart proof was not reached. The case-mapped journal had one launch and contiguous sequence 1–10, but ended about 0.49 seconds after its header, long before the Start contact at 27.84 seconds. Start entry was not instrumented and no later event brackets that contact. The early readiness flags are not evidence of readiness at contact time; neither callback non-entry nor a controller rejection is established. iPhone passed all 28 app/UI tests and all three selected restart invocations with byte-preservation/removal proof. Its success does not supersede the iPad failure. This run does not close current acceptance. Retained iPad evidence: `/private/tmp/gamecore-navigation-full-hosted-37269199562/ipad9`.

## Start-boundary diagnostic extension

Revision `0b85d518394ab51df9580aaa46d74a4a1c93731c` addresses the observation gap exposed by the full iPad failure. The journal now records fixed `button.start` and `start.entered/accepted/refused/returned` tags around the original short-circuit readiness/recovery/flow guard and original loading call. No guard, action, contact, retry, assertion or timeout changed. A fixture-only five-second `state.checkpoint` records current state/readiness through the same bounded queue. Its task holds weak journal/controller references across sleep, cancels on replacement/deinitialization and exits on cancellation or capture truncation. It invokes no product action and adds no payload categories or privacy APIs. Record/byte/collection caps and Release exclusion remain unchanged. Checkpoints can supply later same-launch continuity anchors; an absent or interrupted checkpoint still does not prove nonactivation.

The two existing journal test methods passed against unchanged before/after compiled source hashes with successful owned cleanup. The updated method checks an actual refused Start in splash and accepted Start in loading. Those short methods do not execute the five-second checkpoint; hosted rows must establish its actual continuity, as the final run below does. The Release incremental simulator build passed. Raw packaged Mach-O inspection found `ShellActionJournal`, `shellDiagnosticAction`, `diagnosticEvent`, `GAMECORE_JOURNAL_UNAVAILABLE`, `state.checkpoint` and `start.entered` in Debug and absent in Release; proof: `/private/tmp/gamecore-navigation-start-release-proof.json`. The focused two-method receipt is `/private/tmp/gamecore-action-journal-start-unit-20261004/receipt.json`. A [new full hosted run 37270994911](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37270994911) was dispatched once at exact `0b85d51` with `navigation_only=false`. Its verified results are recorded below. The `e8158f2` launch-only journal remains historical and cannot retroactively report Start delivery or current readiness.

## Verified current hosted acceptance

[Full run 37270994911](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/37270994911) passed both geometry jobs at `0b85d518394ab51df9580aaa46d74a4a1c93731c`. Both clean artifacts’ 60 inventoried input hashes matched that exact revision. Each job passed 72 distinct package checks (34 core, 31 platform, seven content), 11 CLI rejection cases and all three mobile builds; 28 app/UI tests per geometry; three selected restart invocations with save-byte preservation and fixture removal. All main/restart summaries reported zero failures, skips, expected failures and runtime warnings. Owned shutdown/delete succeeded. Package/build checks repeat per job; this is 72 distinct checks, not 144 different tests.

All six case-mapped UI journals per geometry were healthy, complete and contiguous, with no writer/collection errors or truncation. iPhone contained 237 rows including 51 checkpoints; iPad contained 251 rows including 65 checkpoints. Every UI case had a checkpoint after Start, and accepted Start reached playing state, including the previously failing Large Text case. These rows establish callback acceptance and later state in the executed instrumented cases; they do not retrospectively explain earlier uninstrumented failures. The [combined hosted evidence](mobile-navigation-hosted-evidence.json) retains exact manifests, scoped prior results, journal checks and final restart/cleanup proof.

## Post-acceptance same-source recurrence

[Push run 38865714337](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/38865714337) tested `2dc849ed2d33894e86a3f8ae0feb42fd1ac2f490`, the head of promotion [PR 10](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/pull/10). It differs from `0b85d51` only in six `roadmap/audits` files, none inventoried; all 60 inventoried input hashes match `2dc849e`. Xcode 26.6 (`17F113`), iOS Simulator 26.5 (`23F77`). iPhone passed. iPad passed package/build checks and 27 of 28 app/UI tests. `testNavigationSuccessFailureResumeAndRestart` failed `Missing heading shell.paused` at helper line 257 in 162.095 seconds, below its 180-second cap. Restart proof was not reached.

The failure came at the second Pause, after a complete first cycle and a second accepted Start. The retained synthesized-event record shows one 150 ms press at `(405,616)`, centered within Pause `(85,583,640,66)` in an 810×1080 window. The final hierarchy still showed the playing controls at the same frames, with Local data saved.

The case-mapped journal (`82124D54…`) had one launch, contiguous sequence 1–67, and no missing, truncated, partial-parse or collector errors. The first Pause recorded `button.pause` → `pause.entered` → paused → `pause.accepted` → `pause.returned` (19–23). The second Start recorded `button.start` → `start.entered` → loading → `start.accepted` → `start.returned` → playing (42–47). Rows 48–67 are checkpoints only: playing, input active, no pause reasons. Checkpoints 62 and 63 fall about 2.6 seconds before and 2.7 seconds after the contact record, and four more follow. No `button.pause` or `pause.*` row exists after the second Start.

The retained screen recording, sampled at 30 fps, shows Pause in its pressed appearance for about 0.13 seconds at the contact time, then a normal release fade; the playing screen remained. No pressed frame was sampled before the successful first Pause transition in the same launch.

By the criterion above, later committed same-launch events bracket the contact without writer, truncation or tail-loss uncertainty. **The Pause `ShellActionButton` action was not entered for this on-target contact, although the button rendered its pressed state.** Controller refusal and lifecycle/audio pause are excluded for this failure. The remaining gap lies between SwiftUI press recognition and Button action dispatch, for example a canceled touch; the current journal cannot observe it. This one failure does not establish frequency, behavior on hardware, or hosted load as a cause.

The same tree passed both geometries in [PR run 38865722682](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/38865722682), and at tree-identical `d57d81c` in [main push 38867373659](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/38867373659) and [integration push 38867431544](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/38867431544). Integration push 38865389607 at `3217ffb` was canceled by the workflow concurrency group when `d57d81c` reached the same ref; it supplies no result. Passing runs do not supersede the failure.

Next, add a passive DEBUG observation before any targeting, retry or product change. Recording shell ScrollView phase transitions (`onScrollPhaseChange`, available at the iOS 18 deployment target) would show whether the scroll view claimed the contact. Capturing Button press state would require a different button style or an added gesture, which changes the arbitration under test. The [combined hosted evidence](mobile-navigation-hosted-evidence.json) records this run under `postAcceptanceRecurrence`. Raw evidence: run artifact `mobile-validation-evidence-ipad9`.

## Scroll-phase observation for N06

Revision `07bd2a5` adds one passive DEBUG observation. `SharedShellView` reports the shell ScrollView's `onScrollPhaseChange` transitions through a DEBUG-only environment closure. The fixture journal records fixed `scroll.idle`, `scroll.tracking`, `scroll.interacting`, `scroll.decelerating` and `scroll.animating` tags, or `scroll.unknown` for a future phase, with the usual state snapshot. Journal construction, payload categories, caps and Release exclusion are unchanged. No action, contact, scrolling, retry, assertion or timeout changed. The existing journal test now checks the five tags and their order.

Local validation used clean `07bd2a5` with Xcode 27.1 (`27A9275`) and iOS Simulator 26.0 (`23A5287g`), which differ from hosted CI. `scripts/verify.sh` passed: 72 package checks (34 core, 31 platform, seven content), 11 CLI rejection cases and three builds. The full iPad (9th generation) suite passed 28 app/UI tests and the restart proof, with owned cleanup. Its six journals were complete, contiguous and untruncated; each launch recorded one initial `scroll.idle` and no other scroll phase. The iPhone 12 navigation-only run passed its three cases and supplies the positive control: reveal drags recorded `scroll.interacting` followed by `scroll.decelerating` or `scroll.idle`, while Start, Pause and Resume contacts recorded no scroll phase. Raw packaged Mach-O inspection found the new markers in the Debug dylib and in neither Release binary. Evidence: `/private/tmp/claude-501/-Users-d-Projects-dev-gamecore-gamecore/27d7b746-decd-4104-8575-beca17a8cb23/scratchpad`.

For the next missed-action failure, a `scroll.tracking` or `scroll.interacting` row between the contact and the following checkpoint means the scroll view claimed the touch. No scroll row narrows the gap to the Button itself. Neither outcome alone justifies a targeting, retry or product change.

## Second instrumented recurrence, with scroll phases

[PR run 39160850417](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39160850417) for [PR 12](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/pull/12) tested merge checkout `4945d0c`, whose tree equals `e0b61a3`; all 60 inventoried input hashes match it. Xcode 26.6 (`17F113`), iOS Simulator 26.5 (`23F77`). iPad passed. iPhone passed 27 of 28 app/UI tests. `testNavigationSuccessFailureResumeAndRestart` failed `Missing heading shell.play` at helper line 257 in 95.474 seconds, and restart proof was not reached.

The failing contact was **Practice again** (`shell.result.retry`) on the success result screen, after accepted Start, Pause, Resume and Complete. The synthesized-event record shows one 150 ms press at `(195,374)`, centered within `(24,341,342,66)` in a 390×844 window. The final hierarchy still showed the success result with Practice again at the same frame.

The case-mapped journal (`9025051C…`) had one launch, contiguous sequence 1–45, and no missing, truncated, partial-parse or collector errors. Rows 38–45 show `result.success` published, then checkpoints only, all with persistence ready, no recovery required and the same current request. Checkpoint 41 precedes the contact record by about 4.9 seconds; checkpoint 42 follows it by about 0.2 seconds, and three more follow. No loading or playing state was published. `restart()` has no journal tag, but with a current request, persistence ready and no recovery its guard cannot refuse, so the absent loading state means the Retry action was not entered. **The only scroll row in the launch is the initial `scroll.idle`: the scroll view recorded no tracking or interaction around the contact.** The screen recording shows Practice again in its pressed appearance at the contact time, then a normal release; the result screen remained.

This is the same signature as the `2dc849e` iPad Pause failure, now on iPhone and on a different shell button: an on-target contact the button rendered as pressed, with no action. It is the first failure observed with scroll phases recorded, and it does not support the scroll view claiming the touch. The gap narrows to the touch reaching the app versus SwiftUI's Button dispatching its action. The next passive observation is a fixture-only record of UIKit touch phases (began, ended, cancelled) at the window, which would show whether the system canceled the touch or delivered its end without an action. One failure does not establish frequency or behavior on hardware. The [combined hosted evidence](mobile-navigation-hosted-evidence.json) records this run under `scrollPhaseRecurrence`.

## Third and fourth hosted failures

[PR run 39162857338](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39162857338) tested merge checkout `3e10bc6` (PR 12 head `ee50fcc` with the scroll-phase code); all 60 inventoried input hashes match it. iPad passed. iPhone `testForegroundRequiresExplicitResumeAndRotationPreservesPlay` failed `Missing heading shell.play` at the first Start, in 76.346 seconds. The synthesized-event record shows one 150 ms press at `(195,321.6667)`, centered within Start `(24,288.7,342,66)`. The case journal (`27F4A2E3…`) had one launch, contiguous sequence 1–22 and no collector errors. It stayed on the menu with persistence ready. Checkpoints precede and follow the contact record, and three more follow, with no `button.start` row, although Start is instrumented. The only scroll row is the launch `scroll.idle`. The recording shows one lighter frame near the release, less clearly than the earlier two. **Start's action was not entered, and the scroll view recorded no claim.** The same commit's push run 39162852799 passed both geometries.

[Integration push run 39166098886](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39166098886) at `75b2177`, which does not contain the scroll-phase code, failed iPad `testPlayerExportPresentsFilesAndCancellationKeepsProgress`: `Native Files exporter was not presented`. The 150 ms press at `(405,752.5)` was centered within Export local data `(135,726.5,540,52)`, a plain Button in the Settings Form, which has no journal tag. The final hierarchy, about 11.7 seconds after the contact record, still showed Settings with Export enabled and no exporter. Action non-entry is not established for this button. iPhone and the new iOS 18.0 minimum-runtime job passed in the same run.

All four failures follow long accessibility-query stalls in the test runner before the contact: about 74, 12, 42 and 67 seconds. In the third, the app's five-second checkpoint gap stretched to about 15 seconds during that stall, so the app's main actor was also delayed. Since 2026-10-16, 4 of 13 completed, uncanceled full hosted runs failed in this way; each failure was confined to one geometry. The signature is not specific to the shell ScrollView, to `ShellActionButton`, or to the scroll-phase change. The next observation stays as recorded above: fixture-only UIKit touch phases at the window, covering every button.

## Touch-phase observation for N06

Revision `7474e5f` adds the next passive DEBUG observation. When a validated fixture journal observes the controller, it exchanges `UIWindow.sendEvent(_:)` with a wrapper that reports each touch's `began`, `ended` or `cancelled` arrival and then calls the original implementation. The event is never altered, delayed or consumed. The journal records fixed `touch.began`, `touch.ended` and `touch.cancelled` tags with the usual state snapshot and wall time. It records no location, view or other new payload category; moved and stationary phases are not recorded. The observer, API and wiring are DEBUG-only, and ordinary launches never install it. The existing journal test checks the three tags and ignores other phases.

Local validation used clean `7474e5f` with Xcode 27.1 (`27A9275`) and iOS Simulator 26.0 (`23A5287g`). `scripts/verify.sh` passed: 72 package checks, 11 CLI rejection cases and three builds. The full iPad (9th generation) suite passed 28 app/UI tests and the restart proof, with owned cleanup. All six journals were complete and untruncated, and contiguous within each launch. Every UI contact produced `touch.began` then `touch.ended` before its button record, with no `touch.cancelled`. The iPhone 12 navigation-only run passed its three cases. Its Navigation journal recorded taps of 0.149–0.166 seconds from began to ended, and one 0.75-second reveal drag bracketed by `scroll.interacting`. The largest journal used 27.7 KiB of the 128 KiB cap. Raw packaged Mach-O inspection found the new markers in the Debug dylib and in neither Release binary. Evidence: `/private/tmp/claude-501/-Users-d-Projects-dev-gamecore-gamecore/27d7b746-decd-4104-8575-beca17a8cb23/scratchpad`.

For the next missed-action failure: `touch.cancelled` means the system canceled the contact. `touch.ended` with no action means SwiftUI received the full touch and ran no action, and the began-to-ended interval gives the press duration actually delivered. No touch rows at the contact means the event did not reach the app window. Interpret this with the bracketing checkpoints and video. Do not change targeting, retries or product code on this evidence alone.

## Fifth and sixth hosted failures

[Integration push run 39191221739](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39191221739) at `b161617` (scroll phases, no touch phases) failed two of three jobs. Both inventories match `b161617` on all 60 inputs. Xcode 26.6 (`17F113`). iPad passed.

- **iPhone, iOS 26.5 (`23F77`).** `testForegroundRequiresExplicitResumeAndRotationPreservesPlay` failed `Missing heading shell.result.success` at helper line 257 in 60.032 seconds. The contact was **Complete practice**: one 150 ms press at `(195,667)`, centered within `(24,634,342,66)` in a 390×844 window, after rotation back to portrait and a 14-second accessibility-query stall. The case journal (`5362DE39…`) had one launch, contiguous sequence 1–47 and no collector errors. The reveal drag's `scroll.interacting` → `scroll.decelerating` → `scroll.idle` ended about 22 seconds before the contact. Checkpoint 44 precedes the contact record by about 1.7 seconds and checkpoint 45 follows it by about 3.5 seconds, with two more after; there is no `button.complete` row. The recording shows Complete practice pressed for about 0.27 seconds, then a normal release; the playing screen remained.
- **Minimum runtime, iOS 18.0 (`22A3351`).** `testSettingsAndProgressPersistOnRelaunch` failed at line 308: Haptics stayed on. A 50 ms coordinate tap at `(345,313.67)`, on the trailing switch track of the Haptics row `(20,291.7,350,44)`, changed nothing. The same-geometry Sound and Music taps in the preceding ten seconds each published a flow update within about 0.2 seconds. The case journal (`9F55C354…`) shows those two updates, then checkpoints about 3.2 seconds before and 2.0 seconds after the Haptics contact, with no flow update. No stall longer than three seconds preceded it.

Since 2026-10-16, 5 of 15 completed, uncanceled full hosted runs failed. Run 39191221739 is the first to fail in two jobs.

The [PR 15 run 39192165136](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39192165136) passed with touch phases. Its six iPhone journals totalled 129,523 bytes, and its six iPad journals 129,180 bytes. The collector's shared 128 KiB budget had less than 2 KiB to spare on either geometry, so one longer case would have truncated evidence.

## Cause: simulator input injection

Each failed result bundle carries the simulator's unified log (`simctl_diagnostics/<device>/system.logarchive`), which the earlier analysis did not read. backboardd's `TouchEvents` log shows the cause at every N06 contact. XCTest plays each synthesized gesture through a new virtual touchscreen digitizer. backboardd registers that digitizer on one thread while another thread is already receiving the gesture's first events.

- **iOS 26.5: Pause at `2dc849e`, Retry at `4945d0c`, Start at `3e10bc6`, Complete at `b161617`.** The event thread finds the digitizer unknown and builds a second `BKDirectTouchState` for the same sender. The touch-down goes to that state and reaches the app, so the button renders pressed. The remaining 12 events, including the touch-up, go to the first state, which logs `didn't see a previous touch down or range-in event … skipping event` for each. When the virtual digitizer detaches 0.25–0.27 seconds later, backboardd cancels the orphaned contact. The app receives a canceled touch, and the button releases without its action. Each of the four runs logged exactly one `unknown digitizer` among its 59–65 synthesized gestures, 0.35–0.39 seconds before the failed contact's record.
- **iOS 18.0: Haptics at `b161617`.** backboardd initialized the touch state 357 ms after the digitizer attached; for the run's other 56 gestures this took 2–10 ms. The queued tap was then replayed with 5 ms between down and up, and the digitizer detached 1 ms later. The run's other 50 ms taps arrived as 66–73 ms. The Toggle did not change.

Load widens the race. The failures cluster with long accessibility-query stalls on the three-core hosted runner, where a fresh simulator is also busy with first-boot work such as push registration and poster rendering. The fault lies between XCTest and backboardd, before the app receives the touch. No app, SwiftUI or shell change can prevent it. A Feedback report to Apple should cite these log lines.

The Export failure at `75b2177` is a different problem, and it leaves N06. Its contact arrived intact: one touch state, 150 ms from down to up. Export ran: the app wrote the export file and requested the Files view service 0.4 seconds after the release. That service's first launch finished 24 seconds after the contact, but the test waited only 10 seconds. The exporter wait is now 60 seconds.

## One CI retry for N06

Because the fault is in the simulator's input path, running the case again is the right response. The [collector](../../scripts/run-mobile-tests.py) now passes `-retry-tests-on-failure -test-iterations 2` to the app and UI test invocation. A failing case runs once more in the same suite, and a second failure fails the suite. The restart proof is unchanged.

After each suite, the collector reads the result bundle and writes `<model>-retries.json`. It names every case with a failed repetition and its first failure message, prints a `RETRIED` line, and adds a warning annotation on GitHub Actions. When any case failed, it also exports the bundle's diagnostics and scans backboardd's log for both fault forms: `unknown digitizer`, or touch-state initialization more than 100 ms after the digitizer attached. It then prints `INPUT FAULTS <model>: <faults> for <failed runs>`, with a warning when a failed run has no matching fault. Against the six failed bundles, the scan found exactly one fault in each of the five N06 bundles, at the failed contact, and none in the Export bundle. Each scan took 2–9 seconds.

The retry hides no evidence. The failed iteration keeps its attachments and diagnostics in the result bundle, and its launch writes its own fixture journal. The collector's shared journal budget rises from 128 KiB to 1 MiB, because each journal already caps itself at 128 KiB. A local probe on Xcode 27.1 confirmed the semantics: a case that fails once then passes exits 0, and the result bundle records `First Run` failed and `Retry 1` passed.

A retry with a matching input fault needs no entry here. A failed run without one may be an app defect: investigate it and record it here. Two failures of the same case in one suite fail the job.

## Scroll- and touch-phase observers removed

The simulator log answers what the scroll-phase and touch-phase observers were added to show, so both are removed. The fixture journal no longer records `scroll.*` or `touch.*` tags, the shell ScrollView has no DEBUG scroll-phase hook, and `UIWindow.sendEvent(_:)` is no longer exchanged. Button, flow, lifecycle, audio and checkpoint records are unchanged. Journals from earlier runs keep their scroll and touch rows.

## N08: waits outlasted by one accessibility query

[PR 21 run 39272690215](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39272690215) passed, with one retried case on each geometry. The iPhone retry had a matching input fault (N06). The iPad retry did not, so it was investigated as a possible app defect.

On iPad (9th generation), iOS 26.5, `testNavigationSuccessFailureResumeAndRestart` failed its first run at launch, before any touch: `waitForSaved` gave up after 10 seconds without reading `Local data saved`. The app was not at fault. Its fixture journal (`080E8635…`) shows persistence ready within about 2 seconds of launch, with every later checkpoint ready and no recovery. The screen recording shows `Local data saved` 29 seconds into the test, before the check began at 31.5 seconds. The test runner then spent 9.4 seconds on a single query for the `save.status` element, which left no time for another evaluation within the 10-second wait. The menu check before it had been followed by a 6.6-second gap. These stalls match those recorded before the N06 failures on the loaded hosted runner. The retry passed in full.

The [PR 22 run](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39276014905) then showed the same kind of failure on iPad. `testResetDeleteAndDestructiveCancellation` timed out in its first `waitForSwitchValue`, a 5-second wait. The Sound effects tap had reached the app: its journal (`F1DE1CD6…`) records the settings update 0.6 seconds after the synthesized tap, and the recording shows the switch off. The query for the switch took 4.3 seconds, leaving no time for a second evaluation.

Waits bound only failures, so every UI-test wait now allows 30 seconds for a stalled query. The exporter wait stays at 60 seconds. A passing step is no slower, and a real failure still fails. No product code or assertion changed.

## N09: a Home press delivered as a hold

[PR 25 run 39288330535](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39288330535) passed, with one retried case and no matching input fault: iPhone 12, iOS 26.5, `testForegroundRequiresExplicitResumeAndRotationPreservesPlay`. After the test pressed Home, the paused heading never appeared, and every query for it returned within a second, so this was not N08. The recording shows the playing screen throughout. The fixture journal (`2F3A2111…`) shows no inactive transition, with five-second checkpoints continuing in the foreground.

The simulator log shows why. testmanagerd synthesized a Home press lasting 5 ms at 16:58:15.620, and backboardd logged the press and release at 16:58:15.641. SpringBoard handled the press at 16:58:15.711 but the release only at 16:58:19.013, 3.3 seconds later, so the click read as a hold and the app stayed in front. testmanagerd gave up waiting for `ButtonEventsCompleted` at 16:58:21.088. In the retry, SpringBoard handled both within 7 ms and testmanagerd confirmed the press within 50 ms. As with N06, the fault lies in the simulator's input path, before the app.

The collector's input-fault scan now also matches testmanagerd's `ButtonEventsCompleted` timeout. Against the retained bundles it finds this fault, still exactly one fault in each N06 bundle, and none in the Export (N07) or N08 bundles. The collector also adds its own directory to the import path, so the seam verifier can load it by path to reuse the scan.

## N10: a launch forwarded after XCTest's timeout

The [promotion PR 28 run 39295644183](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/39295644183) passed, with one retried case and no matching input fault. On iPhone 12, iOS 26.5, the first UI test of the Block Match suite, `testClearFirstBoardThenRelaunchContinuesWithTheSecond`, failed at its first launch with "Timed out while launching application via Xcode". The test asked for the launch at 17:52:19. xcodebuild logged its launch parameters only at 17:53:34, and the simulator received the launch request at 17:53:35.588, 76 seconds later and after XCTest had given up. The app had not started, so this was not an app hang. The retry launched the app in about 5 seconds and passed.

The collector now counts a failed run whose message names this launch timeout as explained, and records the count as `launchTimeouts` in `<model>-retries.json`. Against the retained bundles, it explains this retry and leaves the N09 classification unchanged.

## N11 short swipes on the paused page

On 2026-12-12 during [10.3e](board-actions.md#resume-before-the-board), the paused
Blocky Marty board covered the middle of the iPhone 12 screen at standard
size. The UI test avoided starting a swipe on SpriteKit by swiping on the
save label. Both attempts at `testAuditsPassOnShellPagesAtDefaultTextSize`
left Back to menu hittable but extending to y = 848.67 in an 844-point
window. The AX3 case passed. The earlier N06 entry in the same iOS 26.0
bundle occurred at 17:27:01, before either default-size attempt. The
later backboardd events show touches delivered to BlockTitle.

In the exported XCTest attachments, examine the coordinate pairs in
the synthesized events. All 32 save-label gestures ran from y = 573.67
to y = 563.33 in about 10 ms. The scroll view gestures travelled 200
points. In both SpriteKit puzzles the helper now drags vertically in the
margin beside a centered board, using the scroll view height to set the
distance. The full-frame assertion, audit criteria and retry limits stay
unchanged. See the [audit results](board-actions.md#resume-before-the-board).

## System banner over the Few Tiles title

On 2026-12-12 during [10.3c](board-actions.md#native-confirmation-at-system-text-sizes),
the iPad 9 simulator at system AX3 reported low contrast on “Few Tiles”
twice on the success page. The log scan found no input fault. In
`audit-fail-success-large-text-pass0` a system notification overlaps
the reported title frame (85, 56, 222, 62.5). The same test passed on
retry with the banner gone. The alert appeared later in the test.
No contrast exception or retry change was added.

## Settings retry at the largest text size

During [10.3g](board-actions.md#retry-an-unconfirmed-save) on 2026-12-12,
a temporary iPhone 12 check compared the edges of two adjacent Settings
rows. They differed by less than a trillionth of a point. The check now
compares rounded edges. On the next attempt the clipping audit flagged
the Retry save label with its arrow icon. The capture showed the full
words with little space left. Settings now uses the same full-width
button as the result screen.

The full-width button passed the phone check. On iPad 9 the
supplemental AX5 Settings audit reported clipping without an element
or frame, including on retry. An initial attempt to align the views
lost the Haptics anchor while scrolling and did not reliably clear the
active fixture. Exclude that run from the recovery evidence.

In a separate comparison, drag the form up 320 points and let it
settle for one second. Haptics started at y = 317 in each state.
XCTest reported one unnamed clip before changing Sound effects, three
with a blocked save and one after retry and relaunch. In both captures
Music extends under the navigation bar. With the warning, the Language
heading reaches the lower sheet edge. The warning and button fit
between y = 445.5 and 778.5, below the navigation bar and above the
sheet edge at 860. No input fault appeared in the simulator
log. The first post-audit event at (405, 585.75) landed above the
visible button after the sheet shifted. On the next run the event at
(405, 654.75) reached it and the muted setting survived relaunch.

The raw audit still failed. The [S-3 observations](../../Games/BlockTitle/ACCESSIBILITY.md)
at AX3 do not identify these AX5 reports. No exception was added.
See the [10.3i background comparison](#space-for-the-settings-warning)
and the separate check of the action without the audit moving the form.

## Feedback switches at the Settings scroll edge

On 2026-12-14 both attempts of the [hosted Panel Shift iPad audit](https://github.com/1cf2ab6aafa31a3209ce70/1cf2ab6aafa31a3209ce70/actions/runs/49415284255/job/152101187440)
reported Music contrast twice. Open Settings at standard text and
scroll until Delete local data is fully visible. The Music label
started at y=118.75, just below the toolbar at y=106 on iOS 26.5.
The original capture showed the label. On iOS 26.0, the local sheet
instead covered this label up to y=146. That audit passed because
the label was outside the visible area. The hosted result and local
video both showed that the drag reached the last row.

Hiding the top fade left the heading blank on opening. An inline
title restored the heading. Tighter section spacing alone left
Sound effects partly behind the toolbar. Three follow-up trials
failed the full-row check, the last by five points. The recorded
drags and simulator logs showed no missed contact at that step.

At `a758950` standard text at regular width uses compact sections,
a 48-point minimum row height and eight points of bottom margin.
On iPad (9th generation) the last viewport began at y=146. Sound
effects and Music started at y=153 and y=203.5. Both switches were
50.5 points tall, fully visible and tappable. The audit still
reported the Feedback heading behind the toolbar on this pass.
The heading was visible on opening. Neither switch had a contrast
report. The existing audit filters and exceptions are unchanged.

Use `testAuditMenuAndSettingsAtDefaultTextSize` and its accessibility
text counterpart to check the title and all three feedback switches.
Compare `audit-settings-default-opening` with the final
`audit-settings-default-music` capture on the full-size tablet.
The local build used Xcode 27.3 (27C47) and iOS 26.0 (23A5287g).
All 273 input hashes matched the implementation revision. The
[digest excluding Markdown and Finder metadata](panel-counts.md#integrated-checks-on-2026-12-12)
for 261 entries was
`64ef8c6ba6de37f877f8f8305e9967dbd6c2a8c3e8a2a7b0e9caceffba7c7b95`.
Repeat on hosted iOS 26.5 before closing the original finding.

## Bottom screw on board 7

On 2026-12-12 during [10.3g](board-actions.md#retry-an-unconfirmed-save),
the first iPhone 12 run of
`testCountsOnLayeredBoardsAndLargestTextRelaunch` failed on the
postcondition that `panel.screw.2.22` had disappeared. The input
scanner found no dropped contact. The archived event targeted
(195, 838.67) for 150 ms in a 390 × 844 window. The simulator recorded
one down and one up for Panel Shift, flagged as from the edge.

The recording ends with just the top of the lower bar visible. Its
middle screw is below the screen. The helper stopped scrolling when
XCTest called the button hittable. The same test passed on retry.
The [10.3h test](../../Games/UnscrewTitle/ACCESSIBILITY.md#bottom-row-on-board-7)
now checks the full opening targets before pressing any of them. It
presses each screw once, directly, and checks its return after Undo.

The first full iPhone 12 run with shorter prompts failed the new
opening audit twice. No simulator input fault appeared in the log.
Both element captures showed the entire two-line prompt. Its
accessibility label still contained the longer sentence. Moving the
explanation to the accessibility hint let the label follow the visible
text. The same clipping audit then passed on the phone, with identical
opening pixels below the top 50 points. No exception was added.

The [253-file digest](panel-counts.md#integrated-checks-on-2026-12-12)
was `1550e2468e1ff27e8a9cba5010b517626df70e32f56125a6527f71ef01fb041b`
for the final runs. Only `PanelBoard.swift` and `UnscrewTitleUITests.swift`
changed among those inputs since `f3f6803`. On Xcode 27.2 (27B52) and
iOS Simulator 26.0 (23A5287g), the full Panel Shift suite passed on
iPhone 12 and iPad (9th generation). The same case ran separately on
the phone, then on both devices with system text set to AX5 before
the first board. Each run passed on the first attempt. Across the five
device runs the network observer found no app activity in 2,835 samples.
The longest sampling gap was 5.918 seconds.

## Space for the Settings warning

For 10.3i, open Panel Shift → Settings on iPad (9th generation) in
portrait at system AX5. Change Sound effects while the first save is
blocked in a disposable fixture. The original form ran from y = 210 to
860. The explanation extended to 963.5 and Retry save ended at 1079.
Even without an error, the Language cell extended to 973. The new
`testMenuSettingsAtLargestTextSize` caught that last case twice on the
original shell.

### Separating the sheet from its background

In a temporary copy of `1f79ed0`, compare the same form over the menu
and over a plain background with only the presenting scroll view
transparent. Drag up 320 points at slow speed, hold for 0.45 seconds,
then wait one second. Both backgrounds gave one unnamed `.textClipped`
finding with no save pending and four with the failed save. The native
retry repeated those counts. Neither failed run logged a contact fault.
Removing the visible menu did not eliminate the reports.

In the blocked captures Haptics started at y = 317 on both backgrounds.
The warning and button were now fully visible. The audit itself shifted
the form, putting Haptics under the bar and English across the bottom
edge in its own screenshot. Seven more captures followed the form
through Language, the device storage notice, the warning about export,
the Files explanation and all three local data buttons. The text could
be read by scrolling. XCTest supplied no element or frame to identify
the particular labels behind its reports.

### Choosing the presentation

A page-sized sheet showed the warning and Retry together. An inline
title also fit, but made the Settings heading much smaller. A prototype
that chose a size based on Dynamic Type worked on first presentation.
When switching from Large to AX5 with the sheet open, the Sound effects
row grew from 52 to 93.5 points while the form stayed at 580 × 650.
The warning ran off the bottom again. Only the first attempt exercised
the live transition. The original probe sent the size change just once.
The revised probe sends it for each fresh fixture.

Settings now requests the native page size at every text size. On the
test iPad this is an 810 × 998 sheet. At Large, the normal form fits
through Delete without scrolling. At AX5 the failed-save message and
button occupy y ≈ 618–889, below the bar and above the bottom at 1080.
The dimmed game title still peeks above the sheet.

In a separate iPad run, open Settings, fail a write and change system
text from Large to AX5 and back. The message stayed visible and Sound
effects stayed off. After retry and relaunch, a 465-point downward
drag from the navigation bar in paused Settings left the sheet open
on both attempts. The archived log showed no input fault. A longer
drag from near the top through 84% of the form height dismissed the
sheet. The board stayed paused until Resume.

### Checks on the final layout

On Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g), the
253 tracked build inputs match digest
`a6a2b89643156349367b35028c5d81ad7e2904123ac534926a9913cc408b7ad2`.
Only the shared shell and the Panel Shift UI test changed since
`1f79ed0`. The temporary tests extend the same UI test source.
`scripts/verify.sh` passed 110 package tests and the unsigned
release checks for all four targets.

The full Panel Shift suite passed all 22 tests across iPhone 12 and
iPad (9th generation) without retries. Across eight final simulator
runs, the observer found no app-originated networking in 2,794 samples.
The longest sampling gap was 7.9 seconds.

- At system AX5, the unfiltered iPad clipping audit passed both at the
  top and after the 320-point drag, with and without a failed save.
  Each drag started from a newly opened sheet. Haptics landed at
  y ≈ 189.5 in both states. Five further captures reached Delete.
  This resolves the observed reproduction. The earlier reports remain
  unnamed. No audit exception changed.
- Check the action separately. In a new test UUID on each simulator,
  create an empty `save.pending` directory before changing Sound effects.
  Remove that empty directory after capturing the warning. Retry save,
  return to the menu, relaunch and open Settings from the menu and from
  Pause. Both devices retained the muted switch and resumed play.
  On iPhone 12 at AX5 the message initially extends below the viewport.
  Scrolling brings the message and Retry together to y ≈ 283–739.
- These temporary copies added UI test steps only. Their application
  inputs matched the checkout. The persistent regression checks the
  opening switches, the iPad language row, the unfiltered clipping audit
  and Done. Fault injection stays outside the app.

### Shared shell checks

The default and AX3 shell audits ran on iPad for Blocky Marty and Few
Tiles. Neither Settings check reported clipping. The existing handling
of contrast under the navigation bar and the S-3 Dynamic Type findings
still applied. Full Keyboard Access to Done (S-6) needs its own check.

#### Blocky Marty Pause on iPad

In `testAuditsPassOnShellPagesAtAccessibilityTextSize`, both scans of
the first Pause view reported potentially inaccessible text with no
element or frame. The native test retry passed. The failed and passing
captures had identical pixels below the top 50 points. The archived
touch log showed no input fault. This happened on Pause after leaving
Settings, starting a board and pausing. Keep it separate from S-4 in
Settings. Compare the Pause reading order and accessibility tree with
and without that visit to Settings before assigning a cause.

## Finding Retry save on iPhone

On iPhone 12 in portrait at system AX5, open Panel Shift Settings and
turn Sound effects off while writing the preference fails. Use a
disposable simulator with a new title fixture UUID and insert an empty
directory at `unscrew/save.pending` in that fixture before the change.
The original sheet ends at y ≈ 844. The message started at y ≈ 650 and
extended to y ≈ 991. Retry save was below the viewport. The no-gesture
visibility assertion failed both times. The simulator logs showed no
dropped touch.

Settings keeps the warning and action after Feedback. Once writes
settle with a retry pending, the native form scrolls to bring Retry
into view on compact widths at accessibility text sizes. The scroll
also runs when Settings opens with a pending write. There is no
animation or explicit accessibility focus change. In the first iPhone
capture the message and button occupied y ≈ 280–737 together. After
reopening they were at y ≈ 336–793. The same form let the player scroll
back to Sound effects.

The direct-contact probe retried once with staging still blocked and
found the warning still present. After reopening, it confirmed the
full message and button again before removing the empty directory.
The next Retry restored normal save status. The muted value survived
relaunch, Settings from Pause, and Resume. The permanent package
regression checks the previous snapshot while writing is blocked,
then verifies the new setting and untouched progress from a fresh
reader after retry.

On Xcode 27.2 (27B52) and iOS Simulator 26.0 (23A5287g), the
supplemental failed-write case passed on iPhone 12 and iPad (9th
generation) at system AX5. The iPad warning fit at y ≈ 618–889 and
the Feedback switches stayed in place. The iPhone warning passed
unfiltered clipping, hit region and element description checks.

The final package run passed all 44 GamePlatform tests. The existing
large-text Settings and completion/relaunch cases passed once on each
device against matching build inputs. No retries or app networking
appeared in those four cases. The full verification run was
interrupted before its release checks completed. A standard-size
failed-write comparison, hardware focus and iOS 18 runtime behavior
remain unverified.

## Current disposition and finite review ledger

**U10 is addressed for full hosted acceptance of `0b85d51`.** The original six-case local trial, canceled hosted run, verified `cb11d71` pass, later same-input failure and `e8158f2` full iPad failure remain separate historical evidence. The instrumentation changes timing and improves observation. The `2dc849e` recurrence (N06) shows that repeat reliability is not established and narrows that failure to missing Button action entry after an on-target pressed contact. No production guard or action, contact duration, retry, strict postcondition or timeout allowance was changed by these diagnostics. Simulator logs later located N06 in XCTest's input injection, before the app (see Cause above). The collector now retries a failed case once and matches each failed run to an input fault; contacts and postconditions are unchanged, and only the Export wait grew. Epic 05 and Spike 06 are merged; [Epic 07](../epics/07-module-integration.md) is next.

| ID | Finding | Disposition |
| --- | --- | --- |
| N01 | PR 7’s draft/stopped status was stale | Addressed: original stop retained; authorized merge and verified later pass recorded |
| N02 | Historical green must not hide same-source later failures | Addressed: exact source identities, contacts and scoped outcomes retained |
| N03 | Diagnostics must preserve Release, privacy and original actions/assertions | Addressed: reviewed source, local checks, Release exclusion and scoped/full hosted evidence |
| N04 | Missing events or diagnostic green must not prove an activation mechanism | Addressed: continuity, tail, timing and scope limits explicit |
| N05 | Full iPad failure exposed an uninstrumented Start boundary and no later continuity anchor | Addressed: `0b85d51` Start diagnostics and actual post-Start checkpoints verified in final full artifacts |
| N06 | Synthesized contacts enter no action: XCTest's virtual digitizer races backboardd under load (iPad Pause at `2dc849e`; iPhone Retry at `4945d0c`, Start at `3e10bc6` and Complete at `b161617` on iOS 26.5; Haptics toggle at `b161617` on iOS 18.0) | Cause identified, outside the app; mitigated: CI retries a failed case once, and the collector matches each failed run to an input fault in the simulator log. An unmatched failure is investigated as a possible app defect |
| N07 | Files exporter not presented within 10 seconds at `75b2177` | Addressed: Export ran and the Files view service's first launch took 24 seconds; the exporter wait is 60 seconds |
| N10 | The first UI-test launch timed out in promotion PR 28 run 39295644183: xcodebuild forwarded it to the simulator 76 seconds late | Cause identified, outside the app; the collector counts the named launch timeout as explained, and the retry passed |
| N09 | A synthesized Home press reached SpringBoard as a 3.3-second hold in PR 25 run 39288330535, so the app never backgrounded | Cause identified, outside the app; the collector's input-fault scan now matches testmanagerd's `ButtonEventsCompleted` timeout, and the retry passed |
| N08 | Waits timed out on iPad with no input fault: saved status at launch (PR 21 run 39272690215) and a switch value (PR 22 run 39276014905) | Addressed: the app already showed the awaited state; single accessibility queries of 9.4 and 4.3 seconds exhausted 10- and 5-second waits. Every UI-test wait now allows 30 seconds |
| U10 | Current hosted navigation acceptance | Addressed for exact `0b85d51`: complete package/build/UI/restart evidence on both geometries; mechanism later identified as simulator input injection (N06) |
