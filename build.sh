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
    docker build -t fsservermon-build:latest .
    docker run --rm -it \
        --user "$(id -u):$(id -g)" \
        -v "$PWD":/FsServerMon \
        -e HOME=/FsServerMon/.container/home \
        fsservermon-build:latest

    # This script is the container's entry point, must exit here to
    # prevent the script from being run twice.
    exit 0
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
(cd build && aapt add raw.apk classes.dex)

# Package alignment.
zipalign -f 4 build/raw.apk build/aligned.apk

# Package signing.
KS=.container/debug.keystore
mkdir -p .container
[ -f "$KS" ] || keytool -genkeypair -keystore "$KS" -storepass android \
    -keypass android -alias key -keyalg RSA -validity 10000 -dname CN=FsServerMon
apksigner sign --ks "$KS" --ks-pass pass:android --out build/FsServerMon.apk build/aligned.apk
apksigner verify build/FsServerMon.apk && echo "Built build/FsServerMon.apk"
