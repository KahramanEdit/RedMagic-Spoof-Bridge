<h1 align="center">RedMagic Spoof Bridge</h1>

<p align="center">
  <strong>Every game you add to GameSpace becomes a RedMagic 12 Pro.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Module-Magisk%20%2F%20KernelSU-f59e0b?style=for-the-badge&labelColor=1e1e2e" alt="Magisk / KernelSU" />
  <img src="https://img.shields.io/badge/Version-2%20(versionCode%202)-10b981?style=for-the-badge&labelColor=1e1e2e" alt="Version 2" />
  <img src="https://img.shields.io/badge/Android-10%2B-3ddc84?style=for-the-badge&labelColor=1e1e2e&logo=android&logoColor=white" alt="Android 10+" />
  <img src="https://img.shields.io/badge/Tested%20on-RedMagic%2011%20Pro%20(NX809J)-e11d48?style=for-the-badge&labelColor=1e1e2e" alt="RedMagic 11 Pro" />
  <img src="https://img.shields.io/badge/License-MIT-3b82f6?style=for-the-badge&labelColor=1e1e2e" alt="MIT" />
</p>

<p align="center">
  <a href="#why">Why</a> &bull;
  <a href="#the-rule">The rule</a> &bull;
  <a href="#how-it-works">How it works</a> &bull;
  <a href="#installation">Installation</a> &bull;
  <a href="#manual-sync">Manual sync</a> &bull;
  <a href="#logs">Logs</a> &bull;
  <a href="#known-limits">Known limits</a> &bull;
  <a href="#changelog">Changelog</a>
</p>

---

## Why

[COPG SPOOF](https://vendors.copg.my) ships a RedMagic 12 Pro template, but its package list is static.
Adding a game to RedMagic GameSpace does nothing to the spoof list, and adding it by hand in the COPG WebUI
every time is tedious.

This module closes the gap: it reads the GameSpace database and pushes every added package into the
RedMagic 12 Pro bucket, so the game gets the NX819J identity the moment you add it.

---

## The rule

 Event | COPG.json | Behaviour |
---|---|---|
 Package added to GameSpace | `PACKAGES_REDMAGIC_12_PRO` | Appended as `<package>:blocked` |
 Package already in the list | `PACKAGES_REDMAGIC_12_PRO` | Untouched — existing tag is kept (e.g. `:cpu=…`) |
 Package removed from GameSpace | `PACKAGES_REDMAGIC_12_PRO` | **Kept** — add-only, nothing is ever removed |
 Template missing (`PACKAGES_REDMAGIC_12_PRO` and/or `_DEVICE`) | `PACKAGES_REDMAGIC_12_PRO_DEVICE` | Injected from the built-in NX819J profile, logged as `template-injected` |
 Template already present | `PACKAGES_REDMAGIC_12_PRO_DEVICE` | Untouched — your own template wins |

- `:blocked` turns CPU spoofing **off** for that package while the device identity is still spoofed.
- The built-in fallback profile is the same one COPG ships: `REDMAGIC` / `NX819J` / `Nubia` /
  `Redmagic 12 Pro` with the `REDMAGIC/NX819J-UN/NX819J:16/…` fingerprint.
- Every other key in `COPG.json` — and its key order — is left untouched.
- If the merged result is byte-identical, `COPG.json` is not rewritten at all.

---

## How it works

A loop in `service.sh` runs `sync.sh` after `sys.boot_completed` + 20 s, then every **120 s**.

**`sync.sh` → `/data/adb/modules/COPG/COPG.json`**
- Snapshots the GameSpace DB to `/data/adb/copg_gs_sync/appadd.snap` — the live DB is never opened for writing
- Reads `component` from `appadd WHERE isAdd=1`, takes the part before the comma as the package name
- Merges the package list with `jq` into `PACKAGES_REDMAGIC_12_PRO` (skipping packages already there)
- Injects `PACKAGES_REDMAGIC_12_PRO_DEVICE` only when the object is missing or empty
- Validates with `jq empty`, compares with `cmp`, then replaces the file with an atomic `mv`
  (permissions restored to 644)
- Before every write: rolling backup at `/data/adb/copg_gs_sync/COPG.json.bak`

**Files**

 Path | Purpose |
---|---|
 `/data/adb/modules/copg_gs_sync/service.sh` | Boot-time loop (boot_completed + 20 s, every 120 s) |
 `/data/adb/modules/copg_gs_sync/sync.sh` | One-shot sync (also callable by hand) |
 `/data/adb/modules/copg_gs_sync/uninstall.sh` | Stops the loop, removes `/data/adb/copg_gs_sync` |

The module lives in its own folder — COPG updates never overwrite it, and it never edits COPG's WebUI files.

---

## Installation

1. Download `RedMagic-Spoof-Bridge-v2.zip` from Releases.
2. Open the Magisk / KernelSU app.
3. Go to the Modules tab.
4. Tap Install and select the ZIP file.
5. Reboot your device.

> The sync also runs on its own once a minute and a half, but you can trigger the first pass immediately
> without a reboot (see below).

---

## Manual sync

```bash
su -c 'sh /data/adb/modules/copg_gs_sync/sync.sh'
```

Check the result:

```bash
su -c 'tail -3 /data/adb/copg_gs_sync/sync.log'
```

A healthy run prints:

```
synced: 93 in db -> 159 total in PACKAGES_REDMAGIC_12_PRO
no change (93 packages in db)
synced: 93 in db -> 93 total in PACKAGES_REDMAGIC_12_PRO template-injected
```

---

## Logs

```bash
su -c 'cat /data/adb/copg_gs_sync/sync.log'
```

| Path | What |
|---|---|
| `/data/adb/copg_gs_sync/sync.log` | Sync log (last run results) |
| `/data/adb/copg_gs_sync/COPG.json.bak` | Rolling backup, taken before every write |
| `/data/adb/copg_gs_sync/appadd.snap` | Snapshot of the GameSpace database |

---

## Known limits

- Requires **root** and the **COPG SPOOF** module at `/data/adb/modules/COPG/`; nothing is written if it is absent.
- Needs `jq` and `sqlite3` on the device. The Termux paths
  (`/data/data/com.termux/files/usr/bin/…`) are tried first, then `PATH`. Both must be reachable by root.
- The GameSpace database path is fixed to `cn.nubia.gamelauncher` (`/data_mirror/data_de/null/0/…/appadd.db`);
  it may differ on other RedMagic models.
- Add-only: removing a game from GameSpace does **not** remove it from `COPG.json`. Clean it in the COPG WebUI.
- All added packages get `:blocked`; games that need CPU spoofing must be tagged by hand in the COPG WebUI
  (the next sync keeps your tag).
- Tested only on the RedMagic 11 Pro (NX809J · Android 16) with COPG SPOOF.

---

## Changelog

 Version | versionCode | Notes |
---|---|---|
 1 | 1 | First release — GameSpace `isAdd=1` → `PACKAGES_REDMAGIC_12_PRO` as `:blocked`, add-only, 120 s loop |
 **2** | **2** | Built-in RedMagic 12 Pro (NX819J) template fallback: injected when the device profile is missing, `template-injected` in the log |

Detailed notes: [CHANGELOG.md](CHANGELOG.md)

---

## License

[MIT](LICENSE) — by **Clenix/Kahraman**
