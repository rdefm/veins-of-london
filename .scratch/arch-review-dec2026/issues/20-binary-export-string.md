# 20 — Binary save export string

**What to build:** The Save/Load app's export string becomes a binary form (new prefix, gzip of the engine's binary variant encoding, base64). Ints, floats and 64-bit RNG state survive exactly. Older export strings and plain save JSON still import. Decoding never instantiates objects. Review §1.5.

**Blocked by:** None — can start immediately.

**Relevant files:** `autoload/SaveManager.gd` (`export_string`, `import_string`, `_saveable_state`, `_encode_rng_states`), `scenes/phone_apps/saveload_app.gd`, `tests/test_savemanager.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.5

**Priority:** deferred. Export is rarely used, and 13 doesn't need it. Pick it up when JSON import is retired, which is when the int-repair list can be deleted. Review §4.

**Status:** needs-triage

- [ ] Round trip deep-equals the original, including an active round fight's RNG state
- [ ] Old-prefix and plain-JSON import tests still pass
- [ ] New vs old export length reported for a 60-day warmed state
- [ ] Human on-device: export, copy, re-import on Android
