# Elemental Rogues

**Project:** Elemental Rogues — a 2.5D isometric top-down action arena game.  
**Current design reference:** Game Design Document v0.4, with the post-v0.4 decisions recorded below.  
**Engine:** Godot.  
**Current development focus:** Stabilise and refactor the playable prototype before expanding gameplay systems.

## Project at a glance

Players choose Rogues with fixed elemental identities, unique combat kits and distinct roles. Combat combines manual/auto aiming, movement, elemental matchups, abilities, terrain and team objectives. The flagship mode is Relic Rush.

## Current scope amendments after GDD v0.4

These decisions are newer than the original v0.4 wording and take precedence where they differ:

1. **Small-group local multiplayer is now a testing goal.** Keep the offline build against bots, but also plan for a build that a few people can play together locally to make playtesting easier.
2. **The exact local-play model is not locked yet.** Same-device/local split-screen versus a private local network (LAN/Wi-Fi), host model and target player count still need a deliberate decision. Do not assume one or implement a networking model without approval.
3. **This is not a commitment to full online infrastructure.** Public matchmaking, public servers, accounts, persistent progression and production-scale online services remain outside the current testing scope. They can be evaluated separately later.
4. **Nearby-enemy concealment reveal is confirmed.** A Rogue in grass/foliage is revealed while an enemy is within 2.5 hitbox-widths. Standing or moving in cover does not itself reveal the Rogue. Shooting/using an ability and taking damage each reveal for 1.5 seconds. Treat proximity reveal as intended design, not an unresolved question; implementation status should be tracked separately from the design decision.

## Project documents

- [`ARCHITECTURE.md`](ARCHITECTURE.md) — approved code boundaries and refactoring constraints.
- [`REFACTOR_PROGRESS.md`](REFACTOR_PROGRESS.md) — stage status, verification record and next task.
- [`AI_HANDOFF.md`](AI_HANDOFF.md) — context and working rules for any AI assistant continuing development.

## Source-of-truth rules

- The code in the current repository branch is the source of truth for what is actually implemented.
- This README's GDD section is the current design reference, including the post-v0.4 amendments above.
- `ARCHITECTURE.md` is the source of truth for approved structural/code boundaries.
- `REFACTOR_PROGRESS.md` is the source of truth for what has and has not been completed. Never infer test success from a stage being marked complete.

---

# Game Design Document

## Elemental Rogues – Game Design Document

*Version: 0.4 (matches the prototype through Day 18)*  
*Status: Current behavior of the playable prototype, plus the open design questions*  
*Genre: Multiplayer top-down action arena*  
*Perspective: 2.5D isometric*  

## 0. What changed from v0.3

This version records what the playable prototype does today (through Day 18) and the design decisions made while building it. Open questions are listed in section 19.
| # | Change | Why |
| --- | --- | --- |
| 1 | Ammo uses one reload timer at a time | Matches the Brawl Stars feel and is easier to read than several timers (replaces independent per-slot reloads) |
| 2 | No zoom-out; the map is taller than the screen and the camera follows the Rogue | Keeps Rogues large on a phone; ranges are capped to what is visible |
| 3 | Rogues pass through each other | Avoids body-blocking and getting stuck; only walls block movement |
| 4 | Joystick moves at full speed; no carry slowdown | Speed penalties would cripple slow Rogues and stack badly with slows |
| 5 | Thrower styles: Lob (fixed flight time) and Bowl (distance-timed), both ignoring walls | Two thrower identities without extra wall rules |
| 6 | Relic Rush rebuilt: one relic per 7 s, respawn 3 s, 2 s protection, per-team rotating altars, damage does not interrupt deposits | Removes the opening scramble and the dominant shared altar |
| 7 | Draw prevention: overtime, then a tiebreak chain | Every match has a winner |
| 8 | Mode rules are data (Relic Rush and Elimination) | New modes become settings, not code |
| 9 | Map symmetry rule: rotate 180°, not just mirror | Both teams see the same layout from their own side |
| 10 | First walls added; straight shots stop at walls | Start of real cover and routes |

## 1. Game Overview

### 1.1 Concept

Elemental Rogues is a multiplayer arena combat game. Players choose characters called Rogues, each with a fixed element, unique abilities and a combat role, and fight in arenas with elevation, cover, concealment, destructible objects and elemental terrain interactions.
The combat combines skill-based aiming and movement, character abilities, elemental strengths and weaknesses, terrain strategy and team coordination. It should be easy to understand and still deep enough for mastery.
### 1.2 Core Loop

