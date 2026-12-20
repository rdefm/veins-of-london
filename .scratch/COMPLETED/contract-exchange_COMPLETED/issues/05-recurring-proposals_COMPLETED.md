# 05 — Recurring proposals

**What to build:** the sheet gains a Length stepper: One-off or 2-8 weeks. Volume is then per week, and the sheet shows the weekly and whole-term pay. At term end, if the faction still wants the good, a renewal offer appears in Exchange priced at that day's ceiling.

**Blocked by:** 04

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `systems/offers.gd` (`create_renewal_offer`, `accept_offer`), `systems/contracts.gd` (`start_term`, `_expire`), `docs/REFERENCE.md` §3.10 "Weekly cadence", "Term", "Renewal offer", `CODEMAP.md`

**Status:** ready-for-agent

- [ ] A proposal of 2-8 weeks runs as a weekly recurring contract with that term
- [ ] Renewal keeps the "Your proposal" mark and volume, at today's ceiling
- [ ] No renewal if the faction no longer wants the good or is Hostile
- [ ] Passive recurring contracts renew as before
- [ ] Tests and REFERENCE.md updated

