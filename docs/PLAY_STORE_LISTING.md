# Google Play Store Listing & Declarations — Demonfall: Last Bastion

## App Identity
- **App Name** (<=30 chars): `Demonfall: Last Bastion` (23 chars)
- **Package / Application ID**: `com.yourstudio.demonfall` *(replace `yourstudio` with your real reverse-domain before first Play upload!)*
- **Category**: Games → Strategy (Tower Defense)
- **Orientation**: Landscape

## Short Description (<=80 chars)
`Build 6 dark-fantasy towers, cast holy magic & defend against 20 demon waves!` (77 chars)

## Full Description
The underworld rift has torn open. As Commander of the Last Bastion, you are the final shield standing between the realm and an endless tide of demons.

Command **6 distinct defensive tower classes**, unleash devastating **commander spells**, and fortify **20 handcrafted levels** across three dark fantasy realms — **Cursed Forest**, **Burning Wasteland**, and **Frozen Underworld**.

**KEY FEATURES**
• **6 Strategic Tower Classes** — Construct Archer, Fire, Ice, Cannon, Lightning, and Holy towers. Upgrade every tower through 3 tiers in battle and boost permanent stats inside the Royal Armory.
• **Tactical Demon Counterplay** — Outsmart Imps, Skeleton Warriors, Hell Hounds, Armored Brutes, Shadow Demons, Flying Demons that bypass ground-only cannons, healing Demon Priests, and 4 colossal milestone Bosses including *Malakor, Lord of Demonfall*.
• **3 Commander Abilities** — Shatter demon packs with *Holy Explosion*, halt the battlefield with *Time Freeze*, and rain fire with *Meteor Strike*.
• **3 Game Modes** — Conquer the 20-level **Campaign**, chase high scores in **Endless Survival**, and tackle deterministic UTC-seeded **Daily Challenges** with unique modifiers.
• **Rewarding Offline Progression** — Earn **Soul Crystals** from combat, level clears, and 16 Achievements. No internet connection or purchases required to beat the game.
• **Built for Android Phones** — Crisp landscape dark-fantasy visuals, Battery Saver mode, adjustable Music & SFX volumes, and smooth performance via object pooling and GL Compatibility rendering.

Hold the wall. Defy the rift. Defend the Last Bastion!

## Graphic Assets Prepared
- **App Icon (512×512 PNG)**: `play_store/icon_512.png`
- **Feature Graphic (1024×500 RGB PNG)**: `play_store/feature_graphic_1024x500.png`
- **Phone Screenshots (1280×720 16:9 PNGs)**:
  1. `play_store/screenshots/01_main_menu.png` — *Defend the Last Bastion from the Demon Rift*
  2. `play_store/screenshots/02_campaign_map.png` — *20 Levels Across 3 Dark Fantasy Realms*
  3. `play_store/screenshots/03_cursed_forest_battle.png` — *Build, Target & Upgrade 6 Tower Classes*
  4. `play_store/screenshots/04_burning_wasteland_boss.png` — *Chain Lightning & Meteor Boss Battles*
  5. `play_store/screenshots/05_frozen_underworld_action.png` — *Confront Malakor in the Frozen Underworld*
  6. `play_store/screenshots/06_armory_upgrades.png` — *Spend Soul Crystals for Permanent Upgrades*

## Data Safety Declaration (Current Offline Build)
- **Does your app collect or share any required user data types?** → **No**
- **Is data encrypted in transit?** → N/A (no network transmission)
- **Can users request data deletion?** → Users clear all local data via *Settings → Reset Progress* or uninstalling.
- **Note**: If you later enable Google AdMob or Google Play Billing, you **must** re-answer Data Safety to declare Device/Other IDs, App Interactions, and Purchase History before shipping that update.

## Content Rating Questionnaire (IARC Guide)
- **Category**: Game
- **Violence**: Mild/Moderate fantasy cartoon violence (demons defeated with arrows, fire, ice, lightning, holy blasts; no realistic gore, blood pools, or human cruelty).
- **Fear/Horror**: Mild fantasy demon imagery (stylized horned monsters, undead skeletons).
- **Language / Sexual Content / Drugs / Gambling**: None.
- **Digital Purchases**: None in current build (`No` until Play Billing enabled).
- **User Interaction / Location Sharing**: None.
- **Expected Rating**: Everyone 10+ / PEGI 7–12 (determined officially by IARC in Play Console).

## Pre-Submission Release Checklist
- [ ] Replace `com.yourstudio.demonfall` with final unique reverse-domain package ID in `export_presets.cfg`.
- [ ] Generate private release keystore (`upload-keystore.jks`) stored safely **outside** Git.
- [ ] Install and playtest `demonfall-debug.apk` on at least one physical Android device (low/mid-range recommended).
- [ ] Verify audio, touch targets, pause/resume, Android Back button, and save persistence across app restart.
- [ ] Export signed release **AAB** (`versionCode >= 1`, `targetSdkVersion = 36`, **16 KB page aligned**).
- [ ] Host `docs/PRIVACY_POLICY.md` at a public HTTPS URL and link it in Play Console.
- [ ] Upload 512px icon, 1024×500 feature graphic, and 6 screenshots.
- [ ] Complete Data Safety, App Access (no login required), Ads (`No` while disabled), and Content Rating.
- [ ] Complete Google Play's testing track requirements before submitting for Production review.
