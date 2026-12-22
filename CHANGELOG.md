# Changelog

## v2 – 2026-12-22

### Added
- Built-in RedMagic 12 Pro (NX819J) template fallback. When `PACKAGES_REDMAGIC_12_PRO` is missing or
  `PACKAGES_REDMAGIC_12_PRO_DEVICE` is missing/empty, the profile is injected from the module itself:
  `BRAND=REDMAGIC`, `DEVICE=NX819J`, `MANUFACTURER=Nubia`, `MODEL=NX819J`,
  `FINGERPRINT=REDMAGIC/NX819J-UN/NX819J:16/BQ2A.250705.001-BP2A.250605.031.A3/20260320.092922:user/release-keys`,
  `PRODUCT=NX819J-UN`, `NAME=Redmagic 12 Pro`.
- The sync log line now ends with `template-injected` when the fallback was used.
- README rewritten in the VolumeLock style (badges, nav, The rule table, Changelog table).
- First GitHub Release with the installable ZIP.

### Changed
- Module name changed from "COPG GameSpace Sync" to **RedMagic Spoof Bridge** (module id stays `copg_gs_sync`).

## v1 – 2026-12-22

Initial release.

- Reads the GameSpace `appadd.db` (`isAdd=1`) and merges every added package into `COPG.json` → `PACKAGES_REDMAGIC_12_PRO`.
- New entries are tagged `<package>:blocked`, matching the RedMagic 12 Pro template.
- Add-only: existing entries are preserved; packages removed from GameSpace are not removed from COPG.json.
- Boot service loop: runs after `sys.boot_completed` + 20 s, then every 120 s.
- Atomic writes with JSON validation (`jq empty`), `cmp` change check, and rolling backup.
- Key order and all unrelated COPG.json keys are left untouched.
- `sync.sh` for a one-shot manual sync from the terminal.
- `uninstall.sh` stops the loop and removes `/data/adb/copg_gs_sync`.
