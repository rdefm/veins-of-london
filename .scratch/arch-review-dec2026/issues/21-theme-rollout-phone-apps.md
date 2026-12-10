# 21 — Theme variations across phone apps

**What to build:** The phone apps with the most inline overrides (LodedInnit, BizBrief, Factions, Ticker, then the rest) use the theme roles, one app per commit, with no visual change. Review §3.1.

**Blocked by:** 18 — Theme variations + Security screen pilot

**Relevant files:** `scenes/phone_apps/lodedinnit_app.gd`, `scenes/phone_apps/bizbrief_app.gd`, `scenes/phone_apps/factions_app.gd`, `scenes/phone_apps/ticker_app.gd`, `scenes/phone_apps/*.gd`, `theme/main_theme.tres`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.1

**Priority:** deferred. The human decides whether to roll out after reviewing the 18 pilot. Review §3.1, §4.

**Status:** needs-triage

- [ ] Override count per app reported before/after
- [ ] Tests pass
- [ ] Human on-device: each converted app in both moods