1.  Select a Rogue.
2.  Enter an arena with teammates.
3.  Fight using basic attacks and abilities.
4.  Use elemental advantages and terrain.
5.  Complete the mode objective.
6.  Earn rewards and progress.
### 1.3 Design Philosophy

Elements influence combat. Rogues define combat. Terrain changes combat. Player skill decides combat.
A player with an element disadvantage must still be able to win through positioning, aim, timing and decisions.
## 2. Design Pillars

- Skill-based combat. Reward aim, dodging, ability timing, awareness and terrain use. Auto-aim makes it accessible; manual aim is more precise.
- Distinct Rogue identities. Two Rogues of the same element or class must not be numerical variants of each other.
- Meaningful elemental interactions. Intuitive relationships that create advantages without deciding fights.
- Strategic environments. Elevation, cover, concealment, traversal, destructibles, hazards and elemental terrain reactions.
- Accessible complexity. Introduce systems gradually. A few polished mechanics beat many unfinished ones.
## 3. Rogues and Classes

### 3.1 Rogue attributes

Every Rogue has: Health, basic attack damage, range, attack pattern, projectile speed and hitbox, movement speed, ammo capacity, reload speed, unload speed, Element Art, Ultimate, Overdrive, and an elemental passive. In the prototype these numbers live in one data file per Rogue. Attributes need not be uniform: one Rogue may have one heavy shot with a long reload, another several weak shots with a quick reload.
### 3.2 Classes

| Class | Identity |
| --- | --- |
| Tank | Durability and frontline presence |
| Damage Dealer | Consistent or burst damage |
| Assassin | Mobility and picking off vulnerable targets |
| Sniper | Long-range precision |
| Thrower | Arcing attacks over obstacles; area control |
| Support | Healing, protection, utility |
| Controller | Area denial and movement restriction |

Classes describe gameplay and emerge from a Rogue’s stats and abilities. A Rogue can blend classes. A class label never grants an ability by itself; each attack explicitly declares what it can do (for example, which levels it can hit).
### 3.3 Individuality within an element

An element sets a theme, not a template. Three Fire Rogues might be a short flame burst, a long fire projectile and a delayed area explosion: same elemental identity, different play.
## 4. Elemental System

### 4.1 Elements

Fire, Water, Wind, Earth, Jungle, Electric. Each Rogue has one permanent element.
### 4.2 Damage multipliers

| Matchup | Multiplier |
| --- | --- |
| Advantage | 1.2x |
| Neutral / mirror | 1.0x |
| Disadvantage | 0.85x |

These are test values. Playtest before trusting them. If the chart still feels invisible, add a second channel (for example, advantage hits charge the Ultimate 10% faster) rather than raising the numbers further.
### 4.3 Matchup chart

Rule: intuition first. Pairs follow natural relationships (fire burns vegetation, water douses fire, earth grounds electricity, roots break stone), and a relationship may be one-way. Balance is checked afterward with soft guardrails, not forced into a fixed pattern: every element has at least one advantage and one disadvantage as an attacker, no element is weak to more than three others, and no element’s total net score (see the summary) is outside ±1.
Rows are the attacker, columns are the defender.
| Attacker ↓ / Defender → | Fire | Water | Wind | Earth | Jungle | Electric |
| --- | --- | --- | --- | --- | --- | --- |
| Fire | 1.0 | 0.85 | 1.0 | 1.0 | 1.2 | 1.0 |
| Water | 1.2 | 1.0 | 1.0 | 1.2 | 0.85 | 0.85 |
| Wind | 1.0 | 1.0 | 1.0 | 0.85 | 1.2 | 1.0 |
| Earth | 1.2 | 0.85 | 1.2 | 1.0 | 0.85 | 1.2 |
| Jungle | 0.85 | 1.2 | 0.85 | 1.2 | 1.0 | 1.0 |
| Electric | 1.0 | 1.2 | 1.0 | 0.85 | 1.2 | 1.0 |

