#!/usr/bin/env bash
# Zilder Suporte: gera todos os ícones do app a partir de icone-app.svg.
# Uso: zilder/gera-icones.sh [caminho/do/icone-app.svg]
# Precisa de: rsvg-convert (brew install librsvg), python3 com Pillow, iconutil (macOS).
set -euo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
SVG="${1:-$RAIZ/zilder/icone-app.svg}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cd "$RAIZ"

# Ícone "cheio" (sem margem): Windows, Linux e ícones genéricos.
png() { rsvg-convert -w "$1" -h "$1" "$SVG" -o "$2"; }
png 1024 res/icon.png
png 32 res/32x32.png
png 64 res/64x64.png
png 128 res/128x128.png
png 256 res/128x128@2x.png

# Ícone do macOS: corpo de 824 px centrado em 1024 px (grade da Apple).
rsvg-convert -w 824 -h 824 "$SVG" -o "$TMP/corpo.png"
python3 - "$TMP/corpo.png" res/mac-icon.png <<'EOF'
import sys
from PIL import Image
corpo = Image.open(sys.argv[1]).convert("RGBA")
tela = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
tela.paste(corpo, (100, 100), corpo)
tela.save(sys.argv[2])
EOF

# AppIcon.icns do macOS, em todos os tamanhos do iconset.
ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
for t in 16 32 128 256 512; do
  sips -z "$t" "$t" res/mac-icon.png --out "$ICONSET/icon_${t}x${t}.png" >/dev/null
  d=$((t * 2))
  sips -z "$d" "$d" res/mac-icon.png --out "$ICONSET/icon_${t}x${t}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o flutter/macos/Runner/AppIcon.icns

# .ico do Windows (app e bandeja), com vários tamanhos.
python3 - res/icon.png res/icon.ico res/tray-icon.ico <<'EOF'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA")
tamanhos = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
for destino in sys.argv[2:]:
    im.save(destino, sizes=tamanhos)
EOF

# Bandeja do macOS: imagem "template" (só o alfa conta), quadrado arredondado com o Z vazado.
cat > "$TMP/bandeja.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">
  <path fill="#000" fill-rule="evenodd" d="M46 0h108a46 46 0 0 1 46 46v108a46 46 0 0 1-46 46H46A46 46 0 0 1 0 154V46A46 46 0 0 1 46 0z M60 52h80v21l-53 54h53v21H60v-21l53-54H60z"/>
</svg>
EOF
rsvg-convert -w 48 -h 48 "$TMP/bandeja.svg" -o "$TMP/bandeja48.png"
python3 - "$TMP/bandeja48.png" res/mac-tray-dark-x2.png <<'EOF'
import sys
from PIL import Image
corpo = Image.open(sys.argv[1]).convert("RGBA")
tela = Image.new("RGBA", (60, 60), (0, 0, 0, 0))
tela.paste(corpo, (6, 6), corpo)
tela.save(sys.argv[2])
EOF
cp "$TMP/bandeja48.png" res/mac-tray-light-x2.png

# SVGs do app (logo dentro do app, ícone escalável do Linux).
cp "$SVG" flutter/assets/icon.svg
cp "$SVG" res/scalable.svg
cp "$SVG" res/logo.svg
cp "$SVG" res/design.svg

echo "Ícones gerados a partir de $SVG"
