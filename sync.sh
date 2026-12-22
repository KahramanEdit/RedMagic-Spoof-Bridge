#!/system/bin/sh
# RedMagic Spoof Bridge - one-shot sync (v2)
# Reads GameSpace appadd.db (isAdd=1), merges packages into
# COPG.json -> PACKAGES_REDMAGIC_12_PRO as "<pkg>:blocked" (add-only).
# If the RedMagic 12 Pro template is missing, it is injected from the
# built-in NX819J profile.

MODDIR=/data/adb/modules/COPG
JSON="$MODDIR/COPG.json"
DB="/data_mirror/data_de/null/0/cn.nubia.gamelauncher/databases/appadd.db"
WORK=/data/adb/copg_gs_sync
KEY=PACKAGES_REDMAGIC_12_PRO
DKEY=PACKAGES_REDMAGIC_12_PRO_DEVICE
TPL='{"BRAND":"REDMAGIC","DEVICE":"NX819J","MANUFACTURER":"Nubia","MODEL":"NX819J","FINGERPRINT":"REDMAGIC/NX819J-UN/NX819J:16/BQ2A.250705.001-BP2A.250605.031.A3/20260320.092922:user/release-keys","PRODUCT":"NX819J-UN","NAME":"Redmagic 12 Pro"}'
JQ=/data/data/com.termux/files/usr/bin/jq
SQLITE=/data/data/com.termux/files/usr/bin/sqlite3
LOG="$WORK/sync.log"

mkdir -p "$WORK"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

[ -x "$JQ" ] || JQ=$(command -v jq 2>/dev/null)
[ -x "$JQ" ] || { log "ERR jq not found"; exit 1; }
[ -x "$SQLITE" ] || SQLITE=$(command -v sqlite3 2>/dev/null)
[ -x "$SQLITE" ] || { log "ERR sqlite3 not found"; exit 1; }
[ -f "$JSON" ] || { log "ERR COPG.json not found"; exit 1; }
[ -f "$DB" ]   || { log "ERR appadd.db not found"; exit 1; }

# 1) snapshot the DB (never touch the live one)
cp -f "$DB" "$WORK/appadd.snap" 2>/dev/null || { log "ERR db copy failed"; exit 1; }
[ -f "$WORK/appadd.snap" ] || { log "ERR db snapshot missing"; exit 1; }

# 2) added packages (isAdd=1), clean package name = part before the comma
"$SQLITE" "$WORK/appadd.snap" "SELECT component FROM appadd WHERE isAdd=1;" 2>/dev/null \
  | cut -d, -f1 | sed '/^$/d' | sort -u > "$WORK/pkgs.txt"
N=$(grep -c . "$WORK/pkgs.txt" 2>/dev/null)
[ "${N:-0}" -gt 0 ] || { log "ERR no packages read from db"; exit 1; }

# 3) merge: inject the template only when missing, keep existing entries (any tag),
#    append missing packages as pkg:blocked
NEW="$WORK/COPG.new.json"
"$JQ" --arg key "$KEY" --arg dkey "$DKEY" --rawfile pkgs "$WORK/pkgs.txt" --argjson tpl "$TPL" '
  ($pkgs | split("\n") | map(select(length > 0))) as $items
  | (.[$key] // []) as $cur
  | ($cur | map(split(":")[0])) as $have
  | .[$key] = ($cur + ($items | map(select(. as $p | ($have | index($p)) == null) | . + ":blocked")))
  | if ((.[$dkey] // {}) | length) == 0 then .[$dkey] = $tpl else . end
' "$JSON" > "$NEW" 2>"$WORK/jq.err" || { log "ERR jq failed: $(head -c 200 "$WORK/jq.err")"; exit 1; }
"$JQ" empty "$NEW" 2>/dev/null || { log "ERR new json invalid, aborting"; rm -f "$NEW"; exit 1; }

# 4) write only when something actually changed (atomic)
INJ=""
if [ "$("$JQ" --arg dkey "$DKEY" '((.[$dkey] // {}) | length) == 0' "$JSON" 2>/dev/null)" = "true" ]; then
    INJ=" template-injected"
fi
if cmp -s "$JSON" "$NEW"; then
    rm -f "$NEW"
    log "no change ($N packages in db)$INJ"
    exit 0
fi

cp -f "$JSON" "$WORK/COPG.json.bak" 2>/dev/null
CHMOD=$(stat -c %a "$JSON" 2>/dev/null || echo 644)
chmod 644 "$NEW"
chown root:root "$NEW" 2>/dev/null
mv -f "$NEW" "$JSON" || { log "ERR mv failed"; exit 1; }
chmod "$CHMOD" "$JSON" 2>/dev/null

TOTAL=$("$JQ" --arg key "$KEY" '.[$key] | length' "$JSON" 2>/dev/null)
log "synced: $N in db -> $TOTAL total in $KEY$INJ"
exit 0
