# Iron Tide — Fleet Command v3.9.0 development build

Independent Godot 4 recreation inspired by Black Navy War 2. This is not a decompiled or official port. No original game assets or source are included. Existing Unity projects are unrelated.

## v3.9.0 — Endless waves & boss rush
- ENDLESS · BOSS RUSH has its own hub with rules, best cleared wave, total flagships sunk and the rotating boss roster. Every wave is a deterministic, stage-gated queue: regular density is min(14, 3 + floor((W+1)/2)), with one spawn per max(0.65, 1.8 − 0.045(W−1)) seconds. No 30-second timer or adaptive campaign squadrons. Earn 55 + 12W coins on a full clear, then take a six-second supply break. Coins are capped by storage as usual.
- Enemy HP = base hull × difficulty (0.85/1/1.25) × [1 + 0.085(W−1) + 0.0065(W−1)²]; enemy damage multiplier = min(2.2, 1 + 0.035(W−1)). Every fifth wave has a mandatory flagship (exception to the ordinary roster unlock gate) and 3–5 stage-gated escorts, with a further gated reinforcement group at half health. Flagship HP receives an additional × [5.5 × (1 + 0.30(B−1))], B = floor(W/5). Boss reward = 400 + 180B coins, in addition to ordinary salvage and wave-clear reward.
  
  | Wave | Enemy HP | Enemy damage | Spawn interval | Boss | Extra boss HP multiplier | Boss coins |
  |---:|---:|---:|---:|---|---:|---:|
  | 1 | 1.000 | 1.000 | 1.800s | — | — | — |
  | 5 | 1.444 | 1.140 | 1.620s | Breakwater Dreadnought | 5.50 | 580 |
  | 10 | 2.292 | 1.315 | 1.395s | Stormglass Carrier | 7.15 | 760 |
  | 15 | 3.464 | 1.490 | 1.170s | Soundless Leviathan | 8.80 | 940 |
  | 20 | 4.962 | 1.665 | 0.945s | Breakwater Dreadnought Mk II | 10.45 | 1120 |
  | 30 | 8.932 | 2.015 | 0.650s | Soundless Leviathan Mk II | 13.75 | 1480 |

- Breakwater sheds armor, Stormglass summons aircraft and Soundless dives at half health; the sequence repeats at progressively stronger tiers. No enemy-base victory in endless. Enemy deployment reserves 20 of 140 unit slots so a full allied fleet cannot permanently block the next wave. Existing fleet and defense unlock gates remain, based on the highest campaign stage (up to 30).
- KO/EN top status includes wave, boss countdown, best wave, cash and base health. A touch-transparent sky warning and flagship HP bar appear only on boss waves. The records totals include cumulative bosses sunk and track best bosses in one run for new-record flags; debrief reports boss kills and best cleared wave. Defeat credits remain 20 per fully cleared wave, including a defeat during the supply break.
- Checkpoint version 1 and backup v2 remain compatible. New snapshots restore the exact phase, queue, timers, boss UID/count and active boss encounter. Legacy timer survival saves preserve their displayed wave and existing ships, then seed that wave under the real rules. Old backups default new boss counters to zero.
- All twelve Lv15 harbor upgrades continue to work without changing their costs, campaign enemies, campaign progression, classic openings, training, or other modes.

