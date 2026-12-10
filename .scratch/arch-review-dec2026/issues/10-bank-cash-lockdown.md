# 10 — Lock player cash to Bank

**What to build:** Bank becomes the only place that changes player cash, and the build enforces it. A lint rule fails on any direct cash write outside Bank and the debug systems. A seeded multi-day test proves every logged cash change has a matching bank log record of the same amount, and lists the remaining unlogged moves by label (contract step). The bank log is capped at 50 entries (`LOG_CAP`), so the test checks per call or with a test-only running total, not by summing the log. Review §2.2.

**Blocked by:** 07, 08, 09 — the three migrate batches

**Relevant files:** `scripts/lint_tokens.sh`, `scripts/check_all.sh`, `systems/bank.gd`, `systems/debug_start.gd`, `systems/debug_tools.gd`, `tests/test_bank.gd`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §2.2

**Status:** ready-for-agent

- [ ] Lint fails on a planted direct cash write; passes on the real tree
- [ ] Test: seeded 30-day run, every logged cash change matches one record of the same amount; unlogged moves are only the known gap list from 07–09
- [ ] `scripts/check_all.sh` clean; tests pass
