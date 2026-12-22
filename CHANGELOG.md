# Changelog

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
