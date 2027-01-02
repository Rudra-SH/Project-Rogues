# Refactor Progress

**Active branch:** `refactor/architecture`  
**Last completed stage (owner-reported):** Stage 2  
**Next stage:** Stage 3 — `MatchController` and minimal `MatchContext`  
**Status:** Stages 0–2 reported complete and pushed by the project owner. Detailed verification records still need to be copied from the actual commits and test notes.

> This file is a factual log, not a plan. Do not mark a test as passed just because the relevant stage is marked complete.

## Stage summary

| Stage | Scope | Status | Evidence / notes |
| --- | --- | --- | --- |
| 0 | Baseline and safety net; Git checkpoint and prototype scenario recording | Complete — owner-reported | Commit/tag details, scenario-by-scenario results, nav polygon count and Output warnings have not yet been entered here. Do not assume all scenarios passed. |
| 1 | Folder relocation only | Complete — owner-reported | Exact moved paths and commit hash need to be recorded from Git history. |
| 2 | Verified dead-code removal only | Complete — owner-reported | Exact removals, reference checks and commit hash need to be recorded from Git history. |
| 3 | `MatchController`, minimal `MatchContext`, altar deposit signal and necessary actor rule injection | Not started | Next task. |
| 4 | `RogueActor` part 1: existing statuses, Overdrive, concealment and relic behaviour | Pending | Preserve behaviour; no status-system redesign. |
| 5 | `RogueActor` part 2: health, damage, death, respawn, ammo and basic firing | Pending | Keep Player/Bot physics and process loops separate. |
| 6 | `ArenaBuilder` extraction | Pending | Extract only responsibilities currently owned by Main. |
| 7 | HUD extraction and signal wiring | Pending | HUD remains presentation-only. |
| 8 | `RelicRushController` extraction | Pending | Objective-specific ownership; preserve scoring during earlier stages. |
| 9 | Groups constants cleanup | Pending | Separate cleanup stage. |
| 10 | Status-ID constants cleanup | Pending | Separate cleanup stage; no status logic changes. |
| 11 | Typing pass, README and optional `Team` enum decision | Pending | Make the Team enum decision only after reviewing actual use. |

## Repository checkpoint

- Branch: `refactor/architecture`.
- Owner reports that changes through Stage 2 have been pushed.
- Current HEAD SHA: **not recorded in this file yet**.
- Stage 0 baseline tag: **verify its actual name and existence in the repository**; the earlier plan suggested `baseline-pre-refactor`.
- Working tree status at last verification: **not recorded**.

Before Stage 3, the assistant must inspect the live repository state and record:

```text
Branch:
HEAD SHA:
Working tree status:
Most recent commit:
Stage 0 baseline tag:
Remote tracking status (if available):
```

Do not reset, force-push, rebase, discard or overwrite user work to make the repository match an old plan.

## Stage 0 baseline record

The original baseline checklist contained 14 scenarios covering boot/navigation, bot behaviour, attacks/ammo, elemental damage, Element Art/statuses, Overdrive, concealment, relic flow, death/respawn, match end/overtime, Elimination and touch controls.

The owner reports completion through Stage 2, which includes Stage 0. However, the actual scenario outcomes were not included when this file was created. Fill this table from the owner's original notes; do not retroactively mark every item as Pass.

| # | Scenario | Result (Pass / Fail / Not tested / N/A) | Notes |
| --- | --- | --- | --- |
| 1 | Boot, Output messages and navigation polygon count | Not recorded | |
| 2 | Movement, wall collision and Rogue/Dummy pass-through | Not recorded | |
| 3 | Bot chase, strafe, navigation and edge recovery | Not recorded | |
| 4 | Tap/drag shooting, sequential ammo reload and wall blocking | Not recorded | |
| 5 | Thorn/Spark throw preview, arc and landing behaviour | Not recorded | |
| 6 | Elemental damage numbers and colours | Not recorded | |
| 7 | Tide wave, Thorn snare, cooldown and status indicators | Not recorded | |
| 8 | Overdrive activation, timing and damage behaviour | Not recorded | |
| 9 | Grass concealment and reveal behaviour | Not recorded | Proximity reveal is confirmed design: an enemy within 2.5 hitbox-widths reveals the Rogue while close. Record what the Stage 0 prototype actually did. |
| 10 | Relic spawning, cap, carrying, death drops and altar deposits/rotation | Not recorded | |
| 11 | Death, respawn, protection and spectating | Not recorded | |
| 12 | Match end, overtime, tiebreak, harmless in-flight shots and restart | Not recorded | Include overtime values: 45 s, 3 s relic spawn interval, cap 6, centre-locked altars and faster deposit channel. |
| 13 | Elimination mode | Not recorded | |
| 14 | Touch controls | Not recorded | Mark Not tested or N/A where appropriate; do not assume a phone test occurred. |

## Stage 1 — folder relocation

- Status: complete, owner-reported.
- Commit hash: not yet recorded.
- Files/directories moved: not yet recorded.
- Path/reference checks performed: not yet recorded.
- Runtime/editor checks performed: not yet recorded.
- Known regressions: not yet recorded.

## Stage 2 — verified dead-code removal

- Status: complete, owner-reported.
- Commit hash: not yet recorded.
- Dead code removed (with evidence): not yet recorded.
- Reference/search checks performed: not yet recorded.
- Runtime/editor checks performed: not yet recorded.
- Known regressions: not yet recorded.

## Stage 3 — next task

**Goal:** Introduce match lifecycle ownership without changing gameplay or breaking the existing scoring path.

Before editing, inspect the latest repository at `refactor/architecture`. Do not rely on an old audit or assume the file layout. Then:

1. Trace the current match timer, score, overtime, tiebreak, match-end and `is_over` behaviour.
2. Trace the current altar deposit-to-score path.
3. Identify every actual consumer of match-ended state.
4. Identify which nodes genuinely require `ModeRules`; do not inject it into projectiles, relics or altars without a concrete need.
5. Implement only the agreed `MatchController` and minimal `MatchContext` responsibilities, plus the deposit signal only if the existing scoring path remains intact.
6. Keep shots already in flight harmless after match end.
7. Run only checks that are actually available; report untested behaviour explicitly.
8. Stop and present the diff/summary for owner review before Stage 4.

## Stage completion log template

Copy this section for each stage and fill it using actual results:

```text
### Stage [N] — [name]
- Commit:
- Files changed:
- Files moved/renamed:
- Behaviour intended to remain identical:
- Checks actually run:
- Manual tests performed by owner:
- Results:
- Known issues / regressions:
- Items not tested:
- Next approved task:
```
