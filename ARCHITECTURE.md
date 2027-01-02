# Architecture and Refactoring Rules

**Status:** Approved direction for the architecture refactor.  
**Current branch:** `refactor/architecture` (the project owner reports that Stages 0–2 have been pushed).  
**Next planned stage:** Stage 3 — `MatchController` and minimal `MatchContext`.

This document records structural decisions. It does not replace the Game Design Document in `README.md` or the actual code in the repository.

## 1. Project scope and design authority

- The current playable prototype and its actual behaviour are defined by the current repository code.
- The current game design is defined by the GDD in `README.md`, including the post-v0.4 decisions recorded there.
- The refactor must preserve current gameplay unless the owner explicitly approves a gameplay change.
- The project remains playable offline against bots. A small-group local multiplayer build is now also a testing goal.
- The exact local-play model (same device versus private LAN/Wi-Fi), host model and player count are **not decided**. Do not silently choose one or implement networking as part of this refactor. Flag architecture decisions that could materially obstruct local multiplayer, but keep network implementation separate until its design is approved.
- Public matchmaking, public servers, accounts, persistent progression and production-scale online services are not part of the current scope.

## 2. Non-negotiable refactoring constraints

1. Preserve gameplay behaviour, damage calculations, status effects, timings, values, visuals, cooldowns, animation behaviour and controls.
2. Do not add features, tune balance, redesign mechanics or "improve" gameplay during structural work.
3. Do not redesign status-effect handling. Existing status code may be moved into the agreed shared actor class, but its behaviour and rules must remain unchanged.
4. Keep `Player` and `Bot` physics/process loops separate. Share common methods and data where justified; do not force both through one generic loop.
5. Keep `Dummy` independent. It remains a `StaticBody2D`, not a `RogueActor` subclass.
6. Keep `RogueStats` and `ModeRules` unchanged unless the owner explicitly approves a separate change.
7. Do not claim that a test passed unless it was actually run. Clearly distinguish automated checks, editor checks, manual tests and untested items.
8. Work against the latest checked-out files and current branch. Never assume an old audit snapshot is current.

## 3. Approved responsibilities

### `Main`

- Scene composition and startup orchestration.
- Creates/locates the controllers and UI components.
- Wires signals between components.
- Avoids owning match rules, relic logic, arena generation or HUD presentation.

### `MatchController`

Owns match lifecycle and match-wide rules:

- Match phase and timer.
- Score and win-condition evaluation.
- Time-up and overtime lifecycle.
- Overtime timer (45 seconds in the current test design).
- Tiebreak chain and final winner.
- Match-ended state and match-wide announcements/events.

It must not directly own altar nodes, relic spawning or arena construction.

### `RelicRushController`

Owns Relic Rush-specific objective behaviour:

- Relic spawn timer, spawn telegraph, map cap and spawn locations.
- Altar setup, movement/rotation and warning indicators.
- Relic Rush-specific overtime tuning, such as faster spawning and centre-locked altars.
- Deposit completion handling and reporting scores to `MatchController`.

It does not decide the overall match winner. `MatchController` owns the match lifecycle and win evaluation; `RelicRushController` reacts to phase changes and supplies mode-specific objective behaviour.

### `MatchContext` Autoload

Keep this deliberately tiny:

- `bind()` registers the current `MatchController` reference.
- `is_over()` exposes whether the match has ended.
- It holds no gameplay state, timers, lists, registries, node lookups, event bus, or convenience API.
- Do not add a second query or additional global functionality without explicit approval.

The purpose is to let actors and projectiles check match-ended state, including ensuring that projectiles already in flight become harmless after match end.

### `RogueActor`

- Shared base class for `Player` and `Bot` where common state and behaviour genuinely overlap.
- May own shared health/damage/death/respawn/ammo/firing/status/Overdrive/concealment/relic behaviour as staged and verified against the existing code.
- Must not absorb their separate physics or process loops.
- Must not become coupled to `Player`, `Bot`, controllers, HUD, `Altar` or `Relic` node implementations.

### `ArenaBuilder`

Owns arena construction responsibilities extracted from `Main`, such as wall/grass placement, floor/grid/spawn-zone construction and navigation setup, only where the current code supports that separation.

### `Hud`

Presentation only:

- Receives values through setters/signals.
- Does not hold a `MatchController` reference or own match logic.
- Emits user-intent signals such as restart/spectate requests.
- `Main` wires controller/UI signals. Keep UI-facing dependencies explicit.

### `Dummy`

Remains independent and retains its existing target/test-dummy role.

## 4. Dependency boundaries

