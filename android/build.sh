#!/usr/bin/env bash
# Builds out/NewYearCountdown.apk with the plain Android SDK tools (no Gradle).
# Needs: ANDROID_HOME (or ANDROID_SDK_ROOT) with a platform and build-tools installed, a JDK, zip.
set -euo pipefail
cd "$(dirname "$0")"

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Set ANDROID_HOME to your Android SDK}}"
BT="$(ls -d "$SDK"/build-tools/* | sort -V | tail -1)"
PLATFORM="$(ls -d "$SDK"/platforms/android-[0-9]* | sort -V | tail -1)"
JAR="$PLATFORM/android.jar"
echo "build-tools: $BT"; echo "platform:    $PLATFORM"

MIN_SDK=21; TARGET_SDK=34; VERSION_CODE=1; VERSION_NAME=1.0
rm -rf build ../out; mkdir -p build/classes build/dex ../out

# 1. Java -> classes -> dex
javac -source 8 -target 8 -Xlint:-options -bootclasspath "$JAR" -d build/classes $(find src -name '*.java')
"$BT/d8" --release --min-api "$MIN_SDK" --lib "$JAR" --output build/dex $(find build/classes -name '*.class')

# 2. Resources + manifest + assets -> base APK
"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -o build/base.apk -I "$JAR" --manifest AndroidManifest.xml -A assets \
  --min-sdk-version "$MIN_SDK" --target-sdk-version "$TARGET_SDK" \
  --version-code "$VERSION_CODE" --version-name "$VERSION_NAME" -0 .arsc build/res.zip

# 3. Add the code, align, sign
(cd build/dex && zip -q -j ../base.apk classes.dex)
# Android 11+ refuses a compressed resource table: store it uncompressed whatever aapt2 did
mkdir -p build/arsc && unzip -q -o build/base.apk resources.arsc -d build/arsc && (cd build/arsc && zip -q -0 ../base.apk resources.arsc)
"$BT/zipalign" -f -p 4 build/base.apk build/aligned.apk
KS="${KEYSTORE:-build/key.jks}"; KS_PASS="${KEYSTORE_PASSWORD:-nycountdown}"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass "$KS_PASS" -keypass "$KS_PASS" -alias key \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=New Year Countdown" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks "$KS" --ks-pass "pass:$KS_PASS" --key-pass "pass:$KS_PASS" \
  --out ../out/NewYearCountdown.apk build/aligned.apk

# 4. Checks: signature, alignment, uncompressed resource table, what the system will read
"$BT/apksigner" verify --verbose --min-sdk-version "$MIN_SDK" ../out/NewYearCountdown.apk
"$BT/zipalign" -c -v 4 ../out/NewYearCountdown.apk | tail -1
unzip -v ../out/NewYearCountdown.apk | grep -E 'resources.arsc|classes.dex|index.html|AndroidManifest'
unzip -v ../out/NewYearCountdown.apk | grep 'resources.arsc' | grep -q Stored || { echo 'resources.arsc must be stored uncompressed'; exit 1; }
"$BT/aapt2" dump badging ../out/NewYearCountdown.apk | grep -E "^package|sdkVersion|launchable|leanback|application-label:|uses-feature|banner|supports-screens" || true
ls -la ../out/NewYearCountdown.apk
