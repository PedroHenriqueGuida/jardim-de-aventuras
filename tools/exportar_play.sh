#!/usr/bin/env bash
# Gera o AAB da "Nave Espacial" para a Google Play (preset "Nave Play").
#
#   tools/exportar_play.sh <godot>
#
# Precisa: Android SDK com platforms;android-36 (caminho nas Configurações do
# Editor) e as variáveis da chave de upload:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD
# O modelo de build do Android (pasta android/, fora do git) é instalado na
# primeira vez. Saída: build/play/NaveEspacial.aab
set -euo pipefail
GODOT="$1"
cd "$(dirname "$0")/.."
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?falta a chave de upload (GODOT_ANDROID_KEYSTORE_RELEASE_PATH)}"
mkdir -p build/play
rm -f build/play/NaveEspacial.aab
EXTRA=()
[ -d android/build ] || EXTRA=(--install-android-build-template)
"$GODOT" --headless --path . "${EXTRA[@]}" --export-release "Nave Play" build/play/NaveEspacial.aab
[ -s build/play/NaveEspacial.aab ] || { echo "AAB não foi gerado"; exit 1; }
M=$(find android/build/build/intermediates/merged_manifest -name AndroidManifest.xml | head -1)
echo "AAB: build/play/NaveEspacial.aab ($(du -h build/play/NaveEspacial.aab | cut -f1))"
grep -oE 'package="[^"]*"|android:versionCode="[^"]*"|android:versionName="[^"]*"|android:targetSdkVersion="[^"]*"' "$M" | sort -u
