# Battle QA: automated checks and Galaxy device validation

## Automated gates (CI)

- **Combat matrix** (`tests/combat_matrix.gd`): 25 attackers × 25 targets × 2 sides = 1,250 controlled pairings. Independent expected-mask table verifies launch, actual flight/impact damage, friendly exclusion, expiry, and no unintended base damage. Also exercises range, dead and friendly units, surfaced/undetected submarines, fog, both harbors, flagship shield and automatic defense batteries. A stationary victim is intentional; this is not a complete live duel or balance matrix.
- **Fleet stress** (`tests/fleet_stress.gd`): three seeded mixed battles at 140 units, 56 seconds of simulated time each, repeated reinforcements, normal/battery modes, several weather settings, hold/advance/retreat, pause and restart. Checks unit IDs/state, projectiles, cosmetic pools, economy, replay cleanup, scene-node count and reserved flagship capacity. Reports host-side simulation p95 and Godot static memory as diagnostics, not portable pass/fail timing thresholds.
- **Touch** (`tests/touch.gd`): wide/small viewports, generated finger input, repeated fleet-strip swipes during a 100+ unit mixed Richelieu battle, and exactly one accepted deployment. These are emulated events, not taps on a phone screen.

## Physical Galaxy checklist (not executed in headless CI)

1. Install the current preview APK. In Android, choose the normal display refresh rate and note the model, OS version, graphics setting and battery/thermal mode. Test standard settings and Battery Saver separately.
2. Launch Classic Opening 03 (Richelieu). Open Battle Menu → Frame check. The local panel reports rolling FPS, 95th-percentile frame interval, accepted/blocked fleet taps, swipes, and peak sampled unit/projectile counts and engine static memory. Engine memory may be unavailable on release builds; it excludes GPU/OS memory and is not total app RSS.
3. Play for at least five minutes (including the air raid). Swipe the fleet strip in both directions during combat, then tap one affordable card. Repeat 20 times. Each deliberate tap should queue one unit, each swipe should queue none, and camera position should remain fixed. Check an unaffordable card: one blocked tap, zero launches.
4. Note frame-check readings before battle, during the busiest wave, and after a restart. Target 60 FPS where the hardware allows; investigate sustained 95th-percentile frame intervals above 33 ms, crashes, unexpected heat, or persistent growth. This target is a QA goal, not a performance guarantee.
5. Restart three times and repeat on Battery Saver. Confirm shockwave/particle limits, no old sound continuing, and no missing fleet taps. If ADB is available, capture process memory with `adb shell dumpsys meminfo com.brilord.irontide.preview` at each checkpoint; compare under the same conditions.
6. For a bug report, record the stage, graphics mode, visible fleet mix, what was tapped, screenshots/video, and the on-screen metrics. Headless tests cannot measure GPU frame pacing, hardware speaker quality, Android thermal throttling or real touchscreen latency.
