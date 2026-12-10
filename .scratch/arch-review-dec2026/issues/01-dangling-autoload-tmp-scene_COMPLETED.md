# 01 — Remove dangling autoload and scratch scene

**What to build:** Remove the `_mcp_game_helper` autoload from `project.godot`. It points at `addons/godot_ai/`, which doesn't exist, so every run (tests, profilers, export) logs 3 errors and adds noise to `run_tests.sh`'s SCRIPT-ERROR count. If the local MCP helper is still wanted, `setup_godot_ai.sh` (or equivalent) adds it locally, outside the committed config. Delete `scenes/_tmp_icon_preview.tscn` and `scenes/_tmp_icon_preview.gd` (scratch scene from combat-action-icons; nothing references it). Review §2.9.

**Blocked by:** None — can start immediately.

**Relevant files:** `project.godot` (`[autoload]`), `scenes/_tmp_icon_preview.tscn`, `scenes/_tmp_icon_preview.gd`, `CODEMAP.md` (if either file is listed). Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.9

**Status:** ready-for-agent

- [ ] A headless boot logs no autoload errors
- [ ] No reference to `_tmp_icon_preview` remains
- [ ] `scripts/check_all.sh` clean; tests pass