## v3.8.0 — Expanded harbor technology
- The Base tab expands from **6 upgrades capped at Lv5** to **12 upgrades capped at Lv15** in campaign, survival and practice. Existing first-five-level costs/effects are unchanged; levels 6–15 continue at tapered rates. The new page is reachable via Previous/Next or a horizontal swipe; keys 1–6 buy the current six cards. Every card shows localized level, progress, current → next effect, next price and purchase state; maxed cards remain tappable for feedback.
- Level is battle-local. The new supply convoy delivers a reserve increment on purchase (75 coins per level, subject to storage capacity), plus recurring income, since a fresh/replayed battle intentionally resets all levels. Free practice purchases do not mint the one-time reserve. The initial-cash calculation also includes the reserve of any starting level; standard starts use zero. No new persistent upgrade currency is introduced.
- All effects and costs share `harbor_upgrades.gd` between gameplay and the preview. Let L be the current level, E=min(L,5), T=max(L-5,0). Prices for buying levels 1–5 are base + (target level−1) × step; levels 6–15 cost ceil(previous price × 1.15). Prices are coins; practice is free.
  
  | Upgrade | Effect at level L | Lv1 | Lv5 | Lv15 |
  |---|---|---:|---:|---:|
  | Supply line / 보급선 | +9E + 6T coins/s | 130 | 550 | 2235 |
  | Recycler / 재활용 | salvage fraction 0.15 + 0.12E + 0.04T | 150 | 630 | 2559 |
  | Factory / 공장 | production rate 1 + 0.30E + 0.15T (before research/skill) | 190 | 770 | 3122 |
  | Repairman / 수리 시설 | dock repair 3.5% + 0.8E% + 0.4T% of hull/s; base heal 3E + 2T HP/s | 140 | 580 | 2357 |
  | Warehouse / 창고 | capacity 1000 + 650E + 500T | 120 | 480 | 1952 |
  | Base / 기지 | HP 3000 + 600E + 450T (before research); cap 1 + ceil(L/3) batteries | 250 | 1050 | 4257 |
  | Ammo depot / 탄약고 | harbor/fixed defense reload time × (1−0.025L) | 180 | 700 | 2838 |
  | Fire control / 사격 통제 | harbor/fixed defense damage × (1+0.04L) | 210 | 790 | 3204 |
  | AA intercept / 방공망 | damage to enemy aircraft × (1+0.03L) | 190 | 730 | 2959 |
  | Supply convoy / 보급선대 | reserve 75L delivered incrementally, +4L coins/s | 175 | 655 | 2663 |
  | Nanite shield / 나노 실드 | home damage × (1−0.03L), max reduction 45% | 260 | 1000 | 4054 |
  | Command post / 지휘소 | skill cooldown 45−1.2L seconds, min 27 s | 230 | 870 | 3529 |

- Harbor batteries cap at 6 at Lv15; the six art channels map levels 0–15 to visual growth 0–5. Classic openings keep the original six upgrades, Lv5 ceilings, battery limits and visuals, and never unlock the new upgrades. Training still displays only Income.
- Checkpoint format version 1 remains readable: six-level v3.7.0 snapshots are padded with zeros, numeric levels are clamped, and 12-level checkpoints preserve the current Base page and six art channels. Existing purchased legacy batteries (up to six) are retained but no additional ones can be purchased until the new cap permits it. Backup v2 and earlier backup codes remain compatible, including records and undo snapshot.
- Regression suites cover old costs, actual gameplay effects, both languages and both pages, safe-area touch gestures, max/no-spend behavior, legacy and new checkpoints, backup rollback, training and classic modes. No changes to enemy scaling, ship stats/costs/unlocks, missions, campaign progression, portraits, soundtrack or silent comms.

## v3.7.0 — Anime officers & safer operations
- All 20 officer slots and three existing visual-pack overrides now use original, AI-generated cel-shaded anime-style naval illustrations commissioned for this project. Rin, Luna, Akane and Elise have coordinated alternate uniforms. Each portrait is a 512×512 compressed WebP; the character-free campaign art, loading splash and bridge scenery remain unchanged.
- Spoken commander clips and playback paths have been removed entirely. MUSIC and BATTLE SOUNDS are the only mixer controls; Steel Horizon, combat SFX, written portrait bubbles, tips and existing accessibility settings remain.
- PLAY → Continue opens the first unlocked uncleared operation in the current difficulty with the selected officer. Stage cards show objective, stars, best time and score (a dash if not recorded).
- Backup codes are version 2; version 1 remains importable. Import validates progression/ratings/record shape and ranges, then atomically stores a one-use undo snapshot of the prior progress alongside the new save. Undo Last Import restores it; rejected imports leave both progress and snapshot untouched.
- In battle MORE, Restart, Leave and Return to Checkpoint have touch-sized confirmation overlays; Back cancels the overlay first. Checkpoints are written at launch and existing autosave points, and restoration pauses the recovered match. Replay and Next Operation after debrief are unchanged.
- New campaign-safety regression checks and existing touch/audio/portrait suites cover these paths. No combat balance or economy changes.

