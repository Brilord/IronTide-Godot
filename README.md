# Iron Tide — Fleet Command v0.3

An independent Godot 4 naval strategy game inspired by Black Navy War 2. Not an official port or decompilation. Original ActionScript, balance data and assets were not available.

**GitHub transfer status:** All Godot source and scene files are present. The 29 image assets are not yet committed. Copy the entire assets/ folder from IronTide_Godot4_v03.zip to the root of this repository before running. Without those assets, the campaign scene cannot load.

## Run
- Open project.godot in Godot 4.3+ and press F5.
- Play Campaign → difficulty → stage → briefing → Start Battle.
- Android: use the Godot editor, or export using configured Android SDK/JDK and Godot export templates. Landscape, compatibility renderer, offline. No APK included.

## v0.3
- 30 named stages, 3 difficulty tracks, independent unlocks and star ratings.
- Five rotating enemy fleet profiles and varied flagship classes. Stage differences are procedural, not hand-built maps.
- Four adult anime naval commanders: Rin (damage buff), Luna (resources), Akane (repair), Elise (production buff). Unlock at stages 1, 4, 9 and 16 respectively. Skills have 45-second cooldowns.
- Saves in user://campaign_v03.cfg, with migration from v0.2 normal-mode progress.
- Tap units to queue production, upgrade economy, build artillery, scroll and use commander skills. Win by sinking the flagship before destroying the base.

## Verification
Godot and Android SDK runtime testing and APK compilation remain unverified. Original game stats and layouts are approximated. No original game assets are included.
