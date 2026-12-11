# Android signing

`afterhours-debug.keystore` is a **debug-only** key (decision D-23). It is committed on purpose so every CI
build is signed with the same key, which means a new APK installs over the old one without uninstalling.

- Store password / key password: `android` · alias: `androiddebugkey`
- It can **never** be used to publish on Google Play.
- The real **release** key (OPS-003, Stage 2) is created separately and lives **only** in GitHub encrypted
  secrets. It must never be committed. `.gitignore` blocks every other `*.keystore` file.

# Our Android plugin (D-1208)

`plugins/afterhours_phone/` is the Java source of **AfterhoursPhone**, a tiny Godot Android plugin (today: the
date check-in reminder that shows while the app is closed, DATE-012).

- Build it: `tools/android/build_plugin.sh` → `addons/afterhours_phone/bin/afterhours-phone.aar` (not committed).
  It needs a JDK and an `android.jar` (CI: `$ANDROID_HOME`; elsewhere `ANDROID_JAR=...`, e.g. Robolectric's
  `android-all` jar from Maven Central). No Android Studio.
- `addons/afterhours_phone` adds the AAR to **gradle** exports only (the release AAB). The debug APK has no plugin.
- The game talks to it through `game/social/phone_reminders.gd` (singleton `AfterhoursPhone`); without it the game
  just keeps the in-app card.
