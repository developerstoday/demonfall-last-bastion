# Development Plan & Phase Execution Log

| Phase | Scope | Status |
| --- | --- | --- |
| **Phase 1** | GDD, Technical Architecture, Development Plan, Toolchain Check (Godot 4.7.2 + Android SDK 36) | Completed |
| **Phase 2** | Core TD Engine: `EventBus`, `TargetingSystem`, `ObjectPool`, `Enemy`, `Tower`, `Projectile`, `VfxEffect`, `LevelBuilder`, `WaveManager`, `BattleScene` | Completed |
| **Phase 3** | 20 Campaign Levels, 3 Environments, 6 Towers × 3 Tiers, 8 Demon Classes + 4 Named Bosses, Tutorial, Endless & Daily Modes | Completed |
| **Phase 4** | Original Painted Backdrops & Icons, Extracted Painted Demon Sprites, Supersampled Towers/Bosses, OFL Typography, Synthesized OGG Music & SFX, Complete Dark-Fantasy UI | Completed |
| **Phase 5** | Atomic `SaveManager` with `.bak` recovery, Royal Armory Progression, 16 Achievements, Settings, Privacy Policy, Guarded `MonetizationManager` Adapter | Completed |
| **Phase 6** | Automated QA Suite (`1428 passed, 0 failed`), Live `xvfb-run` Screenshot Audit & Visual Polish Fixes | Completed |
| **Phase 7** | Android Debug APK (`build/demonfall-debug.apk`, API 36 verified), Release AAB Preset, Play Store Listing/Graphics/Guides, GitHub Actions CI/CD, Git Repo | Completed (signed AAB & physical device test require user signing key & hardware; GitHub push awaits plugin connection) |

## Future Polish Backlog (Optional Post-1.0)
- Replace synthesized procedural audio with live-recorded dark orchestral stems if studio budget allows.
- Replace procedural boss/priest/shadow/flying sprites with additional commissioned hand-painted frames matching the Imp/Skeleton/Hell Hound/Brute style.
- Install physical device `adb` playtest telemetry for frame-time profiling on low-end (2–3 GB RAM) Snapdragon 4xx/MediaTek devices.
- Wire real `poing-godot-admob` and `GodotGooglePlayBilling` plugins only after Play Console app record, AdMob IDs, and privacy URL are active.
