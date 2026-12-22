# Battle architecture

The battle scene owns the current session. main.gd connects lifecycle, input, UI events, and domain actions, but no longer contains the frame drawing pipeline or the entire simulation loop.

- **battle_simulation.gd**: fixed-order passes for economy, queues and spawns, ship poses, contacts, fleet actions, defense and sorties, projectile resolution, cleanup, and objectives. It advances the session; do not put HUD updates or drawing here. The battle schedules simulation only while active.
- **battle_hud.gd**: presents objective status, ship readiness and queue progress, Harbor upgrades, and command controls. It writes controls, not battle state.
- **battle_view.gd**: draws the world, fleet, effects, and tactical map onto the existing canvas. It reads the session and does not change the match.
- **campaign.gd**: prepares the battle scene with typed properties and receives campaign events. Existing backup and save formats remain separate from battle state.

These modules use the battle session as an explicit argument for this first extraction. If new behavior needs substantial state of its own, give it a focused typed model instead of adding unrelated fields or relying on renderer/HUD side effects. Existing unit records remain dictionaries so this refactor does not also change unit behavior.

## Check for regressions

Run the Android workflow's smoke, touch, balance, waterline, atmosphere, and projectile checks. The project also includes tests/battle_trace.gd, a seeded comparison tool for campaign, objective drills, survival, and the projectile drill. Run the same script against both checkouts with the **same Godot version**, then diff the TRACE lines:

    godot --headless --path . --script tests/battle_trace.gd | grep '^TRACE ' > /tmp/battle-trace.txt

To test a revision before the trace script existed, pass its absolute path and use --path to select the older project checkout. Use distinct Godot data directories so saved progress cannot affect the comparison.

## 2.8.2 architecture review

- **fleet_catalog.gd** is the single definition of the 25 unit types, roles, weapon IDs, mounts and harbor defenses. The session's constant aliases keep existing callers compatible.
- **combat_rules.gd** owns stateless contact visibility, legal target selection (including fog, submerged units, team, range and priority), projectile choice, volley size and arcade damage counters. It accepts unit data and weather explicitly, never reads the scene tree or owns UI.
- **main.gd** still serves several responsibilities (scene/UI construction, input, match state, spawning, damage, audio routing and lifecycle). It and **campaign.gd** remain comparatively large. Most records are mutable dictionaries, and simulation/HUD/view still share a session reference. This is partial modularization, not a fully decoupled architecture.
- Next safe extraction: separate the battle UI/input controller, then separate the damage/ordnance resolver and typed unit state behind a session interface. Use the combat matrix and seeded traces before/after each step. Avoid rewriting the entire game at once.
- Regular spawns all reserve one slot for a mandatory siege flagship until it appears; afterward the normal 140-unit limit applies.

The 2.8.2 refactor was compared against the 2.8.1 seeded trace before changing the unit-cap policy. All six traces were identical.

## 2.9.0 UI and cosmetic modules

- `battle_fire.gd` reads visible damage and chooses bounded flame draws from a four-cell sprite atlas. It never writes to units or gameplay RNG.
- `beginner_ui.gd` computes goals, simplified status, and a suitable affordable visible ship recommendation; it never deploys a unit.
- `officer_bubble.gd` creates and animates a nonblocking speech bubble. `officer_radio.gd` retains voice-copy and short tip-copy separately.

## 3.0.0 adaptive combat and diagnostics

- `enemy_director.gd` observes visible nearby player units and proposes bounded changes to scheduled enemy groups; it does not spawn units or mutate combat stats. The session chooses when a wave is eligible and records reactions for officer advice.
- `unit_inspector.gd` calculates read-only status from the same target selection and weapon-reach rules as combat; the session routes battlefield taps and holds the selected UID. It never reveals hidden enemies.
- `wreck_effects.gd` owns cosmetic wreck poses, timed bursts and cleanup with quality caps. The session's existing damage/reward logic remains authoritative. Wrecks neither advance gameplay RNG nor participate in targeting, collisions or rewards.
- Existing dictionaries and the shared battle session still couple several modules; these additions avoid expanding that coupling into new gameplay responsibilities. A typed unit-state migration remains future work.

## 3.1.0 shared soundtrack

- `soundtrack.gd` is a single autoload that owns the music transport and scene ownership, transition gain, and independent suspension reasons. Menu and battle lifecycle hooks claim/release the same transport. The battle owns its own ambience and SFX pools and subscribes to suspension changes.
- `battle_audio.gd` remains the mixer and original effects library; mute-all now applies to all three buses without modifying stored slider values. Battle and menu comms use its existing ducking.
