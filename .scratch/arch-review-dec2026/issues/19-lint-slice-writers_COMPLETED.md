# 19 — Lint the single writer of key state slices

**What to build:** The "X is the only writer" rules written as comments in the state tree get enforced by the build for turf, market, shares, objectives and muscle. A write to one of those slices from any file but its owner fails the lint. Pre-existing violations go in their own allowlist, so new code can't add more. CLAUDE.md's Architecture section gets one line naming the rule. Review §2.3.

**Blocked by:** 10 — Lock player cash to Bank (reuses its owner-table lint mechanism)

**Relevant files:** `scripts/lint_tokens.sh`, `scripts/check_all.sh`, `autoload/GameState.gd` ("only writer" comments), `systems/turf.gd`, `systems/market.gd`, `systems/shares.gd`, `systems/objectives.gd`, `systems/muscle.gd`, `CLAUDE.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.3

**Priority:** deferred. Do it when a slice-ownership bug shows up, or when the cash lint (10) proves cheap to extend. Review §4.

**Status:** needs-triage

- [ ] Lint fails on a planted violation for each slice
- [ ] Existing violations allowlisted with file:line
- [ ] `scripts/check_all.sh` clean