Summary per element
| Element | Strong against | Weak against | Neutral | Net: attack / defense / total |
| --- | --- | --- | --- | --- |
| Fire | Jungle | Water | Wind, Earth, Electric | 0 / −1 / −1 |
| Water | Fire, Earth | Jungle, Electric | Wind | 0 / 0 / 0 |
| Wind | Jungle | Earth | Fire, Water, Electric | 0 / 0 / 0 |
| Earth | Fire, Wind, Electric | Water, Jungle | none | +1 / 0 / +1 |
| Jungle | Water, Earth | Fire, Wind | Electric | 0 / −1 / −1 |
| Electric | Water, Jungle | Earth | Fire, Wind | +1 / 0 / +1 |

How to read the net score. Attack net = advantages minus disadvantages when attacking. Defense net = attackers the element resists minus attackers it is weak to. Total is their sum. Earth and Electric run slightly ahead (+1) and Fire and Jungle slightly behind (−1). That is inside the guardrail, so the chart is not edited. Treat Earth and Electric as the first balance suspects in playtests, and give Fire and Jungle kits that compensate. Wind and Fire have few chart interactions by design, so Wind’s identity should come from its kit, passive and terrain reactions.
Adding an element. Assign the new element’s intuitive relationships with the existing six, then recheck the guardrails. Existing pairs change only if a guardrail breaks.
Rules for applying the multiplier (v1)
- Applies to direct damage from basic attacks and Element Art.
- Ultimates carry a per-ability flag (default: applies).
- Damage over time uses the multiplier at the moment it is applied.
- Healing and shields are never modified.
### 4.4 Elemental passive

Each element has a subtle, automatic passive with no button, easy to understand, and weaker than the Rogue’s own abilities.
| Element | Passive direction |
| --- | --- |
| Fire | Consecutive hits build Heat |
| Water | No or reduced penalty in water |
| Wind | Small speed gain after sustained movement |
| Earth | Minor defensive bonus near solid terrain |
| Jungle | Small benefit when fighting in vegetation |
| Electric | Hits build electrical charge |

These are directions, not final mechanics.
### 4.5 Elemental terrain reactions

Terrain is neutral by default and reshaped by elements, not claimed by them. Reactions are selective and ability-specific, not automatic for every Rogue of an element.
| Element | Possible reaction |
| --- | --- |
| Fire | Ignites vegetation and combustible objects |
| Water | Extinguishes fire; modifies water terrain |
| Wind | Moves light objects; clears or affects hazards |
| Earth | Interacts with stone and barriers |
| Jungle | Grows or modifies vegetation |
| Electric | Electrifies connected water or metal |

Rule: environmental synergy is a bonus, never a requirement. Electric must work on dry ground.
## 5. Combat Ability Structure

### 5.1 Basic attack

The main source of regular damage. Rogue-specific range, damage, projectile speed and size, pattern, ammo, reload, unload speed, projectile count and area. Basic attacks apply no automatic status effect; elemental identity comes from the passive, Element Art, Ultimate and terrain.
### 5.2 Element Art

The dedicated active elemental skill, with a cooldown. Each Rogue names its own technique (for example a flame burst, water wave, gust, stone barrier, thorn projectile or electric discharge).
- Tap: auto-aim where appropriate.
- Drag: manual aim.
- Release: execute.
Terrain interaction depends on the individual ability, not on the Rogue’s element alone.
### 5.3 Ultimate

Unique per Rogue and charged over time and through combat. It may be damage, defense, mobility, support or area control, or a blend, and may or may not carry an elemental effect. Control depends on the ability: tap for self-buffs, drag for directional, auto-target for targeted, placement indicator for area.
### 5.4 Overdrive (replaces Rage / Awakening)

Purpose: a comeback tool that lets a losing Rogue survive an unfavorable matchup and trade fairly. It is not a way to flip the chart.
| Property | Value (test) |
| --- | --- |
| Meter | Fills only from damage taken; full when you have taken 100% of your max HP |
| Activation | Small tap-only button, no aiming |
| Duration | 3 seconds |
| Effect | Your outgoing 0.85x becomes 1.0x, and incoming 1.2x damage against you becomes 1.0x. Advantages are unchanged |
| Cost | Meter empties; no Ultimate charge gained for 10 seconds afterward |

[Confirm] If four buttons feels too crowded on mobile, test an auto-trigger at full meter instead.
Keep it simple in v1: no Overdrive upgrades or branches.
## 6. Status Effects

