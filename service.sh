#!/system/bin/sh
# RedMagic Spoof Bridge - service loop (every 120s, after boot_completed + 20s)
MODDIR=${0%/*}
[ -x "$MODDIR/sync.sh" ] || chmod 755 "$MODDIR/sync.sh" 2>/dev/null
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 5; done
sleep 20
while true; do
    /system/bin/sh "$MODDIR/sync.sh" >/dev/null 2>&1
    sleep 120
done &
