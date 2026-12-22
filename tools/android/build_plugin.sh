#!/usr/bin/env bash
# Builds the AfterhoursPhone Android plugin (DATE-012, D-1208; Google sign-in D-1277) into
# addons/afterhours_phone/bin/afterhours-phone.aar, which the release export picks up (gradle build only).
# No Android Gradle Plugin needed: an AAR for plain Java code is a zip of AndroidManifest.xml + classes.jar + R.txt.
#
# Needs: a JDK (javac, jar) and an android.jar to compile against:
#   - CI: the newest $ANDROID_HOME/platforms/android-*/android.jar (GitHub runners have it).
#   - Anywhere else: ANDROID_JAR=/path/to/android.jar (e.g. Robolectric's android-all jar from Maven Central).
# The Godot library is downloaded once from Maven Central (same version as tools/ci/godot-version.env) into
# $GODOT_LIB_CACHE (default ~/.godot-ci) and used only for compiling; it is not packed into the AAR.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/ci/godot-version.env

SRC=tools/android/plugins/afterhours_phone
OUT=addons/afterhours_phone/bin/afterhours-phone.aar
CACHE="${GODOT_LIB_CACHE:-$HOME/.godot-ci}"

if [ -z "${ANDROID_JAR:-}" ]; then
  ANDROID_JAR=$(ls -d "${ANDROID_HOME:-/nonexistent}"/platforms/android-*/android.jar 2>/dev/null | sort -V | tail -1 || true)
fi
if [ -z "${ANDROID_JAR:-}" ] || [ ! -s "$ANDROID_JAR" ]; then
  echo "No android.jar found (set ANDROID_HOME or ANDROID_JAR)." >&2
  exit 1
fi

# Maven Central sometimes rate-limits shared CI machines (HTTP 429). Google runs an official mirror of it, so a
# Maven Central download that fails is tried there too.
MIRROR="https://maven-central.storage-download.googleapis.com/maven2/"
fetch() {   # URL OUT
  curl -fsSL --retry 3 --retry-delay 5 -o "$2" "$1" && return 0
  if [[ "$1" == https://repo1.maven.org/maven2/* ]]; then
    echo "Maven Central refused $(basename "$1"); trying Google's mirror." >&2
    curl -fsSL --retry 3 --retry-delay 5 -o "$2" "$MIRROR${1#https://repo1.maven.org/maven2/}" && return 0
  fi
  return 1
}

GODOT_CLASSES="$CACHE/godot-lib-$GODOT_VERSION/classes.jar"
if [ ! -s "$GODOT_CLASSES" ]; then
  mkdir -p "$(dirname "$GODOT_CLASSES")"
  AAR_URL="https://repo1.maven.org/maven2/org/godotengine/godot/$GODOT_VERSION.$GODOT_STATUS/godot-$GODOT_VERSION.$GODOT_STATUS.aar"
  fetch "$AAR_URL" "$CACHE/godot-lib.aar"
  unzip -o -q "$CACHE/godot-lib.aar" classes.jar -d "$(dirname "$GODOT_CLASSES")"
  rm -f "$CACHE/godot-lib.aar"
fi

# Compile-only libraries for AfterhoursGoogleSignIn (D-1277). The app gets the real ones from gradle at export time
# (addons/afterhours_phone/export_plugin.gd, DEPENDENCIES; keep the versions the same). Google's Maven isn't on
# every network: PLUGIN_LIBS=/path/a.jar:/path/b.jar skips the download (local checks against stubs).
LIBS=(
  "https://maven.google.com/androidx/credentials/credentials/1.3.0/credentials-1.3.0.aar"
  "https://maven.google.com/com/google/android/libraries/identity/googleid/googleid/1.1.1/googleid-1.1.1.aar"
  "https://repo1.maven.org/maven2/org/jetbrains/kotlin/kotlin-stdlib/1.9.24/kotlin-stdlib-1.9.24.jar"
  # AfterhoursPush (D-1279): Firebase Messaging and the classes its API uses.
  "https://maven.google.com/com/google/firebase/firebase-messaging/24.1.0/firebase-messaging-24.1.0.aar"
  "https://maven.google.com/com/google/firebase/firebase-common/21.0.0/firebase-common-21.0.0.aar"
  "https://maven.google.com/com/google/android/gms/play-services-tasks/18.2.0/play-services-tasks-18.2.0.aar"
  "https://maven.google.com/com/google/android/gms/play-services-basement/18.4.0/play-services-basement-18.4.0.aar"
)
if [ -z "${PLUGIN_LIBS:-}" ]; then
  PLUGIN_LIBS=""
  mkdir -p "$CACHE/plugin-libs"
  for url in "${LIBS[@]}"; do
    name=$(basename "$url")
    jar="$CACHE/plugin-libs/${name%.*}.jar"
    if [ ! -s "$jar" ]; then
      fetch "$url" "$CACHE/plugin-libs/$name.dl"
      if [[ "$name" == *.aar ]]; then
        unzip -p "$CACHE/plugin-libs/$name.dl" classes.jar > "$jar"
        rm -f "$CACHE/plugin-libs/$name.dl"
      else
        mv "$CACHE/plugin-libs/$name.dl" "$jar"
      fi
    fi
    PLUGIN_LIBS="$PLUGIN_LIBS:$jar"
  done
  PLUGIN_LIBS="${PLUGIN_LIBS#:}"
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/classes" "$WORK/aar"
# Java 11 bytecode: works with every Android Gradle Plugin version Godot 4.x templates use.
if ! javac -nowarn -Xlint:-options --release 11 -d "$WORK/classes" \
    -cp "$ANDROID_JAR:$GODOT_CLASSES:$PLUGIN_LIBS" $(find "$SRC/src" -name '*.java' | sort) > "$WORK/javac.log" 2>&1; then
  grep -v "^Picked up" "$WORK/javac.log" >&2
  echo "The Android plugin did not compile." >&2
  exit 1
fi
for c in AfterhoursPhone AfterhoursFace AfterhoursGoogleSignIn AfterhoursPush ReminderReceiver; do
  test -s "$WORK/classes/com/afterhours/phone/$c.class"
done
(cd "$WORK/classes" && jar cf "$WORK/aar/classes.jar" .)
cp "$SRC/AndroidManifest.xml" "$WORK/aar/AndroidManifest.xml"
: > "$WORK/aar/R.txt"
mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
(cd "$WORK/aar" && jar cfM "$OLDPWD/$OUT" AndroidManifest.xml classes.jar R.txt)
echo "Built $OUT ($(wc -c < "$OUT") bytes)"
