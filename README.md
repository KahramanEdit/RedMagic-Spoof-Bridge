# RedMagic Spoof Bridge

A tiny Magisk/KernelSU companion module that keeps the **COPG SPOOF** device profile in sync with your **GameSpace** game list.

Every app you add to RedMagic GameSpace is automatically pushed into the `PACKAGES_REDMAGIC_12_PRO` bucket of `/data/adb/modules/COPG/COPG.json` as `package:blocked` — so it gets the RedMagic 12 Pro (NX819J) identity without touching CPU spoofing.

## Why This Module?

COPG ships a RedMagic 12 Pro template, but its package list is static. Adding a game to GameSpace does nothing to the spoof list, and adding it by hand in the COPG WebUI every time is tedious.

This module closes the gap:

- 🎮 **Automatic:** reads the GameSpace database (`appadd.db`, `isAdd=1`) and syncs every added package.
- 🧩 **Add-only:** existing entries are kept as-is, nothing is ever removed from COPG.json.
- 🏷️ **Same tag as the template:** new entries are written as `<package>:blocked` (device identity spoof, CPU spoof off).
- 🛡️ **Safe writes:** atomic `mv`, JSON validated before it replaces the live file, rolling backup kept at `/data/adb/copg_gs_sync/COPG.json.bak`.
- 🔁 **Idempotent:** if nothing changed, COPG.json is not rewritten at all.
- ⚙️ **Non-invasive:** lives in its own module folder — COPG updates never overwrite it, and it never edits COPG's webroot.

## How It Works

1. After `sys.boot_completed` + 20 s, `service.sh` runs `sync.sh` in a loop (every 120 s).
2. `sync.sh` snapshots `/data_mirror/data_de/null/0/cn.nubia.gamelauncher/databases/appadd.db` to `/data/adb/copg_gs_sync/` (the live DB is never opened for writing).
3. It reads `component` from `appadd WHERE isAdd=1` and takes the part before the comma as the package name.
4. It merges the package list into `PACKAGES_REDMAGIC_12_PRO` in `COPG.json` with `jq`, keeping key order and all other keys intact.
5. Only if the result differs is the file replaced (atomic `mv`, permissions restored to 644).

## Requirements

- Root (Magisk or KernelSU)
- The **COPG SPOOF** module installed at `/data/adb/modules/COPG/`
- `jq` and `sqlite3` available on the device (the Termux paths are used by default)
- A RedMagic / Nubia device with GameSpace (package `cn.nubia.gamelauncher`)

## Installation

1. Download `RedMagic-Spoof-Bridge-v1.zip`.
2. Open the Magisk / KernelSU app.
3. Go to the Modules tab.
4. Tap Install and select the ZIP file.
5. Reboot your device.

## Manual Sync

    su -c 'sh /data/adb/modules/copg_gs_sync/sync.sh'

## Log & Backup

- Log: `/data/adb/copg_gs_sync/sync.log`
- Rolling backup: `/data/adb/copg_gs_sync/COPG.json.bak`
- DB snapshot: `/data/adb/copg_gs_sync/appadd.snap`

## Compatibility

**IMPORTANT:** This module was built and tested on a RedMagic 11 Pro (NX809J) with the COPG SPOOF module. Other RedMagic models are untested — the GameSpace database path may differ.

## Warning & Disclaimer

**USE AT YOUR OWN RISK.**

- The module modifies `/data/adb/modules/COPG/COPG.json`, the configuration file of another module.
- A backup is kept automatically, but always keep your own copy before installing.
- The developer is not responsible for any damage.
- This project is intended for educational and personal use only.

Always take a backup before installing.
