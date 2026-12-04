#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
NATIVE_DIR="$REPO_DIR/ipad-native-apps"
SDK="${IOS_SDK:-/Users/yagobentes/theos/sdks/iPhoneOS10.3.sdk}"
CC="DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun clang"

if [ -f "$REPO_DIR/.env" ]; then
  set -a; source "$REPO_DIR/.env"; set +a
elif [ -f "$REPO_DIR/.env.example" ]; then
  set -a; source "$REPO_DIR/.env.example"; set +a
fi
SERVER_HOST="${SERVER_HOST:-127.0.0.1}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${CYAN}${BOLD}"
echo "======================================================"
echo "   🧙‍♂️ Wizard de Instalação — apps-ipad-mini"
echo "======================================================"
echo -e "${NC}"

# 1. Verificar ferramentas
for tool in idevice_id ideviceinfo ideviceinstaller ldid zip; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo -e "${RED}Erro: '$tool' não encontrado no PATH.${NC}"
    echo "Instale via Homebrew: brew install libimobiledevice ideviceinstaller ldid"
    exit 1
  fi
done

if [ ! -d "$SDK" ]; then
  echo -e "${YELLOW}Aviso: SDK iPhoneOS não encontrado em $SDK.${NC}"
  echo "Defina IOS_SDK=/caminho/para/iPhoneOS10.3.sdk antes de compilar."
fi

# 2. Detectar dispositivo na USB
UDID=$(idevice_id -l | head -n 1 || true)
if [ -z "$UDID" ]; then
  echo -e "${RED}Nenhum dispositivo iOS/iPadOS detectado na USB.${NC}"
  echo "1. Conecte o iPad ou iPod via cabo USB."
  echo "2. Desbloqueie a tela e toque em 'Confiar neste computador'."
  exit 1
fi

INFO=$(ideviceinfo -u "$UDID" 2>/dev/null || true)
if [ -z "$INFO" ]; then
  echo -e "${RED}Não foi possível ler informações do dispositivo ($UDID).${NC}"
  echo "Desbloqueie o dispositivo e aceite o pareamento ('Confiar')."
  exit 1
fi

DEV_NAME=$(echo "$INFO" | awk -F': ' '/^DeviceName:/{print $2}')
PROD_TYPE=$(echo "$INFO" | awk -F': ' '/^ProductType:/{print $2}')
IOS_VER=$(echo "$INFO" | awk -F': ' '/^ProductVersion:/{print $2}')
CPU_ARCH=$(echo "$INFO" | awk -F': ' '/^CPUArchitecture:/{print $2}')
MAJOR_VER=$(echo "$IOS_VER" | cut -d. -f1)

echo -e "${BOLD}Dispositivo detectado:${NC}"
echo "  Nome:         $DEV_NAME"
echo "  Modelo:       $PROD_TYPE"
echo "  iOS:          $IOS_VER"
echo "  Arquitetura:  ${CPU_ARCH:-desconhecida}"
echo "  UDID:         $UDID"
echo ""

# 3. Verificar compatibilidade
COMPAT_MODE="unknown"
if [[ "$PROD_TYPE" == iPod2,* ]] || [ "${MAJOR_VER:-0}" -lt 8 ]; then
  COMPAT_MODE="legacy_armv6"
  echo -e "${YELLOW}Compatibilidade: Dispositivo legado (iOS $IOS_VER / armv6).${NC}"
  echo -e "  ${GREEN}✔ Compatível:${NC} ipod-touch-2g-mars (iOS 4.2.1)"
  echo -e "  ${RED}✘ Incompatível:${NC} ipad-native-apps (exige iOS 8.4+ / armv7)"
else
  COMPAT_MODE="ios8_armv7"
  echo -e "${GREEN}Compatibilidade: Totalmente compatível (iOS $IOS_VER >= 8.0 / armv7).${NC}"
  echo -e "  ${GREEN}✔ Compatível:${NC} Hestia, Minerva, Ares, CineVault, MrScrapper, ServerMonitor, Dioniso, PocketReader"
  echo -e "  ${YELLOW}ℹ Nota:${NC} ipod-touch-2g-mars é específico para iPod touch 2G (armv6)."
fi
echo ""

if [ "${1:-}" = "--check" ]; then
  exit 0
fi

