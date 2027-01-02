# AI Handoff — Project Rogues

Use this file when a new AI assistant starts working on the repository. The repository documents are the handoff source; do not depend on another chat's memory.

## 1. Read these files first

1. `README.md` — game overview, GDD v0.4 and the confirmed post-v0.4 decisions.
2. `ARCHITECTURE.md` — approved structure, dependency boundaries and refactoring rules.
3. `REFACTOR_PROGRESS.md` — verified stage status and the next task.

Then inspect the actual Godot project files at the current checked-out commit. The code is the source of truth for implemented behaviour.

## 2. Current repository situation

- The project owner reports that Stages 0, 1 and 2 are complete and pushed to branch `refactor/architecture`.
- The next planned task is Stage 3: `MatchController` and minimal `MatchContext`.
- The exact current commit SHA and detailed Stage 0–2 evidence must be obtained from the live repository and/or owner; do not invent them.
- Do not assume that an old audit snapshot matches the current branch.

## 3. Game context

Elemental Rogues is a 2.5D isometric top-down arena game built in Godot. It has six fixed Rogue elements: Fire, Water, Wind, Earth, Jungle and Electric. The prototype includes bots, basic attacks, thrower attacks, elemental matchups, Relic Rush, team altars, respawning, overtime and mode rules.

Important design decisions:

- The current design reference is the GDD in `README.md`.
- Matchup damage values are test values: 1.2x, 1.0x and 0.85x.
- Basic attacks do not apply automatic status effects.
- The active elemental skill is called Element Art.
- Ammo reloads sequentially, one reload timer at a time.
- Rogues pass through one another; walls block movement.
- Player and Bot keep separate physics/process loops.
- Dummy remains independent.
- Grass/foliage concealment: standing or moving in cover does not reveal a Rogue; shooting/using an ability or taking damage reveals for 1.5 seconds; an enemy within 2.5 hitbox-widths also reveals the Rogue while close. Proximity reveal is confirmed design, not an open question.
- Underground is deferred; Ground and Elevated are the v1 structural levels.
- Relic Rush is the flagship mode, with per-team rotating altars, overtime and a tiebreak chain.

## 4. Current scope

Keep the offline build against bots. The owner also wants a small-group local multiplayer build for easier testing.

The exact local-play model is unresolved: same-device/local multiplayer versus private LAN/Wi-Fi, host model and target player count have not been decided. Do not silently choose a network topology, transport or player count. Ask the owner or present the trade-offs when that decision becomes necessary.

This does not mean implementing full online services now. Public matchmaking, public servers, account systems, persistent progression and production-scale online infrastructure are outside the current scope. Do not add networking code during the structural refactor unless the owner explicitly approves a separate networking task.

## 5. Non-negotiable rules

- Preserve existing gameplay, damage numbers, status behaviour, timers, visuals, controls and balance during the refactor.
- No new gameplay features or balance changes.
- No status-effect architecture redesign. Move existing code only as agreed; preserve all rules.
- Do not change `RogueStats` or `ModeRules` without explicit approval.
- Keep Player and Bot physics/process loops separate.
- Keep Dummy independent.
- Do not create a global event bus, generic object registry or broad service locator.
- Keep `MatchContext` minimal: `bind()` and `is_over()` only unless the owner approves otherwise.
- Do not force different projectile types or Element Art into one factory/abstraction.
- Ensure each intermediate stage remains playable; do not knowingly leave scoring or match flow broken between stages.
- Never report a test as passed unless it was actually executed. State clearly what was not tested.
- Do not push, commit, reset, rebase or force-push unless the owner explicitly asks. The owner handles pushes manually.

## 6. Stage 3 assignment

Stage 3 is not permission to redesign the entire game architecture. First inspect the current code and trace existing behaviour.

Expected boundaries:

- `MatchController` owns match phase, timer, score, overtime timer, tiebreak, match end and winner evaluation.
- `RelicRushController` will own Relic Rush-specific relic spawning and altar behaviour in Stage 8; do not pull all objective logic into Stage 3.
- `MatchContext` is a tiny Autoload with `bind()` and `is_over()` only. It may hold the typed reference to the current `MatchController`; it must not hold gameplay state, timers, registries, node lookups or signals.
- Actors/projectiles that need to know whether the match ended may use `MatchContext.is_over()` so in-flight shots can become harmless after match end.
- Inject `ModeRules` only into nodes that actually need the values. Actors may need respawn/protection values. Do not pass rules to projectiles, relics or altars without a concrete requirement.
- If the altar deposit signal is added, preserve the existing score path until Stage 8 transfers ownership to `RelicRushController`.
- Keep the current behaviour where an already-launched projectile can complete its visual flight but cannot damage after match end, if that is what the current code implements.

## 7. Required working process

1. Verify the current branch, working tree, HEAD SHA and latest commit. Compare with the remote only if the remote is available. Do not overwrite user changes.
2. Inspect the latest source files involved. Do not use stale snippets or recreate files from memory.
3. Explain the proposed Stage 3 changes and the files they touch before making broad edits.
4. Make the smallest coherent change that preserves the agreed boundaries.
5. Review the resulting diff for accidental gameplay changes and broken references.
6. Run the Godot/editor/import/static checks that are genuinely available. If the assistant cannot run Godot, say so and give the owner exact manual test steps.
7. Update `REFACTOR_PROGRESS.md` with changed files, commit (if the owner commits), checks run, manual test results, known issues and untested items.
8. Stop after Stage 3 and wait for the owner to review and approve the next stage.

## 8. Expected completion report

At the end of a stage, provide:

- Stage number and result.
- Exact files modified, added, moved or deleted.
- Summary of responsibility/dependency changes.
- Confirmation of which behaviours were intentionally preserved.
- Commands/checks actually run and their real outputs/results.
- Manual tests the owner should perform.
- Known issues and anything not verified.
- Any decision needed from the owner.

Do not claim that the project is correct merely because the code looks plausible. The owner is learning Godot and wants explanations that are clear enough to review, test and understand.
