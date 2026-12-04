#!/bin/bash
set -e

DIR="/Volumes/320GB/Documents/Projects/ipad-native-apps"
SDK="/Users/yagobentes/theos/sdks/iPhoneOS10.3.sdk"
CC="DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun clang"

cd "$DIR"

rm -rf build dist
mkdir -p build dist

echo "=== Compiling Shared/ServerAPI.m ==="
eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 \
  -I"$DIR/Shared" -c "$DIR/Shared/ServerAPI.m" -o "$DIR/build/ServerAPI.o"

build_and_install() {
  local NAME="$1"
  local BUNDLE_ID="$2"
  local SRC_DIR="$DIR/Apps/$NAME"
  local FRAMEWORKS="$3"

  echo "=== Building $NAME ($BUNDLE_ID) ==="
  mkdir -p "$DIR/build/$NAME"
  for f in "$SRC_DIR"/*.m; do
    local base
    base="$(basename "$f" .m)"
    eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 \
      -I"$DIR/Shared" -c "$f" -o "$DIR/build/$NAME/${base}.o"
  done

  local STAGE="$DIR/dist/${NAME}_stage"
  local APP_DIR="$STAGE/Payload/${NAME}.app"
  rm -rf "$STAGE" "$DIR/dist/${NAME}.ipa"
  mkdir -p "$APP_DIR"

  eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Wl,-ld_classic -O2 \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework CFNetwork $FRAMEWORKS \
    "$DIR/build/ServerAPI.o" "$DIR/build/$NAME/"*.o -o "$APP_DIR/$NAME"

  cp "$DIR/Icons/$NAME/"*.png "$APP_DIR/"

  cat > "$STAGE/Entitlements.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>application-identifier</key>
    <string>${BUNDLE_ID}</string>
</dict>
</plist>
EOF

  cat > "${APP_DIR}/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>pt-BR</string>
    <key>CFBundleExecutable</key>
    <string>${NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleIconFiles</key>
    <array>
        <string>Icon-76.png</string>
        <string>Icon-76@2x.png</string>
        <string>Icon-60@2x.png</string>
    </array>
    <key>LSRequiresIPhoneOS</key>
    <true/>
    <key>MinimumOSVersion</key>
    <string>8.0</string>
    <key>UIDeviceFamily</key>
    <array>
        <integer>1</integer>
        <integer>2</integer>
    </array>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
    <key>UISupportedInterfaceOrientations~ipad</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationPortraitUpsideDown</string>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
</dict>
</plist>
EOF

  ldid "-S$STAGE/Entitlements.plist" "$APP_DIR/$NAME"
  (cd "$STAGE" && zip -qr "../${NAME}.ipa" Payload)
  echo "Installing ${NAME}.ipa on iPad..."
  ideviceinstaller install "$DIR/dist/${NAME}.ipa"
}

build_and_install "Hestia"     "com.yagobentes.Hestia"     ""
build_and_install "Minerva"    "com.yagobentes.Minerva"    ""
build_and_install "Ares"       "com.yagobentes.Ares"       "-framework AVFoundation"
build_and_install "CineVault"     "com.yagobentes.CineVault"     ""
build_and_install "MrScrapper"    "com.yagobentes.MrScrapper"    "-framework MediaPlayer"
build_and_install "ServerMonitor" "com.yagobentes.ServerMonitor" ""
build_and_install "Dioniso"       "com.yagobentes.Dioniso"       "-framework MediaPlayer -framework AVFoundation"

echo "=== Apps instalados no iPad ==="
ideviceinstaller list