## v3.6.0 — Service record & fleet spectacle
- Campaign victories now offer **Next Operation** when the next stage is unlocked, preserving the officer and difficulty. Practice, training, survival, classic, story and defeat do not offer this shortcut.
- The debrief displays elapsed simulation time, coins actually received (not starting cash or overflow), enemies sunk, ships deployed/lost and net base HP damage. Scores are stars × 10,000 + earned coins + remaining base HP (rounded). First clears establish records; later clears must strictly improve time or score to earn the gold badge.
- MORE → Records shows cumulative completed-battle service totals and separate Easy/Normal/Hard stage histories. Swipe horizontally or use the page buttons. Star clears count distinct difficulty/stage pairs. Credits earned counts campaign, survival and mission rewards, not the starting balance. Legacy saves retain progression; history begins at zero, and backup codes include the new records. Mid-battle checkpoints preserve earned coins and losses.
- Procedural steel plating, cool rim highlights, reflected wakes, turret highlights, glowing tracers, sparks, splash columns, oil and bubbles, muzzle smoke and flagship entry effects are layered around the existing artwork. Saver reduces VFX pools; Reduced Effects suppresses particle emission. No new assets or balance changes.
- Godot 4.3 CI includes records/debrief coverage plus KO/EN wide/small touch navigation. Physical Android performance and installation remain device-test items.

## What's included
- 100 procedurally varied stages in ten chapters; three difficulty tracks with independent stars and save progression.
- Twenty selectable officer slots (sixteen distinct illustrations plus four alternate commissions), four active skill archetypes, XP, equipment, gifts and bond levels. No real-money purchases.
- HQ secretary portrait, campaign selection, briefings, shipyard refits, nine research branches (three gated programs), dormitory, personal missions, achievements, survival mode, and audio toggle.
- Surface, submerged and air combat, animated aiming overlays, carrier sorties, depth/sonar restrictions, armor, critical hits, torpedo trails, sinking fades, weather overlays, original synthesized SFX and loop.
- Android landscape project with ARM64 debug export preset and GitHub Actions workflow for headless smoke testing and APK export.

## Run
Open project.godot in Godot 4.3 or later and press F5. All assets are included in the downloadable ZIP. Campaign → difficulty → stage → briefing → battle. Credits are earned through wins and survival, and spent on permanent upgrades. The v0.3 save is migrated into a separate v0.4 save.

## Test and export
`godot --headless --editor --path . --import --quit`
`godot --headless --path . --script tests/smoke.gd`
The Android workflow imports assets, runs regression suites, and exports a debug APK, a separately installable preview APK, and a stable signed APK when release-signing configuration is present. Check the workflow artifacts and signing notes before installing.

## Known limits
This remains a development build. Automated headless regression suites and Android export checks are not substitutes for physical-device gameplay and audio testing. Stages share one battlefield geometry; boss names/profiles are generated and reuse ship sprites. Four officers are alternate-uniform variants and abilities share four archetypes. Personal missions reuse campaign battle logic, not bespoke story cinematics. Shipyard refits use existing ship classes; advanced research improves those classes rather than unlocking new unique models. Carrier animations, independent aiming, sinking and weather are simplified 2D effects. Combat SFX are synthesized; Steel Horizon is the original music loop. No full skeletal or Live2D animation.

### v0.5: Fleet and harbor
- Original, side-profile navy silhouettes remain in use, with class markings and water wakes.
- Enemy ships arrive in groups with gaps to rebuild; ship counters remain arcade-style.
- Every combat upgrade grows a visible part of the same harbor: gantries, lamps, storage, recycler modules, repair bays, or armor. Battery construction animates separately.
- Use Fleet guide in battle for the counter and upgrade overview.

### v0.6: Reinforcements
- Four new original silhouettes: Corvette, Torpedo boat, Fleet tender and AA escort.
- Their roles are fast anti-sub screening, close-range attacks on heavy units, nearby surface-ship repair and anti-air screening, respectively.
- Tap **New units** in battle or the Shipyard; the core fleet keeps its original-sized buttons. Use Tab on desktop.
- New ships unlock at stages 1–4. Existing save/refit indexes are preserved.
- Six projectile styles distinguish shell volleys, tracers, torpedoes, air drops, flak, and depth bursts. Mobile-friendly effect culling and caps prevent effects from piling up.

### v1.7: Swipeable fleet
- In battle, the **Fleet** tray is a single row. Drag left or right through all 21 ship cards, then tap a card to deploy. The bar below the cards shows how far you've scrolled; Harbor keeps its own upgrades.
- On a mouse, drag or use the wheel over the ship row. A drag never deploys a ship or moves the battlefield camera.

### v1.8: Clearer battle feedback
- Fleet cards tell you whether a ship is ready, needs more coins, is locked, is building, or is waiting. Tapping an unavailable card explains what to do without spending coins.
- See the next launch and queue size next to the fleet row. The top line below the battle stats gives the current goal in plain language.

