#!/bin/bash
set -e

DIR="/Users/yagobentes/.gemini/antigravity/scratch/ipad-mini-resurrection"
PLUMESIGN="$DIR/plumesign"
IPA="$DIR/EverPwnage-v2.0.2.ipa"
UDID="94508be373e7281007173bb69dcc67d522ff75e7"

echo "=== 1. Login na conta Apple ID (gratuita) ==="
"$PLUMESIGN" account login

echo "=== 2. Assinando e instalando EverPwnage v2.0.2 no iPad ($UDID) ==="
"$PLUMESIGN" sign -p "$IPA" --apple-id --register-and-install --udid "$UDID"

echo "=== Concluido! ==="
echo "No iPad:"
echo "1. Va em Ajustes > Geral > Perfis (ou Gerenciamento de Dispositivo) e toque em 'Confiar' no seu Apple ID."
echo "2. Abra o app EverPwnage na tela inicial e toque em 'Jailbreak'."
echo "3. O iPad vai reiniciar com o Cydia instalado (untethered)."
