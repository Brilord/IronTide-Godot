# Iron Tide — Naval Command v0.2

Independent, native Godot 4 recreation inspired by Black Navy War 2. This is a source project, not an APK or an official port. The original SWF was not available locally, and a download attempt failed (DNS/network restriction). No original game code or graphics are included. Exact original stats, roster, stage layouts, boss identities and special weapons have not been verified.

**Transfer status:** The GitHub repository currently contains source files only. Copy the original `assets/` folder (25 PNGs) from `IronTide_Godot4_v02.zip` into the repository root before opening the project. The generated graphics are not yet committed.

## Run
- Godot 4.3+ recommended. Import `project.godot`, then press F6/F5 (F5 runs the project).
- Android Godot editor: unzip into an accessible folder, import project.godot, run. Landscape, compatibility renderer, offline play.
- For a standalone APK, use Godot Android export templates and the Android SDK/JDK on a configured development machine. No APK or signing key is included.

## Controls
- Tap the unit buttons to pay for and queue production. Progress indicators show active production.
- Upgrade Supply line (income), Recycler (kill reward), Factory (build speed), Repairman (HP recovery), Warehouse (capacity), Base (HP and artillery slots).
- Buy artillery, toggle firing, change angle/range. Drag the battlefield or move the slider; Home/Enemy jump to each end. Pause and 1x/2x speed.
- Keyboard: 1–9,0 deploy; left/right scroll; up/down artillery angle; Space toggles artillery.
- Easy/Normal/Hard can be selected in the first four seconds or after battle; changing difficulty restarts the sector.
- Defeat the flagship, then destroy its base. Next advances the campaign; unlocked progress saves locally. A restart resets the current battle.

## What changed
- 12 generated image assets cropped from the user's previous sprite sheet; 12 mirrored/red enemy textures; brushed gray background (assets pending upload).
- 10 distinct buildable units, 3 target layers (surface, submarine, air), differing target masks, arcing projectiles, impact effects and kill rewards.
- 6 five-level upgrades, resource cap, build queue, base HP improvements, artillery slots.
- Scrollable 2600-unit battlefield, minimap, 12 progressively scaled sectors with staged unit unlocks, difficulty scaling, and a flagship gate at 20% enemy HP.

## Behavioral research (not binary analysis)
- https://vitoff.net/flash-games/black-navy-war-2-play-online/ — upgrade roles, unit counters, flagship gating, stage unlocking.
- https://simplegame.tistory.com/1596 — scrolling, artillery angle and fire controls, production queue shortcut.
- https://www.kongregate.com/en/games/njellyfish/black-navy-war-2/comments?pdis=BD-b&sort=best&srid=6997392 — community strategy notes regarding artillery, upgrades and flagship.

## Verification limitations
Godot and Android SDK are not installed here; GDScript has not been engine-compiled and gameplay has not been device-tested. `DATA`, `UNLOCK`, costs and stage scaling in `main.gd` are approximate design values for this prototype. Artillery angle changes range and arc, not a faithful reconstruction of the original manual ballistics. Sound, original boss designs, individual historical stages and original superweapons remain unimplemented.
