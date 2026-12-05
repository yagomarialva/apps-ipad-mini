---
name: legacy-ios-build
description: >-
  Compila, assina com ldid, empacota (.ipa) e instala apps nativos Objective-C/UIKit
  para iPad mini 1 (iOS 8.4.1 / armv7) e valida compatibilidade com iPod touch 2G (iOS 4.2.1 / armv6)
  diretamente no HD externo sem instalar nada no SSD do MacBook.
---

# Legacy iOS Build & Deploy (iPad mini 1 & iPod touch 2G)

Use esta skill sempre que precisar compilar, assinar, empacotar ou instalar qualquer app deste repositório via USB.

## Pré-requisitos já existentes no ambiente
- Compilador: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun clang`
- SDK iOS: `/Users/yagobentes/theos/sdks/iPhoneOS10.3.sdk`
- Assinatura (jailbreak): `ldid`
- Deploy USB: `idevice_id`, `ideviceinfo`, `ideviceinstaller`

## Passo a Passo de Build e Instalação

1. **Carregar `.env`**:
   ```bash
   set -a; source .env; set +a
   ```
2. **Compilar `Shared/ServerAPI.m` e o app alvo (`armv7`, iOS 8.4+, ARC)**:
   ```bash
   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun clang \
     -arch armv7 -isysroot /Users/yagobentes/theos/sdks/iPhoneOS10.3.sdk \
     -miphoneos-version-min=8.4 -Xclang -fobjc-arc -O2 \
     -DSERVER_HOST="\"${SERVER_HOST}\"" \
     -Iipad-native-apps/Shared -c <arquivo.m> -o <saida.o>
   ```
3. **Linkar com `-Wl,-ld_classic` e `-framework CFNetwork`** (obrigatório para `NSURLSession` no iOS 8.4):
   - Apps de áudio (`Ares`, `Dioniso`): adicionar `-framework AVFoundation`.
   - Apps de vídeo (`MrScrapper`, `Dioniso`): adicionar `-framework MediaPlayer`.
4. **Assinar com `ldid`, gerar `.ipa` e instalar**:
   ```bash
   ldid -SEntitlements.plist Payload/<App>.app/<App>
   zip -qr <App>.ipa Payload
   ideviceinstaller install <App>.ipa
   ```
5. **Wizard interativo**:
   - `./install_wizard.sh --check` verifica modelo (`ProductType`), versão do iOS e compatibilidade antes de instalar.

## Armadilhas conhecidas do iOS 8.4.1
- **Áudio mudo em vídeo**: sempre ativar `AVAudioSessionCategoryPlayback`.
- **Imagens `.webp`**: `UIImage` do iOS 8.4 não suporta WebP; rotear pelo proxy `/api/img?url=...` (porta `9101`) que converte para JPEG.
- **Vídeos `HEVC`, `MPEG-4 ASP` ou áudio `AC3 5.1`**: converter em tempo real no servidor para `H.264 High 4.1 (yuv420p)` + `AAC estéreo`.
