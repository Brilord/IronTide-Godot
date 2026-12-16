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