| Category | Status | Effect |
| --- | --- | --- |
| Damage | Burn | Damage over time |
| Control | Slow | Reduced movement speed |
| Control | Root | No movement; can still attack |
| Control | Stun | Temporarily disables actions |
| Defense | Shield | Absorbs damage |
| Mobility | Speed boost | Increased movement speed |
| Mobility | Knockback | Pushes a Rogue away |
| Combat | Interrupt | Cancels a channel or cast |

v1 set: Burn, Slow, Root, Shield, Speed boost, Interrupt. Introduce stun and other hard control carefully, later.
Safeguards: no stun chains (a per-target immunity window after any hard control), capped slow stacking, clear visual indicators, and players keep meaningful control.
## 7. Movement, Aiming and Controls

- Movement: free, continuous (no grid). A joystick push only sets direction: every push moves the Rogue at its full speed, with no class-based, carry-based or attack-based speed penalty.
- Manual aim: drag, aim, release. Auto-aim: tap. Auto-aim prefers visible, valid enemies and never fires through blocking obstacles. A small thumb wobble (about 40 px) still counts as a tap; the aim preview shows the real range and shot width, and for throwers the drag distance sets how far the shot lands.
- Buttons: Attack, Element Art, Ultimate, plus a small Overdrive button.
- Fairness: both teams use identical movement, aiming, projectile and collision rules. No team-specific offsets or hidden advantages. Rogues never collide with each other (allies or enemies); only walls and obstacles block movement.
## 8. Ammunition and Reloading

- Brawl Stars-inspired. Most Rogues have about 3-4 ammo slots, but capacity varies (single heavy shot, stream attacks, special systems).
- One reload timer runs at a time. Each time it finishes, the Rogue gains one ammo and the timer restarts until ammo is full. Firing never resets a reload in progress.
- Unload speed sets how fast consecutive shots fire.
- Ammo, reload, unload speed, damage, projectile count and spread are all tuned per Rogue to give each a distinct rhythm. HUD: a fixed-width row of ammo bars sits under the Rogue; the bar currently reloading fills left to right, and each shot empties the rightmost full bar.
## 9. Terrain and Map Architecture

Continuous 2.5D environment with defined collision shapes.
### 9.1 Structural levels

| Level | Status | Contents |
| --- | --- | --- |
| Ground (0) | v1 | Grass, water, walls, barriers, trees, hazards |
| Elevated (+1) | v1 | Platforms, big trees, bridges, climbable routes |
| Underground (-1) | Post-v1 (reserved) | Tunnels, passages, entrances. Architecture keeps room for it |

Structural levels can never be destroyed by abilities. Terrain objects (walls, grass, trees, water) are placed within levels and have independent properties.
### 9.2 Climbing

Only designated terrain and big trees are climbable. Walls are not. Climbing has a readable transition, not an instant teleport. Open question: whether Rogues can attack while climbing (default for tests: no).
### 9.3 Walls and barriers

Block movement and eligible projectiles. Never climbable. Destructibility is a per-object property. Barriers are thin cover. Prototype status: indestructible rectangular walls exist; they block Rogues and straight shots, and thrown shots fly over them.
### 9.4 Big trees

Elevated, walkable structures with foliage concealment (see 9.5). They block ground movement and projectiles, and ground Rogues cannot hit those on top. Access is through designated climbable points.
### 9.5 Grass, foliage and concealment

| Action | Revealed? |
| --- | --- |
| Standing or moving in grass or foliage | No |
| Shooting or using an ability | Yes, for 1.5 s |
| Taking damage | Yes, for 1.5 s |
| Enemy within 2.5 hitbox-widths | Yes, while close (prevents grass camping) |
| Leaving cover | Visible normally |

### 9.6 Water

- Shallow: enterable by all, small movement penalty. Water Rogues take no penalty.
- Deep: larger penalty; may need bridges or special routes.
- Water must never become dangerous to every non-Water Rogue by default.
### 9.7 Traversal and hazards

- Bridges: structural connections between levels or platforms.
- Jump pads: consistent, readable rapid traversal.
- Ziplines: later feature, not needed for the first map.
- Hazards: few on early maps. Each needs a clear visual, a predictable effect, a readable warning and counterplay.
### 9.8 Map layout and symmetry

