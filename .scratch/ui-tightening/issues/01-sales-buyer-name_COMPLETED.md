# 01 — Sales: buyer name on contract cards

**What to build:** Each accepted contract card in BizBrief › Manage › Sales › My contracts shows the buyer faction's full name on its top line, without opening Details. Wren's assay commissions now record the Guild as their buyer (decision: the Guild is the real counterparty), so their card reads the Guild's name and everything keyed to the buyer — weekly contract relation, the delivery credit to the buyer's holdings, the cancel relation hit — goes to the Guild instead of a randomly picked faction. Contracts and offers already in a save keep the buyer they recorded.

**Blocked by:** None — can start immediately.

**Relevant files:** `scenes/phone_apps/bizbrief_app.gd` (`_build_my_contracts`, `_counterparty_text`), `scenes/components/contract_card.gd`, `systems/offers.gd` (`create_assay_commission`, `SOURCE_ASSAY`, `ensure_counterparty`, `pick_counterparty`), `systems/contracts.gd` (relation per period, `_credit_buyer`, `cancel`), `data/offers.json` (`assay`), `tests/test_phone_bizbrief.gd`, `tests/test_offers.gd` (or wherever assay commissions are tested). REFERENCE §3.10 "Contract relation", "Cancel", "Delivery hook".

**Status:** ready-for-agent

- [ ] Every active contract card shows the buyer faction's full name in its collapsed state (top/lead line area).
- [ ] A new assay commission offer has counterparty `guild`; accepting it yields a contract whose buyer is the Guild.
- [ ] Filling a period of an assay contract moves Guild relation (contract relation rule), not another faction's; cancelling it hits the Guild.
- [ ] The assay commission's own Guild relation bonus is unchanged (no double-count beyond what REFERENCE specifies — if the two stack in a way REFERENCE doesn't cover, stop and ask).
- [ ] Existing saved offers/contracts keep their recorded counterparty (no migration).
- [ ] REFERENCE.md updated if it states how assay commission counterparties are picked.
- [ ] Tests cover the card label and the assay counterparty; full suite green.
