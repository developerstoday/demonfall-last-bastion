# Demonfall: Last Bastion

A complete, dark-medieval-fantasy **Android Tower Defense** game built with **Godot 4.7 (GDScript)**, optimized for low-end and mid-range Android devices (`gl_compatibility`, object pooling, ETC2/ASTC texture compression, target API 36 / Android 16).

## Highlights

- **6 Original Defensive Towers** (3 upgrade tiers each + permanent Royal Armory stats):
  - **Archer Tower** — Fast arrows, long range, anti-air.
  - **Fire Tower** — AoE flame bolts with burn damage over time.
  - **Ice Tower** — Chills/slows packs and freezes weaker demons.
  - **Cannon Tower** — Heavy parabolic explosive splash vs. ground swarms.
  - **Lightning Tower** — Instant armor-piercing chain arcs (hits ground & air).
  - **Holy Tower** — Radiant magic devastating against Shadow Demons and Bosses.
- **8 Demon Species + 4 Named Milestone Bosses**: Imp, Skeleton Warrior, Hell Hound, Armored Brute, Shadow Demon, Flying Demon (bypasses ground-only Cannon!), Demon Priest (healing aura), plus *Baelor the Dread* (L7), *Ignis Doomlord* (L14), *Glacius Archfiend* (L18), and *Malakor, Lord of Demonfall* (L20).
- **3 Commander Abilities**: Holy Explosion, Time Freeze, and Meteor Strike with cooldowns and screen-shake VFX.
- **3 Environments & 20 Playable Levels**: *Cursed Forest* (L1–7), *Burning Wasteland* (L8–14), and *Frozen Underworld* (L15–20), starting with an interactive Tutorial on Level 1.
- **3 Game Modes**: Campaign Mode (replayable, 1–3 stars), Endless Survival (persistent high wave/kills/score/time), and UTC-seeded Daily Challenge with modifiers.
- **Economy & Meta Progression**: Local atomic JSON save with `.bak` recovery, **Soul Crystals** currency, Royal Armory unlocks & permanent upgrades, and **16 Achievements**.
- **Original Audio & Art**: 7 looping/fanfare synthesized music tracks + 21 SFX (316 KB total OGG), custom painted backdrops & icons, and OFL-licensed Cinzel/Barlow typography.
- **Monetization Hygiene**: Optional AdMob / Play Billing adapter strictly **disabled** in development builds (`MONETIZATION_ENABLED = false`), zero fake ads or fake payments.

## Screenshots

| Main Menu | Campaign Map | Combat & Tower Upgrade |
| --- | --- | --- |
| ![Main Menu](play_store/screenshots/01_main_menu.png) | ![Campaign Map](play_store/screenshots/02_campaign_map.png) | ![Battle](play_store/screenshots/03_cursed_forest_battle.png) |

| Boss Battle | Frozen Underworld | Royal Armory |
| --- | --- | --- |
| ![Boss](play_store/screenshots/04_burning_wasteland_boss.png) | ![Underworld](play_store/screenshots/05_frozen_underworld_action.png) | ![Armory](play_store/screenshots/06_armory_upgrades.png) |

## Project Structure

```
demonfall-last-bastion/
├── project.godot              # Godot 4.7 project config (gl_compatibility, 1280x720)
├── export_presets.cfg         # Android Debug APK & Release AAB (API 36) presets
├── default_bus_layout.tres    # Master / Music / SFX audio buses
├── src/
│   ├── autoload/              # EventBus, GameData, SaveManager, AudioManager, MonetizationManager, SceneManager
│   ├── components/            # TargetingSystem, ObjectPool
│   ├── entities/              # Enemy, Tower, Projectile, VfxEffect
│   ├── levels/                # LevelBuilder, WaveManager
│   └── ui/                    # UITheme, MainMenu, CampaignMap, BattleScene, LoadingScreen, Armory, Achievements, Settings, Endless, Daily
├── assets/
│   ├── textures/              # Backgrounds, towers, enemies, projectiles, VFX, UI icons
│   ├── audio/                 # Original OGG music loops & SFX
│   ├── fonts/                 # OFL Cinzel & Barlow fonts + licenses
│   └── icons/                 # Android launcher & adaptive icons
├── tests/                     # Headless QA TestRunner.tscn & live CaptureRunner.tscn
├── tools/                     # Reproducible sprite & audio generation scripts
├── docs/                      # GDD, Architecture, Dev Plan, Test Report, Privacy Policy, Play Store & Publishing guides
├── play_store/                # 512px icon, 1024x500 feature graphic, 6 rendered screenshots
└── .github/workflows/         # CI QA checks & Android release workflow
```

## Quick Start

### Requirements
- **Godot 4.7.2-stable** (standard GDScript build)
- **Android Export Templates 4.7.2.stable** (for APK/AAB builds)
- **Android SDK** (`platform-tools`, `build-tools;35.0.0` or `36.1.0`, `platforms;android-36`) + **OpenJDK 17** (for Gradle AAB)

### Run Locally
```bash
godot --path .
```

### Run Automated QA Suite (Headless)
```bash
godot --headless --path . --import --quit
godot --headless --path . res://tests/TestRunner.tscn
```
Expected result: `=== RESULTS: 1428 passed, 0 failed ===`.

### Export Android Debug APK
```bash
mkdir -p build
godot --headless --path . --export-debug "Android Debug APK" build/demonfall-debug.apk
```
To test on an Android device via ADB:
```bash
adb install -r build/demonfall-debug.apk
```

### Signed Release AAB (Google Play)
Never commit your release keystore or passwords. See [docs/PUBLISHING_GUIDE.md](docs/PUBLISHING_GUIDE.md) and `.github/workflows/android-release.yml` for GitHub Secrets setup.

## Documentation

- [Game Design Document](docs/GDD.md)
- [Technical Architecture](docs/ARCHITECTURE.md)
- [Development Plan](docs/DEV_PLAN.md)
- [QA Test Report](docs/TEST_REPORT.md)
- [Play Store Listing & Declarations](docs/PLAY_STORE_LISTING.md)
- [Privacy Policy Template](docs/PRIVACY_POLICY.md)
- [Step-by-Step Publishing Guide](docs/PUBLISHING_GUIDE.md)

## Licensing & Attribution
- Fonts: **Cinzel** and **Barlow** under the SIL Open Font License 1.1 (`assets/fonts/`).
- Code, procedural sprites, and synthesized audio are original project deliverables. Replace `com.yourstudio.demonfall` and contact placeholders in `export_presets.cfg` and `docs/PRIVACY_POLICY.md` with your real studio identity before publishing.