install_native_app() {
  local NAME="$1"
  local BUNDLE_ID="$2"
  local FRAMEWORKS="$3"

  echo -e "${CYAN}==> Compilando e instalando $NAME ($BUNDLE_ID)...${NC}"
  mkdir -p "$NATIVE_DIR/build/$NAME" "$NATIVE_DIR/dist"
  eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 \
    -I"$NATIVE_DIR/Shared" -c "$NATIVE_DIR/Shared/ServerAPI.m" -o "$NATIVE_DIR/build/ServerAPI.o"

  for f in "$NATIVE_DIR/Apps/$NAME"/*.m; do
    local base
    base="$(basename "$f" .m)"
    eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 \
      -DSERVER_HOST="\\\"${SERVER_HOST}\\\"" \
      -I"$NATIVE_DIR/Shared" -c "$f" -o "$NATIVE_DIR/build/$NAME/${base}.o"
  done

  local STAGE="$NATIVE_DIR/dist/${NAME}_stage"
  local APP_DIR="$STAGE/Payload/${NAME}.app"
  rm -rf "$STAGE" "$NATIVE_DIR/dist/${NAME}.ipa"
  mkdir -p "$APP_DIR"

  eval $CC -arch armv7 -isysroot "$SDK" -miphoneos-version-min=8.4 -Wl,-ld_classic -O2 \
    -framework UIKit -framework Foundation -framework CoreGraphics -framework CFNetwork $FRAMEWORKS \
    "$NATIVE_DIR/build/ServerAPI.o" "$NATIVE_DIR/build/$NAME/"*.o -o "$APP_DIR/$NAME"

  cp "$NATIVE_DIR/Icons/$NAME/"*.png "$APP_DIR/"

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
    <key>CFBundleDevelopmentRegion</key><string>pt-BR</string>
    <key>CFBundleExecutable</key><string>${NAME}</string>
    <key>CFBundleDisplayName</key><string>${NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>${NAME}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleIconFiles</key>
    <array>
        <string>Icon-76.png</string>
        <string>Icon-76@2x.png</string>
        <string>Icon-60@2x.png</string>
    </array>
    <key>LSRequiresIPhoneOS</key><true/>
    <key>MinimumOSVersion</key><string>8.0</string>
    <key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
    <key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><true/></dict>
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
  ideviceinstaller -u "$UDID" install "$NATIVE_DIR/dist/${NAME}.ipa"
  echo -e "${GREEN}✔ $NAME instalado com sucesso!${NC}"
}

while true; do
  echo -e "${BOLD}Escolha uma opção:${NC}"
  if [ "$COMPAT_MODE" = "ios8_armv7" ]; then
    echo "  1) Instalar TODOS os 7 apps nativos do Homelab no iPad"
    echo "  2) Instalar apenas um app específico"
    echo "  3) Alterar IP do servidor no .env (atual: $SERVER_HOST)"
    echo "  4) Listar apps instalados no dispositivo"
  else
    echo "  1) Ver instruções de build para iPod touch 2G (ipod-touch-2g-mars)"
    echo "  4) Listar apps instalados no dispositivo"
  fi
  echo "  0) Sair"
  read -r -p "> " OPT

  case "$OPT" in
    1)
      if [ "$COMPAT_MODE" = "ios8_armv7" ]; then
        install_native_app "Hestia"        "com.yagobentes.Hestia"        ""
        install_native_app "Minerva"       "com.yagobentes.Minerva"       ""
        install_native_app "Ares"          "com.yagobentes.Ares"          "-framework AVFoundation"
        install_native_app "CineVault"     "com.yagobentes.CineVault"     ""
        install_native_app "MrScrapper"    "com.yagobentes.MrScrapper"    "-framework MediaPlayer"
        install_native_app "ServerMonitor" "com.yagobentes.ServerMonitor" ""
        install_native_app "Dioniso"       "com.yagobentes.Dioniso"       "-framework MediaPlayer -framework AVFoundation"
      else
        echo -e "${YELLOW}Para iPod touch 2G (iOS 4.2.1 / armv6), compile os fontes em:${NC}"
        echo "  $REPO_DIR/ipod-touch-2g-mars/mars_main.c"
        echo "Usando o SDK iPhoneOS4.2.sdk e ldid com mars_entitlements.xml."
      fi
      ;;
    2)
      if [ "$COMPAT_MODE" = "ios8_armv7" ]; then
        echo "Qual app? (Hestia / Minerva / Ares / CineVault / MrScrapper / ServerMonitor / Dioniso)"
        read -r -p "App: " CHOICE
        case "$CHOICE" in
          Hestia)        install_native_app "Hestia"        "com.yagobentes.Hestia"        "" ;;
          Minerva)       install_native_app "Minerva"       "com.yagobentes.Minerva"       "" ;;
          Ares)          install_native_app "Ares"          "com.yagobentes.Ares"          "-framework AVFoundation" ;;
          CineVault)     install_native_app "CineVault"     "com.yagobentes.CineVault"     "" ;;
          MrScrapper)    install_native_app "MrScrapper"    "com.yagobentes.MrScrapper"    "-framework MediaPlayer" ;;
          ServerMonitor) install_native_app "ServerMonitor" "com.yagobentes.ServerMonitor" "" ;;
          Dioniso)       install_native_app "Dioniso"       "com.yagobentes.Dioniso"       "-framework MediaPlayer -framework AVFoundation" ;;
          *) echo -e "${RED}App desconhecido.${NC}" ;;
        esac
      fi
      ;;
    3)
      read -r -p "Novo IP do servidor: " NEW_IP
      if [ -n "$NEW_IP" ]; then
        if [ ! -f "$REPO_DIR/.env" ]; then cp "$REPO_DIR/.env.example" "$REPO_DIR/.env"; fi
        sed -i '' "s/^SERVER_HOST=.*/SERVER_HOST=$NEW_IP/" "$REPO_DIR/.env"
        SERVER_HOST="$NEW_IP"
        echo -e "${GREEN}SERVER_HOST atualizado para $NEW_IP no arquivo .env.${NC}"
      fi
      ;;
    4)
      ideviceinstaller -u "$UDID" list
      ;;
    0)
      echo "Até mais!"
      exit 0
      ;;
    *)
      echo "Opção inválida."
      ;;
  esac
  echo ""
done
