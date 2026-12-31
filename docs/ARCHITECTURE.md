# Technical Architecture — Demonfall: Last Bastion

## Engine & Rendering Target
- **Engine**: Godot `4.7.2-stable` (GDScript)
- **Renderer**: `gl_compatibility` (OpenGL ES 3.0 / GLES2 fallback on low-end & mid-range Android GPUs)
- **Display**: `1280x720` landscape, `canvas_items` stretch with `expand` aspect ratio for 16:9, 19.5:9, 20:9, and 4:3 tablets.
- **Texture Compression**: `ETC2 / ASTC` enabled in `project.godot`.
- **Android SDK**: `minSdk 24` (Android 7.0), `targetSdk 36` (Android 16), `compileSdk 36`, ABIs: `arm64-v8a` + `armeabi-v7a`, 16 KB page support via Godot 4.7.

## Autoload Singletons
1. `EventBus` — Decoupled signal router between battle simulation, audio, HUD, and meta systems.
2. `GameData` — Static balance tables (6 towers × 3 tiers, 8 demon classes + 4 bosses, 3 abilities, 3 environments, 20 levels, Endless & Daily generators, 16 achievements).
3. `SaveManager` — Atomic JSON write (`tmp` → backup `.bak` → rename) with automatic `.bak` recovery on parse failure and schema-merging forward compatibility.
4. `AudioManager` — Dual crossfading `Music` players + 12-voice pooled `SFX` players on separate `Music`/`SFX` buses.
5. `MonetizationManager` — Clean abstraction boundary for future AdMob & Google Play Billing plugins; **`MONETIZATION_ENABLED = false`** in development builds with zero fake ads or billing confirmations.
6. `SceneManager` — Threaded async `LoadingScreen` transitions + Android `NOTIFICATION_WM_GO_BACK_REQUEST` handler stack.

## Deterministic Battle Clock
Inside `BattleScene.step_simulation(sim_dt)`:
1. Decrement global freeze & commander ability cooldowns.
2. Advance screen shake timer.
3. Step `WaveManager` (countdowns, early-call bonus, spawn timers).
4. Step all alive `Enemy` nodes (burn DoT, slow/freeze timers, sprite animation, waypoint/flying movement, healer aura, boss specials).
5. Step all `Tower` nodes (`TargetingSystem.select_target`, recoil, instant chain lightning or pooled projectiles).
6. Step all active `Projectile` nodes (homing/parabolic flight, AoE splash, status effects).
7. Step all active `VfxEffect` nodes (rings, glows, jagged lightning arcs, floating combat text).
8. Check victory condition & refresh HUD.

Running projectiles and VFX in lockstep inside `step_simulation(sim_dt)` ensures identical behavior at `1x` speed, `2x` speed, variable Android refresh rates, and headless QA simulations.

## Object Pooling & Low-End Performance
- `ObjectPool` prewarms **28 Enemies**, **36 Projectiles**, and **40 VFX** nodes inside `BattleScene` to avoid runtime garbage collection pauses during dense waves.
- `Battery Saver` setting reduces ambient `CPUParticles2D` emitters by ~60%.
- All audio assets are compact mono OGG Vorbis (316 KB total across 28 tracks/SFX).
- Painted opaque backdrops use JPEG compression (~180–250 KB each).

## Save Schema (`user://demonfall_save.json`)
```json
{
  "version": 1,
  "soul_crystals": 50,
  "tutorial_done": false,
  "unlocked_towers": ["archer", "fire", "ice"],
  "unlocked_abilities": ["holy_explosion"],
  "unlocked_environments": ["cursed_forest"],
  "tower_upgrades": { "archer": { "damage": 0, "range": 0, "speed": 0 } },
  "level_stars": { "1": 3 },
  "level_best_time": { "1": 42.5 },
  "highest_level_cleared": 0,
  "endless": { "highest_wave": 0, "total_kills": 0, "high_score": 0, "best_time_sec": 0.0 },
  "daily": { "last_completed_date": "", "completed_count": 0, "streak": 0 },
  "stats": { "total_kills": 0, "towers_built": 0, "towers_upgraded": 0, "abilities_cast": 0, "bosses_killed": 0 },
  "achievements_claimed": [],
  "settings": { "music_volume": 0.72, "sfx_volume": 0.85, "screen_shake": true, "damage_numbers": true, "battery_saver": false },
  "ads_removed": false
}
```
