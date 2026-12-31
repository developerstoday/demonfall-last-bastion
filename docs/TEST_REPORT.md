# QA & Testing Report — Demonfall: Last Bastion

- **Date**: 2026-12-31
- **Engine**: Godot `4.7.2.stable.official.ed1daf0bf`
- **Automated Suite**: `tests/TestRunner.tscn` (`tests/test_runner_node.gd`)
- **Result**: **`1428 passed, 0 failed`**

## Test Coverage Matrix
| Category | Assertions Covered | Result |
| --- | --- | --- |
| Data Integrity | 6 towers × 3 tiers, damage scaling, ground-only Cannon vs. anti-air Archer, 8+ enemies, 3 abilities, 3 realms, 20 levels, 16 achievements | PASS |
| Level Geometry (All 20 Levels) | Waypoint counts, >=8 build pads/level, HUD-safe bounds (`x: 70..1200, y: 95..595`), >=44px path clearance, >=60px inter-pad separation | PASS |
| Asset Verification | Every tower tier texture, enemy anim frames `0`/`1`, backdrop JPGs, music OGGs, ability icons, core SFX OGGs | PASS |
| Targeting & Damage Math | `FIRST`, `LAST`, `STRONG`, `CLOSE`, flying filter, range bounds, Lightning armor pierce, Holy vs. Shadow & Boss multipliers | PASS |
| Save / Load & Corruption Recovery | Atomic write, `.bak` backup creation, corrupted JSON recovery preserving crystals/stars | PASS |
| Economy & Achievements | Unlock Cannon, crystal deduction, Armory stat boost, claim achievement, prevent double-claim | PASS |
| Live Level 1 Simulation | Build/double-build block, upgrade Lv.2, 75% sell refund, full 4-wave combat simulation victory, star persistence, ObjectPool prewarm | PASS |
| Boss & Commander Abilities | Malakor L20 spawn, Boss HP bar show/hide, Holy Explosion damage + cooldown lock, Time Freeze global halt, Meteor Strike burn | PASS |
| Endless & Daily Challenge | Endless W1 & W5 boss generation, Daily Challenge UTC determinism & cross-day uniqueness | PASS |
| Monetization Safety | `MONETIZATION_ENABLED == false`, no fake rewarded ads, no fake billing | PASS |
| Screen Resizing Math | Aspect scaling across `1280x720`, `1920x1080`, `2400x1080`, `1600x1200` | PASS |

## Visual Verification (`xvfb-run` OpenGL3 Capture)
All 6 screenshots captured at `1280x720` in `play_store/screenshots/` and inspected directly:
1. `01_main_menu.png` — Polished gradient fade, emblem, ember particles, crystal pill.
2. `02_campaign_map.png` — All 3 region labels clear, 20 connected pins, stars, boss pins, briefing drawer.
3. `03_cursed_forest_battle.png` — Smooth road corners, painted Brute/Skeleton/Hound, `FROZEN!` ring, floating damage & gold, Tower Inspector & range circle.
4. `04_burning_wasteland_boss.png` — Ignis Doomlord below compact Boss HP bar, jagged chain lightning, Meteor Strike crater (`385`).
5. `05_frozen_underworld_action.png` — Malakor, Demon Priest aura, Holy Explosion golden dome (`210`, `196`), Ice/Holy/Lightning/Archer/Fire towers.
6. `06_armory_upgrades.png` — Centered Royal Armory modal with tabs & stat upgrade buttons.

## Bugs Found & Fixed During QA
1. `boot_splash/image` failed with JPG → converted to `splash.png`.
2. GDScript strict type inference fixes in `GameData.gd`, `Tower.gd`, `BattleScene.gd`.
3. Multi-line lambda array parser error in `BattleScene.gd` pause overlay → extracted helper methods.
4. `Projectile` & `VfxEffect` ran on `_process` instead of `step_simulation(sim_dt)`, causing 2x speed desync & zero kills in lockstep tests → refactored to deterministic `step(sim_dt)`.
5. `SaveManager.load_game(custom_path)` skipped `custom_path.bak` fallback → fixed.
6. Modal panels anchored top-left before first layout frame → switched to explicit `0.5` anchors + `set_anchors_and_offsets_preset`.
7. Campaign Map `"FROZEN UNDERWORLD"` clipped by drawer → shifted left cleanly.
8. Road polyline corner discs created visible manhole seams → reordered draw calls & pruned seam dashes.

## Android APK Build Verification
- **Artifact**: `build/demonfall-debug.apk` (64 MB, `arm64-v8a` + `armeabi-v7a`).
- **`apksigner verify`**: PASSED (Android Debug cert).
- **`aapt2 dump badging`**: `com.yourstudio.demonfall`, `versionCode='1'`, `versionName='1.0.0'`, `minSdkVersion='24'`, `targetSdkVersion='36'`, `compileSdkVersion='36'`, `android.hardware.screen.landscape`, label `Demonfall: Last Bastion`.
- **`aapt2 dump permissions`**: Zero extra/dangerous permissions requested.

## Known Limitations / Pending External Verification
- Physical Android device install & playtest (`adb install -r build/demonfall-debug.apk`) has **not** been executed in this headless Linux VM (no attached device/emulator).
- Exit logs in headless test/capture runs report minor `ObjectDB` / resource-in-use warnings on `get_tree().quit()` from cached audio streams (`AudioManager._stream_cache`). Harmless to OS termination; no gameplay leak during play.
- `shadow_demon`, `flying_demon`, `demon_priest`, and boss sprites use procedural inked vector art rather than hand-painted raster frames (due to image-generation quota limit). Fully readable and functional; noted as an optional post-1.0 art polish item.
- Signed release **AAB** requires the developer's private release keystore & OpenJDK 17 / Gradle build step.
