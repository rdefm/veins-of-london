# 02 — Sales split: My contracts and Exchange

**What to build:** Sales gets two sub-tabs. My contracts holds active contracts. Exchange holds incoming offers with everything they can do today (accept, decline, match a rival). Links that lead to an offer open Exchange. Random offers arrive less often.

**Blocked by:** 01

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `scenes/phone_apps/bizbrief_app.gd` (`_build_sales`, `_sales_status`, `_sales_counts`, `_open_manage_page`), `systems/daily_brief.gd`, `systems/phone_nav.gd`, `data/offers.json` (`randomChance`), `docs/REFERENCE.md` §3.10 "Offer sourcing", `tests/test_phone_bizbrief.gd`, `CODEMAP.md`

**Status:** ready-for-agent

- [ ] Sub-tabs match the mockup; selected sub-tab survives a re-render
- [ ] All offer actions work from Exchange; none remain on My contracts
- [ ] Today rows about offers open Exchange; rows about contracts open My contracts
- [ ] Random offer chance matches spec.md, in data and REFERENCE.md
- [ ] New UI strings listed under PROSE-REVIEW

