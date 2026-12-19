# 01 — Contract priority arrows

**What to build:** on BizBrief Manage → Sales the player moves an accepted contract up or down the delivery order with ▲▼ buttons on its card. Drag-and-drop is removed, so swiping over cards only scrolls.

**Blocked by:** None — can start immediately.

**Relevant files:** `.scratch/contract-exchange/mockup.html` (approved; layout and flow), `.scratch/contract-exchange/spec.md` (decisions and numbers); `scenes/components/contract_card.gd`, `scenes/phone_apps/bizbrief_app.gd` (`_build_sales`), `systems/contracts.gd` (`reorder`), `tests/test_phone_bizbrief.gd`, `tests/test_contracts.gd`, `CODEMAP.md`

**Status:** ready-for-agent

- [ ] Each active contract card has ▲ and ▼; ▲ disabled on the first, ▼ on the last
- [ ] A tap swaps the contract with its neighbour and Sales delivers in the new order
- [ ] No drag behaviour or drag cursor remains on contract cards
- [ ] Tests and CODEMAP updated

