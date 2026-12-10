# 24 — Shared header / row / card components

**What to build:** Nothing. The `_build_header` ×7, `_build_row` ×4 and `_build_card` ×2 functions are name collisions, not copies. The rows are the bag drawer, map legend, guard kit and security, with different signatures and domains. The cards are a `NameplateCard` and a contact card. Shared styling comes from the theme roles (17, 18, 21, 22). Extract a component only when a real same-shape duplicate turns up while touching a file. Review §3.2.

**Blocked by:** —

**Relevant files:** Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.2

**Status:** wontfix