### v1.9: Battle atmosphere
- Damaged ships leave soft smoke that rises, expands, and drifts. Weather changes the wind and surface drift.
- Spray arcs back into the water, sending out foam ripples. Sinking ships tilt and leave floating debris that bobs and fades.
- These effects use a separate cosmetic simulation, with smaller particle budgets in Battery Saver. Fleet balance, targeting, and damage are unchanged.

### v2.0: Hull finish and waterline
- The original surface ships have a weathered steel finish with lit edges and hull plating. Hostile ships retain warm accents and their red health bars.
- Surface ships draw at the same waterline regardless of their formation row, with the submerged part of the hull masked by the sea. Bow foam and stern wakes follow the visible hull. Aircraft and submarines remain in separate layers.
- The Fleet Dossier uses the same art and waterline rendering as battle. Stats and movement are unchanged.

### v2.1: Storm and night scene art
- Original storm and moonlit landscape plates replace the simple color tints. Both align the horizon to the live waterline and pan with the camera.
- Night Raid brightens in the last 12 seconds as dawn approaches. Weather, mission timing and control positions are unchanged.
- New built-in image generation assets: `assets/sea_storm_v21.webp` (slate storm clouds with warm openings over empty water), `assets/sea_night_v21.webp` (an indigo moonlit ocean with a gentle soft reflection). Both prompts specify an unobstructed side-on horizon and no ships, text, or UI.

### v2.2: Underwater projectile visuals
- Depth charges show a short arc, one entry splash, sinking bubbles, and a rippling pulse below the surface.
- Air-dropped torpedoes make a separate splash before leaving a horizontal bubble wake. Bombs that miss can sink out of view without a second hit.
- Try **Play → Practice → Open Battle → Projectile Drill**. It starts with a sonar ship, a sub, and two aircraft. These effects do not change damage, targeting, or campaign progress.

### v2.3: Battle code cleanup
- The battle scene coordinates the match. Simulation ticks, HUD updates, and battlefield rendering now live in separate modules.
- Campaign setup uses typed battle properties. The save and backup formats, gameplay balance, and touch controls are unchanged.
- See [Battle architecture](docs/battle-architecture.md) for module boundaries and a deterministic comparison recipe.

### v2.4: Projectile test range
- **Play → Practice → Open Battle → Projectile Drill** opens a standalone range. Swipe one row and tap any of eleven demonstrations, from tracers and cannon water misses to sinking depth charges and air-dropped torpedoes.
- Steel hits, water misses and underwater bursts use distinct layered arcade cues in both the range and ordinary battles. The range cannot damage targets, spend coins, or advance campaign progress.

### v2.5: Icon + label buttons
- Common menu and battle buttons now pair original vector symbols with their original text. Compact controls use smaller inline icons to keep their tap area and wording.
- Projectile Drill has a different pictogram for every shot, including separate hit and water-miss cards. Fleet and defense buttons keep their existing unit artwork.

