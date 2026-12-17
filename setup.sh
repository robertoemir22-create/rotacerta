#!/usr/bin/env bash
# Gera as pastas android/ e ios/ e aplica o modulo nativo do RotaCerta.
# Uso (na pasta do projeto):  bash setup.sh
set -euo pipefail

flutter create --org com.rotacerta --project-name rotacerta \
  --platforms=android,ios .

MAIN=android/app/src/main
mkdir -p "$MAIN/kotlin/com/rotacerta/rotacerta" "$MAIN/res/xml" "$MAIN/res/values"

# o template pode gerar java/ em versoes antigas; garante que so exista Kotlin
rm -f "$MAIN"/java/com/rotacerta/rotacerta/MainActivity.java 2>/dev/null || true

cp android_overlay/kotlin/com/rotacerta/rotacerta/*.kt "$MAIN/kotlin/com/rotacerta/rotacerta/"
cp android_overlay/AndroidManifest.xml "$MAIN/AndroidManifest.xml"
cp android_overlay/res/xml/accessibility_config.xml "$MAIN/res/xml/"
cp android_overlay/res/values/strings.xml "$MAIN/res/values/"

# icone do app (opcional; precisa de Python + Pillow)
if python3 -c "import PIL" 2>/dev/null; then
  python3 tools/make_icon.py || true
fi

flutter pub get
echo "Pronto. Rode: flutter build apk --release"
