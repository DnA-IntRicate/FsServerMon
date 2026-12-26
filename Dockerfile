# This docker container is used to build the Android TV app.
FROM ubuntu:26.04

# Set the working directory.
WORKDIR /FsServerMon

# Install required packages to compile Java for Android, build and sign the APK.
RUN apt-get update && apt-get install -y --no-install-recommends \
    default-jdk-headless adb aapt apksigner zipalign dalvik-exchange android-sdk-platform-23 \
    && rm -rf /var/lib/apt/lists/*

# Flag used by `build.sh`.
ENV DOCKER=yes

# Invoke `build.sh` on container startup.
ENTRYPOINT [ "/FsServerMon/build.sh" ]
