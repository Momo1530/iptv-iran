#!/usr/bin/env bash
# Erneuert das Glwiz-Session-Token der IRIB-TV3-URL in config/channels.yml,
# baut die Playlists neu und pusht - aber nur, wenn sich die URL geändert hat.
# Ausgabe ist leer, wenn nichts zu tun war (für stille Cron-Läufe).
set -uo pipefail
SCRIPT_PATH=$(readlink -f "$0")
cd "$(dirname "$SCRIPT_PATH")/.."

NEW=$(python3 scripts/tv3_refresh.py 2>/dev/null) || { echo "TV3-Refresh FEHLER: Seite lieferte keine URL"; exit 0; }
case "$NEW" in
  https://glwizhstb*.glwiz.com/IRIBChannel3HD_HD.m3u8*) ;;
  *) echo "TV3-Refresh FEHLER: unerwartete URL"; exit 0 ;;
esac

CUR=$(python3 - <<'PY'
import re, pathlib
t = pathlib.Path('config/channels.yml').read_text()
m = re.search(r'name: "IRIB TV3".*?url: "([^"]+)"', t, re.S)
print(m.group(1) if m else '')
PY
)

[ "$NEW" = "$CUR" ] && exit 0

python3 - "$NEW" <<'PY' || { echo "TV3-Refresh FEHLER: channels.yml nicht schreibbar"; exit 0; }
import re, sys, pathlib
new = sys.argv[1]
p = pathlib.Path('config/channels.yml')
t = p.read_text()
t2 = re.sub(r'(name: "IRIB TV3".*?url: ")[^"]+(")', lambda m: m.group(1) + new + m.group(2), t, count=1, flags=re.S)
p.write_text(t2)
PY

if [ -d .venv ]; then . .venv/bin/activate; fi
python3 scripts/build.py >/dev/null 2>&1
python3 scripts/validate.py >/dev/null 2>&1

git add -A
git -c user.name="Momo1530" commit -q -m "chore(tv3): Glwiz-Session-Token erneuert" || true
git pull --rebase --autostash -q origin main >/dev/null 2>&1 || true
git push -q origin main >/dev/null 2>&1 && PUSHED=", gepusht" || PUSHED=", PUSH FEHLGESCHLAGEN"

echo "✅ IRIB TV3 Link erneuert ($(date '+%d.%m. %H:%M')$PUSHED)"
