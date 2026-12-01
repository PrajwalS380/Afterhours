# Android signing

`afterhours-debug.keystore` is a **debug-only** key (decision D-23). It is committed on purpose so every CI
build is signed with the same key, which means a new APK installs over the old one without uninstalling.

- Store password / key password: `android` · alias: `androiddebugkey`
- It can **never** be used to publish on Google Play.
- The real **release** key (OPS-003, Stage 2) is created separately and lives **only** in GitHub encrypted
  secrets. It must never be committed. `.gitignore` blocks every other `*.keystore` file.
