# 18 — Theme variations + Security screen pilot

**What to build:** The approved roles exist as theme type variations in the shared theme and re-skin with the dark/light mood the same way the theme already does. The Security screen uses them in place of its inline overrides and looks identical in both moods. Review §3.1.

**Blocked by:** 17 — Inventory style roles per visual family

**Relevant files:** `theme/main_theme.tres`, `scenes/Main.gd` (`CardTheme.apply`, `_sync_theme`), `scenes/screens/security.gd`, `docs/ui-vision.md` §6–§7. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.1

**Status:** ready-for-human

- [x] Security screen has no inline overrides that a role covers
- [x] Mood toggle still re-skins the variations
- [x] Syntax check clean; tests pass
- [ ] Human on-device: Security screen in both moods, side-by-side with before