### v2.6: Classic Openings
- **Play → Practice → Classic Openings** gives Potemkin, Dreadnought, and Richelieu full battles, with new coin pacing, curated fleets, staged enemy waves, and a flagship that enters once its harbor has taken enough damage.
- Fixed Normal difficulty and no saved refit bonuses. The main campaign, saves, and instant Classic Flagship Drills are unchanged.
- The opening three names and stage-specific roster idea are based on original gameplay recordings ([Potemkin](https://www.youtube.com/watch?v=eO_k8glyqNY), [Dreadnought](https://www.youtube.com/watch?v=r5sskvCUUfs), [Richelieu](https://www.youtube.com/watch?v=cptPyVcfnPY)). Iron Tide uses its own unit mixes, economy, stats, and timing; these are adaptations, not frame-by-frame reproductions.

### v2.7: More Classic stages, defeat tips, and Frame check
- **Play → Practice → Classic Openings** now includes full Nagato, Vanguard, and Bismarck battles. Their own economies, fleets and wave patterns are Iron Tide adaptations; earlier openings and Classic Flagship Drills remain available.
- A defeat shows one suggestion based on that battle's ship losses, convoy outcome or idle shipyard. It respects which AA ships are available and never adds a hint during battle.
- For phone checks, open Richelieu, then **More → Frame check**. The optional overlay shows rolling engine frame intervals and routed Fleet swipes, accepted taps, and blocked taps. Swipe the fleet row during the air wave and tap one affordable ship; only Accepted should advance on that tap. For a sustained check, play a few minutes, then compare against Battery Saver in the same scenario. This doesn't collect data or replace a physical installation test.

### 2.8.0 — Original visual overhaul

- Generated, original art for all 25 fleet unit types with team-specific opposing sprites, including air and submerged units. The legacy art remains available as a fallback.
- Four horizon-aligned campaign panoramas (Arctic, tropical, industrial harbor, moonlit night); separate calm, storm, and underwater textures scroll independently from the distant scenery.
- Five harbor appearances, a damaged headquarters image, health-dependent damage overlays, staged explosions and water splashes, smoke, debris, and muzzle flashes.
- Three refreshed officer portraits (Rin, Akane, Elise), campaign illustrations, launch splash, medals, and selected menu icon artwork. Existing officer identities, progression, physics, and weapon values are unchanged.
- Imported cutouts are capped at 480 pixels and the visual pack uses cached textures and the existing low-power mode. Original source art is kept outside the runtime files; the optimized in-game images live in `assets/visual_pack/`.
- Run `godot --headless --path . --script tests/visual_pack.gd` after importing the project to validate asset coverage and horizon alignment.

### 2.8.1 — Siege and combat feedback

- Fixed the formation bottleneck at both harbors. Short-range attacking ships can move past stopped long-range ships into staggered firing positions; range is measured to the visible harbor front instead of its center. Hold/retreat orders, fleet support roles, and the flagship shield remain in force.
- The flagship phase now clearly labels the protected harbor. Ship sinking rewards and harbor destruction cannot trigger twice; replay stops old sound effects.
- Shells, bombs, torpedoes, depth-charge hits, sunk ships and destroyed harbors now produce differentiated impact feedback, including expanding air/water pressure rings. Major impacts retain priority in saturated effects pools, and off-camera effects do not consume the on-screen pool.
- Layered original explosion sounds have increased transient, low/mid-frequency pressure and longer tails. Nineteen PCM clips are baked ahead of time; an effects bus limiter protects overlapping cues. Regenerate using `godot --headless --path . --script tools/bake_combat_audio.gd`.
- New regression suites: `tests/siege_combat.gd` (12/12 firing participation on both sides, 48/48 large-fleet stress, orders, gates, rewards), and `tests/explosion_feedback.gd` (pressure rings, caps, replay, PCM signal strength, and limiter).

### 2.8.2 — Combat validation and code structure

- Added the 1,250-pair unit matchup matrix with real ordnance resolution and separate harbor/defense checks.
- Added 140-unit mixed-fleet stress trials, including battery mode, weather, pause, orders, replay, and finite-state/resource-cap assertions. Both new suites run before Android export.
- Reserved one battlefield slot for the mandatory flagship, preventing full-fleet siege launches from overflowing the cap.
- Increased crowded Richelieu touch coverage to over 100 mixed units and added repeated swipes.
- Extracted the fleet catalog and stateless combat rules; see [architecture notes](docs/battle-architecture.md).
- Enhanced the optional Frame check panel with peak sampled fleet/projectile counts and Godot engine-memory diagnostics. See the [device QA checklist](docs/device-performance-qa.md) for physical Galaxy testing; headless results are not measured phone FPS.

### 2.9.0 — Readable battles and fire art

- Four original alpha flame animation frames are packed into one 512×512 texture. Damaged surface ships, harbors, and visible sinking hulls burn; the flames follow hull positions and disappear as ships repair or sink. They do not add damage. Up to 22 visible flames (8 in Battery Saver); pauses freeze their animation.
- Animated speech bubbles display the selected officer's portrait and short battle advice. Urgent warnings override ordinary tips, chatter has a cooldown, and the portrait toggle can disable tips. The speech bubbles remain written advice; spoken clips were removed in v3.7.0.
- Simple controls are the default. A gold border recommends a suitable affordable visible ship, the HUD uses plain-language goals and larger labels, and direct Orders move into the Battle Menu. Detailed controls remain selectable from Menu → Controls. Both preferences are saved locally. No economy or combat-balance rules change.
- `tests/fire_and_simple.gd` verifies flame frames, selection/anchoring/culling, power modes, bubble priority and toggle, suggested units, and replay. Touch tests exercise both control modes. The interface is designed to reduce reading and mis-taps; it is not yet validated with children or a physical Android device.

### 3.0.0 — Adaptive battles and cinematic wrecks

- Later ordinary Siege and survival waves on Normal/Hard can adapt to visible nearby player aircraft, submarines or heavy surface ships. Adaptation changes only the composition of scheduled waves, respecting unit unlocks, a bounded group budget and a surface escort. Normal replaces at most one ship per eligible alternate wave, Hard at most two; Easy, Classic and scripted objectives keep their existing pacing.
- Tap a living friendly ship on the battlefield for its HP and current action or reason it cannot fire: reload, incompatible target, range, repair, or a protected harbor. Tap empty water to dismiss; dragging still pans. Hidden enemy contacts are not revealed.
- Surface wrecks roll and settle with timed deck explosions and foam; aircraft crash and submarines collapse underwater. Flagships have longer sequences. Flames move with the wrecks; cosmetic wrecks are capped at 28 (10 in Battery Saver), independent of damage, rewards and gameplay RNG.
- `tests/adaptive_combat.gd` verifies adaptive rules and integration, combat inspection, and bounded cinematic effects. Wide and small touch suites cover hull selection, dismissal and drag behavior.

### 3.1.0 — Steel Horizon soundtrack & audio polish

- The supplied original **Steel Horizon** track (66.21 seconds, stereo Ogg Vorbis, 44.1 kHz) is stored unchanged in `assets/audio/iron_tide_steel_horizon.ogg`. Godot's native Vorbis looping is enabled at offset zero. The prior `assets/theme.wav` is retained only as an unused legacy asset.
- The `Soundtrack` autoload owns one `IronMusic` player for the entire game. Main menu, campaign, survival, Classic openings and drills, training, objective drills, and projectile range all use the same stream. Instead of overlapping two identical tracks, menu/battle transitions ramp its gain from −16 to −9 dB or back without seeking. Replay stops and restarts that one transport at the beginning; leaving battle stops the battle-owned ambience and effects and returns music ownership to the menu.
- MUSIC adjusts the `IronMusic` bus independently; MUTE ALL mutes music and effects, and pauses the music transport without resetting the saved slider levels. Sonar cues retain a brief music-emphasis reduction; the effects preview does not duck the soundtrack. Battery Saver retains music and sea/weather ambience while skipping the additional engine layer.
- Battle Pause/Resume preserves playback positions. Application focus loss, application suspension and SceneTree pause independently suspend audio; the game resumes when all suspension reasons clear, except an intentionally paused battle stays paused. Audio loops and effects respect these transitions.
- `tests/soundtrack.gd` exercises the imported asset, native loop wrap, music-bus controls, sonar emphasis, pause positions, application notifications, replay/return, all battle launch paths and low-power behavior. CI runs every suite with fresh user:// data, independently of other tests. Headless verifies transport state and timing, not the subjective quality of the audible loop seam or Android device-specific interruption behavior.

### 3.2.0 — 한국어 / Korean language support

- Korean is selected automatically on Korean-locale devices; other locales default to English. Open **More → Settings → 한국어 / ENGLISH** to change language immediately. The choice is stored in the existing campaign config (`settings/language`), independently of progress.
- The bilingual display catalog covers the command deck, fleet and officer management, missions, battle HUD, all practice modes, dynamic orders and timers, briefings, advice, results, and save backup. English source keys and gameplay identifiers remain stable. The on-screen officer dialogue is localized and text-only.
- Bundled Noto Sans CJK KR UI subset (SIL OFL 1.1) provides every modern Hangul syllable plus Korean jamo, Latin and interface symbols. The project's default theme and custom canvas labels use the bundled font with system fallback enabled.
- Korean touch checks at both phone viewport sizes and a dedicated localization regression verify catalog parity, format placeholders, glyph coverage, language switching and saved preference. Run `godot --headless --path . --script tests/localization.gd` or `godot --headless --path . --script tests/touch.gd -- --small --finger --ko`.

### v3.3.0 — Real-phone touch and device polish (휴대폰 조작 개선)

- Android Back is routed through open battle overlays before opening the paused battle menu; menu Back returns to the previous screen. The command deck asks before exiting (게임을 종료할까요? in Korean). Desktop Escape follows the same route.
- Battles request screen keep-awake, including intentional pauses, and release it on backgrounding, debrief or leaving the battle. Menu and battle controls fit the device's safe display rectangle, accounting for screen scaling and letterboxing. Resize and foreground events refresh the fit.
- Campaign writes are atomic. Android pause/focus loss, manual battle pause and confirmed exit save immediately; active battles also checkpoint every 15 seconds. Relaunch restores the last saved live battle in a paused state, including production queues, ship state, projectile references, objective progress and combat RNG. Explicitly leaving or finishing a match clears the checkpoint. A sudden kill before the next checkpoint can still lose recent unsaved seconds.
- Settings → Haptics / Reduced Effects (진동 / 효과 줄이기) persist with the campaign. Deployment, strong impacts and results request short, rate-limited vibration. Major explosions and harbor hits add brief shake and impact flash; significant hits display damage numbers and visible weapons add muzzle flashes. Extra visuals are bounded (18 numbers, 14 flashes, 24 muzzle flashes, 5 design-pixel shake amplitude). Battery Saver disables these new effects and vibration without changing saved preferences.
- `tests/device_polish.gd` covers Back routing, screen-awake ownership, safe-area transforms, settings, atomic save and cold battle restoration, capped feedback and a seeded match comparison across all three effect modes. The CI also runs both Korean and English touch checks at wide and small resolutions.
- Native gesture delivery, actual cutout/gesture-bar geometry, tactile feedback and Android process lifecycle still need a Galaxy hardware check. The debug and preview builds use a CI-generated signing key; a stable signing key is required for seamless upgrades over a previously installed build.

### v3.4.0 — Intuitive Harbor controls (기지 강화·방어 조작 개선)

- Replaces the old cycling page button with two clearly selected, persistent tabs: **Base upgrades / 기지 강화** and **Defenses & turret / 방어·터렛**. Tap either tab directly; tapping the active tab keeps it selected. Artillery aim is available only on the defenses tab.
- Tap the friendly harbor building to open its upgrades, or its gun/defense area to open defenses and briefly highlight the Harbor battery / 항구 포탑 card when another battery can be built. The Base upgrade card is highlighted when tapping the building and it can still be upgraded. Friendly ship inspection has priority. An outlined gold/teal selection bracket indicates an open Harbor dock.
- Each card has a distinct icon, localized name, level/count, next cost and READY / SHORT / STAGE / MAX / PAUSED status as appropriate. The Harbor battery identifies its cap and Base level. Unavailable cards remain tappable: the reason is displayed for 2.4 real seconds, the card is briefly outlined and the existing rate-limited haptic system is used when enabled. Reduced Effects and Battery Saver use static feedback instead of animated pulses.
- Back (including Esc) closes overlays and inspectors first, then Defenses → Base upgrades → Fleet → pause menu. The Tab key changes Harbor pages; 1–6 act on the selected page. Tutorial Harbor remains a single Income card. Safe-area fit and active battle checkpoints are preserved.
- `tests/harbor_controls.gd` exercises both languages, direct world taps, real GUI taps, card dimensions, keyboard/Back routing, rejection reasons, purchase prices, selection and checkpoint restoration. Existing wide/small English/Korean finger tests audit both tabs. Only UI/feedback changed; no weapon, economy, progression or combat balance changes.

### v3.5.0: Mystic horizons and silent fleet demonstration
- A cached, shader-free navy/emerald/violet atmosphere adds subtle aurora curtains, rays, drifting cloud lines, distant lights and sea reflections over the existing background art. Fog, storm, daytime and night/dawn keep their original weather and water layers; the combat lane and HUD are protected from bright accents.
- The command deck's panoramic window plays an original, silent, seeded AI fleet skirmish: surface ships, occasional submarines, curved shell trajectories, torpedoes, muzzle flashes, hits, misses, spray, smoke and sinking. It fades into a new round on a side clearing or a 28–33 second timeout. The officer portrait and three primary touch targets retain their positions.
- The skirmish is a separate presentation-only Control (no real battle instance, save/progression, soundtrack, vibration, or checkpoint calls). It stops and frees when leaving the command deck or starting a real battle, and pauses on app suspension. Saver/reduced effects use 15 Hz demo updates and halved FX budgets; Saver uses 30 Hz backdrop animation with 15 instead of 40 decorative marks, and reduced effects uses a static sky without shimmer or motes.
- CI runs `tests/menu_demo.gd` alongside the existing bilingual wide/small finger-touch and gameplay regression suites. Physical Galaxy frame pacing, readability and installation still need on-device verification.