Maps are taller than the screen. Blue spawns at the bottom and red at the top, and the camera follows your Rogue at normal zoom.
Symmetry rule: a symmetric map is rotated 180°, not just mirrored. A feature at (x, y) has its counterpart at (width − x, height − y). Then anything on your team’s left appears on the enemy team’s left from their point of view, so both sides face the same layout. A plain left-right or top-bottom mirror would give each team a left lane that differs from the other team’s left lane. Maps do not have to be symmetric, but when they are, they follow this rule.
Range rule: normal attack range stays inside the visible screen (about 520 units, since the screen shows about 540 units above and below a Rogue). A special ability may widen the camera briefly if it needs more.
Current test map: a 1800 × 2280 play area with a faint grid, a spawn zone at each end, eight indestructible walls (four central blocks and four lane pillars) and six relic spawn points, all placed with 180° symmetry.
## 10. Elevation and Attack Rules

### 10.1 Standard projectiles

| Attacker → Target | Allowed? |
| --- | --- |
| Ground → Ground | Yes |
| Elevated → Elevated | Yes |
| Ground ↔ Elevated | No |

(Underground rules are deferred with the level.)
Elevated Rogues get +10% range and a vision advantage, and no damage bonus.
### 10.2 Throwers

Thrower attacks may cross between ground and elevated, but only against targets currently visible to the thrower or a teammate. No blind cross-level fire. Further constraints:
- Slow arcing projectile with a landing indicator visible to the target.
- Minimum range.
- Each attack declares its permitted target levels explicitly; the class label alone grants nothing.
- Goal: valuable, but never mandatory on elevated maps.
Throw styles. Both styles ignore walls; they differ only in timing.
- Lob: high arc and a fixed flight time at any distance, so even a close throw is slow and easy to read.
- Bowl: low arc and a flight time that grows with distance, so a close throw lands almost instantly and a far throw takes longer.
Landing readability. The thrown ball is its own indicator: it grows near the top of its arc, shrinks as it comes down, and casts a shadow that tightens on landing. A faint ring showing the splash area appears only during the last 0.35 s. While aiming, the thrower sees an arc preview from the Rogue to a splash circle; drag distance sets how far the shot lands, and a tap auto-targets the nearest visible enemy.
### 10.3 Ability exceptions

An ability may explicitly cross levels (a shockwave that hits elevated terrain, for example). Such exceptions must be intentional and clearly communicated.
## 11. Camera and Readability

- Walls may fade when they obscure a Rogue, but visibility and line of sight are separate systems. Seeing a Rogue behind a wall never means you can shoot through it.
- Players must always be able to tell which level they are on, what is climbable, what blocks projectiles, what conceals, and which attacks cross levels.
- Visual ambiguity must never decide a fight.
Camera. The camera follows your Rogue at normal zoom and does not zoom out for ordinary attacks. Because maps are taller than the screen, ranges are capped to what you can see. A dead player follows an ally with the camera and, when the mode allows it and two or more allies are alive, can switch between them.
## 12. Object Interaction Rules

Each attack declares how it interacts with objects: blocks movement, blocks projectiles, penetrates, destroys, reacts to elements, conceals, can be passed over, or is affected by area attacks. A wall-penetrating projectile does not automatically penetrate foliage. Use consistent rules, not per-case exceptions. Straight projectiles stop at walls; thrown projectiles ignore walls and deal area damage where they land.
## 13. Destruction

Abilities may destroy designated destructible objects but never structural levels. Destruction affects only eligible objects in the effect area. The game does not create escape routes or rescue players from bad landings; a Rogue trapped by its own Ultimate landing made a positioning mistake.
## 14. Game Modes

### 14.1 Relic Rush (flagship, 3v3)

Collect relics from the arena and deposit them at your team’s altar. First team to 8 deposited relics wins, or the team with the higher score when time runs out.
| Rule | Setting (test) |
| --- | --- |
| Relic spawns | One relic at a time every 7 s (3 s in overtime) at one of six symmetric points; each spawn is telegraphed 1.5 s ahead; at most 4 relics on the map (6 in overtime) |
| Carry limit | Max 3 relics, no speed penalty; gold markers under the Rogue show how many it carries |
| Death | Carried relics scatter around the body and can be collected after 0.6 s |
| Respawn | 3 seconds at your team’s start point with full health and ammo and no relics, then 2 seconds of spawn protection |
| Altars | One per team, rotating through home, center and away (see 14.2) |
| Deposit | Stand in your altar’s circle: 1.0 s plus 0.4 s per relic carried. Damage does not interrupt it; leaving the circle or a hard status effect does |
| Match length | 180 s. First team to 8 deposited relics wins; otherwise the higher score at time-up wins |
| Tie | Overtime (see 14.4) |

