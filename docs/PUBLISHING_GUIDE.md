# Step-by-Step Publishing Guide — Demonfall: Last Bastion

## Step 1 — Test the Debug APK on a Real Android Device
1. Transfer or install `build/demonfall-debug.apk` over USB:
   ```bash
   adb install -r build/demonfall-debug.apk
   ```
2. Play through Level 1 Tutorial, build/upgrade/sell all tower types, cast abilities, pause/resume, press the Android Back button, kill & relaunch the app to confirm save persistence.
3. Confirm smooth FPS on a mid-range/low-end phone (toggle *Settings → Battery Saver* if needed).

## Step 2 — Choose Your Final Package ID
Before uploading to Google Play for the **first** time (package IDs are permanent once uploaded!), update `package/unique_name="com.yourstudio.demonfall"` in `export_presets.cfg` to your real domain (e.g., `com.mystudiogames.demonfall`).

## Step 3 — Generate Your Private Upload Keystore
Run locally on your own machine (**never commit to Git!**):
```bash
keytool -genkeypair -v \
  -keystore ~/keys/demonfall-upload.jks \
  -alias demonfall-upload \
  -keyalg RSA -keysize 2048 -validity 10000
```
Back up the `.jks` file and passwords in a secure password manager.

## Step 4 — Export a Signed Release AAB (`targetSdkVersion 36`)
### Option A: Local Godot 4.7.2 Editor
1. Install **OpenJDK 17** and Android SDK `platforms;android-36`, `build-tools;36.1.0`.
2. In Godot: *Project → Install Android Build Template…*
3. *Project → Export → Android Release AAB* → enter your keystore path, alias, and password in **Keystore → Release**.
4. Uncheck *Export With Debug* and export `build/demonfall-release.aab`.

### Option B: GitHub Actions (`android-release.yml`)
Add 3 repository Secrets in GitHub (*Settings → Secrets and variables → Actions*):
- `ANDROID_KEYSTORE_BASE64`: output of `base64 -w0 ~/keys/demonfall-upload.jks`
- `ANDROID_KEYSTORE_USER`: `demonfall-upload`
- `ANDROID_KEYSTORE_PASSWORD`: your keystore password

Then run *Actions → Android Build & Release → Run workflow* with `build_release = true`.

## Step 5 — Google Play Console Setup & Upload
1. Create a Google Play Developer account (requires identity verification and one-time fee).
2. *Create App* → Name: **Demonfall: Last Bastion**, Type: **Game**, Free/Paid: **Free**.
3. Enable **Play App Signing** (recommended) and upload `demonfall-release.aab` to the **Internal testing** track first.
4. Fill in all Store Listing, Graphic Assets, Privacy Policy URL, App Content (Data Safety, IARC Content Rating, Target Audience, Ads declaration).
5. For **personal** developer accounts created after Nov 2023, run a **Closed testing** track with the required number of opted-in testers (currently 12+ testers for 14 continuous days — verify current Play Console requirement inside your dashboard) before applying for Production access.
6. Only submit to **Production** review once testing passes cleanly. Note: the game is **not** published until Google Play approves and releases it.

## Step 6 — Optional Monetization Wiring (Post-Approval)
`src/autoload/MonetizationManager.gd` is intentionally disabled (`MONETIZATION_ENABLED = false`). When ready with real credentials:
1. Install compatible Godot 4.7 plugins (`poing-godot-admob` / `GodotGooglePlayBilling`).
2. Add AdMob App ID in manifest & `INTERNET`/`ACCESS_NETWORK_STATE` permissions.
3. Update Privacy Policy URL, Data Safety, and Play Console "Contains Ads" declaration.
4. Test strictly with **Google official test Ad Unit IDs** first (never tap live ads on dev devices).
