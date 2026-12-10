# 22 — Theme variations across remaining UI + lint

**What to build:** Components and the remaining screens use the theme roles, and the build fails on any new inline theme override outside an allowlist of genuine one-offs. Review §3.1.

**Blocked by:** 21 — Theme variations across phone apps

**Relevant files:** `scenes/components/*.gd` (notably `ui.gd`, `map_card_style.gd`, `contact_cards.gd`, `combat_stage.gd`), `scenes/screens/*.gd`, `scenes/modals/*.gd`, `scripts/lint_tokens.sh`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.1

**Priority:** deferred. Follows the 21 decision. Review §3.1, §4.

**Status:** needs-triage

- [ ] Total inline override count reported before/after
- [ ] Lint rule live with one-off allowlist
- [ ] `scripts/check_all.sh` clean; tests pass
- [ ] Human on-device: list of converted screens to check in both moods