- Data resources and pure helper logic must not depend on scene nodes.
- `RogueActor` must not depend on concrete `Player`, `Bot`, `Main`, controller, HUD, altar or relic nodes.
- World objects that need actor access should use a typed `RogueActor` reference where applicable, not reach into controllers.
- Controllers communicate through explicit typed references and signals, with `Main` responsible for composition/wiring where appropriate.
- Do not add a global event bus, general object registry or broad service locator.
- Do not add `MatchRules` to projectiles, relics or altars without identifying and documenting a real requirement. Inject `ModeRules` only into nodes that actually need those values; actors need respawn/protection values where applicable.
- Preserve the existing scoring path while work is staged. Introducing an `Altar.deposit_completed` signal in Stage 3 must not break scoring before `RelicRushController` takes ownership in Stage 8.

## 5. Overtime ownership boundary

| MatchController | RelicRushController |
| --- | --- |
| Detects a tied time-up and enters overtime | Reacts to overtime by locking both altars to the centre |
| Owns the 45-second overtime timer | Uses the faster relic spawn interval (3 seconds) and overtime cap (6) |
| Owns the rule that the next deposit wins | Applies the faster deposit channel for overtime |
| Owns tiebreak chain: carried relics, living fighters' total health, then coin flip | Reports completed deposits via the score signal |
| Announces overtime and emits match end | Stops altars and pickups after match end |

The exact test values must remain as currently documented unless separately changed in the GDD and implementation.

## 6. Signal and HUD boundary

- `Hud` is presentation-only and has no controller reference.
- `Main` connects `MatchController` signals to HUD setter methods.
- `Main` also connects `RelicRushController` signals to the relevant HUD display.
- `Hud` emits input-intent signals; it does not directly reload scenes or own gameplay actions.
- Signals should be emitted only when the displayed value changes where that is needed to preserve current UI behaviour and avoid needless updates.
- Keep signal names and payloads aligned with the actual code; do not blindly impose names from an old audit if the code shows a better existing convention.

## 7. Projectile rules

- Do not force normal projectiles, thrown projectiles and Element Art into one abstraction.
- Keep `ThrownProjectile.spawn` where it belongs unless a later code comparison proves an extraction is worthwhile.
- `ElementArt` keeps its own wave/snare construction where its behaviour differs.
- A tiny shared creation helper may be considered only after comparing the final code and proving the shared properties are genuinely identical.
- `Element.resolve` and damage calculation remain untouched during structural stages; typing changes belong in the final typing stage and must preserve results.
- A projectile already in flight when the match ends may continue its visual flight if that is current behaviour, but it must not apply damage after match end.

## 8. Stage plan and current status

| Stage | Scope | Status |
| --- | --- | --- |
| 0 | Baseline and safety net; no gameplay code changes | Reported complete |
| 1 | Folder relocation only | Reported complete |
| 2 | Verified dead-code removal only | Reported complete |
| 3 | `MatchController`, minimal `MatchContext`, altar deposit signal, necessary actor rule injection | Next — not started |
| 4 | `RogueActor` part 1: existing statuses, Overdrive, concealment and relic behaviour | Pending |
| 5 | `RogueActor` part 2: health, damage, death, respawn, ammo and basic firing | Pending |
| 6 | `ArenaBuilder` extraction | Pending |
| 7 | HUD extraction and signal wiring | Pending |
| 8 | `RelicRushController` extraction | Pending |
| 9 | Groups constants cleanup | Pending |
| 10 | Status-ID constants cleanup | Pending |
| 11 | Typing pass, README and optional `Team` enum decision | Pending |

The current project owner reports Stages 0–2 were completed and pushed to `refactor/architecture`. The exact commit hashes, changed-file lists, baseline notes and test results must be recorded in `REFACTOR_PROGRESS.md` from the actual repository/commit history; they are not inferred here.

## 9. Stage 3-specific guardrails

Before editing:

- Verify the current branch is `refactor/architecture` and inspect the actual working tree and latest commit.
- Read the post-Stage-2 code, not the pre-refactor snapshot.
- Identify every current reader of match-ended state and the current score/deposit call path.
- Confirm which nodes actually need `ModeRules`; actors may need respawn/protection settings, while projectiles, relics and altars should not receive it without a concrete reason.

During implementation:

- Keep `MatchContext` to `bind()` and `is_over()` only.
- Preserve the current scoring path until Stage 8 replaces its ownership safely.
- Preserve harmless in-flight projectile behaviour after match end.
- Ensure the game remains playable after the stage; do not leave temporary broken match flow.
- Do not change status rules, damage math, visuals, timers, input or balance.

After implementation, report exact files changed, explain ownership changes, list checks actually run, identify manual tests the owner must perform, and note anything still unverified. Stop after Stage 3 and wait for the owner's review before continuing.
