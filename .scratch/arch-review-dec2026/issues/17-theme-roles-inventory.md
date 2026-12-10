# 17 — Inventory style roles per visual family

**What to build:** No code. A table, written into this ticket under "Roles", of the recurring style roles in each of the four chrome families (e.g. caption, value, card panel, section header, primary button). For each role: font, size, colour token, stylebox, and at least two current call sites. One-off overrides that fit no role get flagged. The human approves the table before 18 starts. Review §3.1.

**Blocked by:** None — can start immediately.

**Relevant files:** `docs/ui-vision.md` §2–§7, `theme/main_theme.tres`, `scenes/components/ui.gd`, `scenes/Main.gd` (`CardTheme.apply`, `_sync_theme`), `grep -rn add_theme_ scenes`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.1

**Status:** ready-for-agent

- [ ] Roles table per family
- [ ] Each role cites ≥2 call sites or is marked one-off
- [ ] Human approval recorded under Comments