Anti-camping comes from relics spawning one at a time in contested spots, altars that rotate out of safe positions, and the risk of dropping everything on death.
### 14.2 Altar rotation

Each team has its own altar, and both altars move together, so neither team gets a better phase. The order is Home → Center → Away → Center, repeating, with 30 s per phase and a warning ring 8 s before each move.
- Home: your altar is in your half, outside the spawn zone. Cashing in is safe, so the fight is over relics.
- Center: both altars sit in the middle of the map, a shared brawl.
- Away: your altar is in the enemy half. Blue’s altar is in the north while red’s is in the south, so the teams cross paths.
In overtime both altars lock to the center.
### 14.3 Respawn and spectating

Dead Rogues respawn after 3 seconds. While waiting, they follow an ally with the camera, and a Next button cycles between allies when two or more are alive and the mode allows it. In modes without respawn they spectate until the match ends.
### 14.4 Preventing draws

Every match has a winner.
1.  A tie at time-up starts overtime: relics spawn every 3 s, deposits are faster, both altars sit in the center, and the next deposit wins.
2.  If nobody scores within 45 s of overtime, the winner is decided by relics carried, then total health of living fighters, then a coin flip.
3.  Idea for later: if nobody has scored for 30 s, a golden relic worth 2 spawns on the altar to break stalemates.
### 14.5 Mode rules

Modes are data: a rules file sets the win condition (relics or elimination), win score, match time, respawn time, spawn protection, whether relics and altars exist, and whether spectators can switch targets. Relic Rush is the default. Elimination (no respawn, last team standing, time-up decided by remaining health) is the second test mode.
### 14.6 Future modes

Territory (control zones) and Last Rogue Standing (solo or team survival, possibly with element surges). Developed only after Relic Rush is validated.
## 15. Progression and Customization

v1: no skill trees, gadgets, alternate Element Arts or Overdrive branches. Every Rogue has a fixed kit, because the base game already has too many interacting systems to add customization safely.
Later: alternate Element Arts, tactical variants, passive and Ultimate modifiers. Customization should change decisions and playstyle, not just add numbers, and the Rogue architecture should allow it without a redesign.
## 16. Balance Philosophy

Power comes from the type chart, Rogue stats, basic attack, Element Art, Ultimate, Overdrive, terrain, class and terrain reactions. These must not stack into unavoidable wins.
### 16.1 Stacking caps (new)

- Terrain gives utility, not damage. Concealment, elevation (range and vision) and water (movement) are the only terrain advantages. No terrain gives a damage bonus.
- Effective damage ceiling: elemental advantage combined with any other damage modifier is capped at 1.3x total.
- Every advantage needs counterplay (reveal rules, thrower indicators, walls to break, etc.).
### 16.2 Guidelines

Avoid hard counters, keep status effects readable, avoid excessive crowd control, ensure every element works without special map conditions, avoid mandatory classes, and never remove player control for long.
## 17. Development Strategy

Technical scope (updated after v0.4): retain an offline/local build against bots and add a small-group local multiplayer build for playtesting. The exact local networking model (same-device versus private LAN/Wi-Fi), host model and target player count are still to be decided. Public matchmaking, public servers, accounts, persistent progression and production-scale online infrastructure are outside this testing scope and will be considered separately.
| Phase | Content | Goal |
| --- | --- | --- |
| 0 | 1v1 chart sandbox: 6 element-only dummy Rogues, one map, ground only, basic attack and Overdrive | Check the chart feels visible and fair before anything else |
| 1 | Movement, basic attack, manual and auto aim, projectile collision, health, ammo and reload | Responsive combat |
| 2 | Passives, Element Art, Ultimate, Overdrive; three Rogues | Rogues feel different |
| 3 | Ground plus elevated, climbing, walls, grass, big trees, bridges, cross-level rules | Terrain architecture works |
| 4 | Elemental terrain reactions (selected), water, destructibles | Depth without overwhelm |
| 5 | First complete arena | Interesting decisions and engagements |
| 6 | Relic Rush | Full loop, pacing, coordination |
| 7 | More Rogues, maps and modes; later underground, ziplines, customization | Expansion |

