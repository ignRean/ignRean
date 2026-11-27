#!/usr/bin/env bash
# Renders every image in assets/ from design/render.html with headless Edge (2x for sharp text),
# then converts them: photo-heavy pieces to JPEG, small text pieces to PNG.
# Usage (Git Bash, from the repo root): bash design/render.sh
set -euo pipefail

EDGE="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ROOT="$(cd "$(dirname "$0")/.." && pwd -W)"
PROFILE="${TEMP:-/tmp}/profile-render-edge"
mkdir -p "$ROOT/assets"
: > "$ROOT/assets/.sizes"

shot() { # name width height (window is at least 640 wide: headless Edge lays out narrower pages wider)
  local win=$(( $2 > 640 ? $2 : 640 ))
  "$EDGE" --headless=new --disable-gpu --hide-scrollbars --no-first-run --no-default-browser-check \
    --user-data-dir="$PROFILE" --force-device-scale-factor=2 --window-size="$win,$3" \
    --virtual-time-budget=8000 --screenshot="$ROOT/assets/$1.png" "file:///$ROOT/design/render.html#$1" 2>/dev/null
  echo "$1 $2 $3" >> "$ROOT/assets/.sizes"
}

shot banner 1280 540
for h in h-about h-projects h-skills; do shot "$h" 420 110; done
for b in btn-portfolio btn-resume btn-linkedin btn-email; do shot "$b" 320 96; done
for c in keyboard pytodo hand benchmark repwise bantuan; do shot "card-$c" 420 640; done

python -P - "$ROOT/assets" <<'EOF'
import sys, os
from PIL import Image
d = sys.argv[1]
sizes = {n: (int(w) * 2, int(h) * 2) for n, w, h in (l.split() for l in open(os.path.join(d, '.sizes')))}
for f in os.listdir(d):
    if not f.endswith(".png"):
        continue
    p = os.path.join(d, f)
    im = Image.open(p).convert("RGB").crop((0, 0) + sizes[f[:-4]])
    if f.startswith(("banner", "card-")):
        im.save(p[:-4] + ".jpg", quality=86, optimize=True, progressive=True)
        os.remove(p)
    else:
        im.quantize(64).save(p, optimize=True)
    print(f, im.size)
os.remove(os.path.join(d, ".sizes"))
EOF
