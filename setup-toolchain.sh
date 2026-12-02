#!/bin/bash
set -x
cd ~/toolchain
# JDK 17 (Temurin)
if [ ! -d ~/toolchain/jdk-17 ]; then
  curl -L -o jdk.tar.gz "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse" && mkdir -p jdk-17 && tar xzf jdk.tar.gz -C jdk-17 --strip-components=1 && rm jdk.tar.gz
fi
export JAVA_HOME=~/toolchain/jdk-17
export PATH=$JAVA_HOME/bin:$PATH
# Flutter stable
if [ ! -d ~/toolchain/flutter ]; then
  FL_URL=$(curl -s https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json | python3 -c "import json,sys; d=json.load(sys.stdin); h=d['current_release']['stable']; r=[x for x in d['releases'] if x['hash']==h][0]; print('https://storage.googleapis.com/flutter_infra_release/releases/'+r['archive'])")
  echo "Flutter: $FL_URL"
  curl -L -o flutter.tar.xz "$FL_URL" && tar xf flutter.tar.xz && rm flutter.tar.xz
fi
export PATH=~/toolchain/flutter/bin:$PATH
git config --global --add safe.directory ~/toolchain/flutter || true
flutter --version
# Android SDK
if [ ! -d ~/toolchain/android-sdk/cmdline-tools ]; then
  mkdir -p ~/toolchain/android-sdk/cmdline-tools
  curl -L -o cmdtools.zip "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip" && unzip -q cmdtools.zip -d ~/toolchain/android-sdk/cmdline-tools && mv ~/toolchain/android-sdk/cmdline-tools/cmdline-tools ~/toolchain/android-sdk/cmdline-tools/latest && rm cmdtools.zip
fi
export ANDROID_HOME=~/toolchain/android-sdk
yes | ~/toolchain/android-sdk/cmdline-tools/latest/bin/sdkmanager --licenses > /dev/null 2>&1
~/toolchain/android-sdk/cmdline-tools/latest/bin/sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0"
flutter config --android-sdk ~/toolchain/android-sdk
flutter doctor -v
echo "SETUP_DONE"
