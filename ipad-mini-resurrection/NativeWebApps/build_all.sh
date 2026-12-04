#!/bin/bash
set -e

DIR="/Users/yagobentes/.gemini/antigravity/scratch/ipad-mini-resurrection/NativeWebApps"
SDK="/Users/yagobentes/theos/sdks/iPhoneOS10.3.sdk"
MAC_IP="YOUR_SERVER_IP"
PROXY_HOST="${MAC_IP}:8088"
CC="DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun clang"

cd "$DIR"
rm -rf build dist
mkdir -p build dist

for f in main.m ProxyAppDelegate.m ProxyViewController.m; do
  eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 -c "$f" -o "build/${f%.m}.o"
done

eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Wl,-ld_classic -O2 \
  -framework UIKit -framework Foundation -framework CoreGraphics -framework CFNetwork \
  build/*.o -o build/ProxyAppBin

build_app() {
  local NAME="$1"
  local BUNDLE_ID="$2"
  local MODE="$3"
  local DEFAULT_URL="$4"
  local THEME="$5"

  local APP_DIR="dist/${NAME}_stage/Payload/${NAME}.app"
  rm -rf "dist/${NAME}_stage" "dist/${NAME}.ipa"
  mkdir -p "$APP_DIR"

  cp build/ProxyAppBin "$APP_DIR/$NAME"
  cp "Icons/${NAME}/"*.png "$APP_DIR/"

  cat > "dist/${NAME}_stage/Entitlements.plist" << EOF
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
    <string>en</string>
    <key>CFBundleExecutable</key>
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
    <key>UISupportedInterfaceOrientations~ipad</key>
    <array>
        <string>UIInterfaceOrientationPortrait</string>
        <string>UIInterfaceOrientationPortraitUpsideDown</string>
        <string>UIInterfaceOrientationLandscapeLeft</string>
        <string>UIInterfaceOrientationLandscapeRight</string>
    </array>
    <key>PRAppMode</key>
    <string>${MODE}</string>
    <key>PRDefaultURL</key>
    <string>${DEFAULT_URL}</string>
    <key>PRDefaultTheme</key>
    <string>${THEME}</string>
    <key>PRDefaultProxyHost</key>
    <string>${PROXY_HOST}</string>
</dict>
</plist>
EOF

  ldid "-Sdist/${NAME}_stage/Entitlements.plist" "$APP_DIR/$NAME"
  (cd "dist/${NAME}_stage" && zip -qr "../${NAME}.ipa" Payload)
  echo "Installing ${NAME}.ipa..."
  ideviceinstaller install "dist/${NAME}.ipa"
}

build_app "WebTerminal"  "com.yagobentes.WebTerminal"  "read"   ""                                "sepia"
build_app "ChromeRemote" "com.yagobentes.ChromeRemote" "visual" "https://duckduckgo.com"          "light"
build_app "WikiReader"   "com.yagobentes.WikiReader"   "read"   "https://pt.wikipedia.org"        "sepia"
build_app "HNReader"     "com.yagobentes.HNReader"     "read"   "https://news.ycombinator.com"    "sepia"

echo "=== Apps instalados no iPad ==="
ideviceinstaller list
