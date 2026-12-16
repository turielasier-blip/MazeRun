# MazeRun: Rift Survivors

A complete, asset-free 3D wave-survival game built with Godot 4. The arena, characters, enemies, weapons, pickups, lighting and interface are generated from GDScript. GLB/GLTF assets can be added later without changing the gameplay data model.

## Run the project

1. Install **Godot 4.3 or newer**.
2. Import this folder by opening `project.godot` in Godot Project Manager.
3. Press **F6** or **F5** to play.

## Controls

- **PC:** WASD or arrow keys to move; attacks are automatic; Escape pauses.
- **Android / iOS:** Landscape orientation; drag the virtual stick at the lower left to move; tap the pause button at the upper right. Menus and upgrade cards use normal touch input.

## Game loop

- Choose one of six arenas and one of 40 operatives. The first operative is unlocked; the other 39 cost persistent coins.
- Each run rolls one of ten distinct starter weapon profiles. Every operative has a signature affinity expressed through real stat trade-offs.
- Defeat approaching enemies to earn coins and XP. XP crystals magnetize toward the player; each level offers three randomized stat upgrades.
- Bosses appear on rounds divisible by five. Survive through round 50 to choose the hangar or infinite mode.
- Enemies can drop a map-wide XP magnet, screen-visible rift bomb, XP surge, gold rush or healing core. Drop rates are defined in `scripts/game_data.gd`.
- Coins and unlocked operatives persist in `user://mazerun_profile.cfg`.

## Export targets

The project uses Godot's **Compatibility** renderer and landscape layout for PC, Android and iOS. Install matching Godot export templates first, then configure the target SDKs in **Editor → Manage Export Templates** and **Project → Export**:

- **Windows / Linux / macOS:** create the corresponding desktop preset and export a runnable build.
- **Android:** install Android Studio command-line tools, platform tools and the JDK version required by your Godot release; set their paths in Editor Settings, add an Android preset, then export APK for sideloading or AAB for Play distribution.
- **iOS:** export from macOS with Xcode installed; configure the iOS preset, bundle identifier, signing team and provisioning profile in Xcode before device or App Store deployment.

Godot does not bundle platform signing credentials or mobile SDKs in the project. The source project itself is platform-neutral; the final mobile package must be exported and signed with the respective platform toolchain.

## Project map

- `Main.tscn` — entry scene.
- `scripts/game.gd` — runtime world, menus, combat, progression, HUD and save data.
- `scripts/game_data.gd` — operative archetypes, arenas, upgrade pool and balancing curves.
- `scripts/touch_stick.gd` — responsive mobile virtual joystick.