Prototype status (Day 18): movement and touch controls running on Android, sequential ammo, the element chart, straight shooters and two throwers (Lob and Bowl), bots that use the same stat files, 2v2 teams, a scrolling map with walls, Relic Rush with team altars, respawn and overtime, and a rules file for modes. Next: grass and concealment, line of sight for auto-aim, bot pathfinding, then a second map and more Rogues.
## 18. Initial Roster

| Rogue | Element | Role | Tests |
| --- | --- | --- | --- |
| Tide | Water | Balanced all-rounder | Baseline combat |
| Cinder | Fire | Fragile long-range heavy hitter | Few shots that must be aimed |
| Boulder | Earth | Tank, short-range spray | Many shots at close range |
| Thorn | Jungle | Lob thrower | Fixed-time arcing splash |
| Spark | Electric | Bowl thrower | Distance-timed low throw |

These are prototype test Rogues; the final roster and balance come later. Dummies of every element cover chart testing.
## 19. Open Questions

Combat: Is the 1.2x / 0.85x chart healthy in practice? Do Ultimates and damage over time need exceptions? Is Overdrive fun or a crutch? How does auto-aim choose targets?
Terrain: Can Rogues attack while climbing? What happens when knockback pushes a Rogue near a level edge? How do area attacks treat foliage and multiple levels? How should grass interact with auto-aim and bot targeting?
Class balance: Can throwers still dominate? How do melee Rogues engage elevated enemies? How do maps stop one class owning every route?
Mode: Is Relic Rush engaging for the whole match? Do the home, center and away phases feel different? Is the deposit time (1.0 s plus 0.4 s per relic) enough risk now that damage does not interrupt it?
Progression: Will fixed kits give enough variety? Should later variants be tactical or passive?
## 20. Decision Summary

| System | Direction |
| --- | --- |
| Perspective / movement | 2.5D isometric look on flat top-down logic; continuous movement, no grid; the joystick moves at full speed |
| Camera | Follows the Rogue at normal zoom; no zoom-out; normal ranges stay inside the screen |
| Collision | Rogues pass through each other; walls block movement |
| Elements | Fire, Water, Wind, Earth, Jungle, Electric; fixed per Rogue |
| Chart | Intuitive pairs (may be one-way), checked by soft guardrails: net score within ±1 per element |
| Multipliers | 1.2x / 1.0x / 0.85x (test values) |
| Passives | Subtle and automatic |
| Active skill | Element Art (cooldown), tap to auto-aim, drag to aim |
| Ultimate | Unique per Rogue |
| Comeback tool | Overdrive: damage-taken meter, 3 s, neutralizes element penalties (not built yet) |
| Ammo | Rogue-specific; one reload timer at a time (sequential) |
| Throwers | Lob (fixed flight time) and Bowl (distance-timed); both ignore walls |
| Levels in v1 | Ground and elevated; underground reserved |
| Cross-level attacks | Throwers only, visible targets only |
| Terrain bonuses | Utility only, with a 1.3x total damage cap |
| Concealment | Revealed for 1.5 s after shooting/using an ability or taking damage; also revealed while an enemy is within 2.5 hitbox-widths (confirmed design) |
| Map symmetry | Rotate 180°, not just mirror |
| Flagship mode | Relic Rush 3v3 (tested 2v2 against bots) |
| Relic Rush | One relic per 7 s; per-team rotating altars; respawn 3 s; protection 2 s; damage does not interrupt deposits |
| Draws | Overtime, then a tiebreak chain; no draws |
| Modes | One rules file per mode (Relic Rush, Elimination) |
| Customization | None in v1 |
| v1 build | Offline vs bots plus small-group local multiplayer for testing; full online infrastructure later |

## 21. Vision

Players pick characters they enjoy, learn their abilities, read the elemental interactions, and master the arena. The element system gives depth, Rogues give identity, terrain gives tactics, and combat rewards skill.
Guiding principle: build a game that is fun before making it complicated.


---

## Post-v0.4 decision notes

- **2027-01-02 — Concealment:** proximity reveal is confirmed: an enemy within 2.5 hitbox-widths reveals a Rogue for as long as the enemy remains close. Shooting/using an ability and taking damage reveal for 1.5 seconds. Movement/standing in cover does not reveal.
- **2027-01-02 — Testing scope:** retain offline play against bots and add a small-group local multiplayer target for easier testing. The specific local-play/network model and target player count remain undecided; full online service infrastructure is not included in this scope change.
