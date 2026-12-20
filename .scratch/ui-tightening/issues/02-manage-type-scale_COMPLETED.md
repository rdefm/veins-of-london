# 02 — Tighten Manage to the Brief's type scale

**What to build:** BizBrief › Manage reads as tight as the Brief tab. Sales (contract cards, offer cards, Who wants what, history), Production and Procurement cards, and the Manage sub-tab menu use the Brief's text sizes and spacing: card titles at the Brief's title size, body and muted lines at its body size, small labels/buttons at its label size, with spacing tightened to match. No content removed or reordered.

**Blocked by:** 01 — Sales: buyer name on contract cards (same card code).

**Relevant files:** `scenes/phone_apps/bizbrief_app.gd` (`_build_brief` rows ≈ title 13 / consequence 12 / small labels 10–11 as the reference scale; `_build_manage`, `_build_manage_subnav`, `_build_manage_row`, `_build_sales`, `_build_sales_tab`, `_build_exchange`, `_build_wants`, `_build_my_contracts`, `_build_production*`, `_build_procurement*`), `scenes/components/contract_card.gd`, `docs/ui-vision.md` (typography), `tests/test_phone_bizbrief.gd`.

**Status:** ready-for-agent

- [ ] Manage sub-tab menu and Sales sub-tabs use the Brief's label/button size.
- [ ] Sales, Production and Procurement card text uses the Brief's title/body/label sizes; no Manage card text is larger than its Brief equivalent.
- [ ] Spacing between and inside cards tightened to the Brief's values.
- [ ] Sizes come from shared constants/helpers, not new magic numbers scattered per label.
- [ ] Existing BizBrief tests green; on-device check list in the report (cards fit 360px width, nothing clipped).
