#!/usr/bin/env bash
#
# Builds FsServerMon.apk using a Dockerized-build.
set -eu

# Run from repo root.
cd "$(dirname "${BASH_SOURCE[0]}")"

# Spinup the Docker container if we're not already inside it.
if [ -z "${DOCKER:-}" ]; then
    # Container state is persisted in `.container`, with the home dir set to `.container/home`.
    mkdir -p .container/home
    docker build -t fsservermon-build:latest
    docker run --rm -it \
        --user "$(id -u):$(id -g)" \
        -v "$PWD":/FsServerMon \
        -e HOME=/FsServerMon/.container/home \
        fsservermon-build-Build:latest
fi

# ------------------------ APK Compilation ------------------------

JAR=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
DX=$(command -v dalvik-exchange || command -v dx)

# Clean build.
rm -rf build && mkdir -p build/classes

# Compile Java source (Java 8 is required by dalvik-exchange).
javac -Xlint:-options --release 8 -cp "$JAR" -d build/classes app/src/com/adam/fsservermon/*.java
"$DX" --dex --min-sdk-version=21 --output=build/classes.dex build/classes

# Embed manifest.
aapt package -f -M app/AndroidManifest.xml -S app/res -I "$JAR" -F build/raw.apk
(cd build && aapt add raw.apk classes.dex >/dev/null)

# Package alignment.
zipalign -f 4 build/raw.apk build/aligned.apk

# Package signing.
[ -f build/debug.keystore ] || keytool -genkeypair -keystore build/debug.keystore -storepass android \
    -keypass android -alias key -keyalg RSA -validity 10000 -dname CN=FsServerMon
apksigner sign --ks build/debug.keystore --ks-pass pass:android --out build/FsServerMon.apk build/aligned.apk
apksigner verify build/FsServerMon.apk && echo "Built build/FsServerMon.apk"
