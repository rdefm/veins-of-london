# 05 — FactionSim.trade memo via TickMemo

**What to build:** Cut `FactionSim.trade` (14.1 ms, the largest daily_tick step) without changing any result:
- compute `traded_goods(faction_id)` once per faction per pass, not twice (`faction_sim.gd:698`/`702`);
- memoise the holdings-independent parts of `reserve()` (craft target, war target, `FactionAI.war_prep_stock`, `boost_want`, `root_feed_want`) per faction for the pass, since only `held()` varies.

The memo lives in one new `TickMemo` helper (static dict keyed `"<system>|<key>"`, with `open(scope)`/`close(scope)`/`get_or(key, fn)`). It opens and closes around the trade phase in `daily_tick` and never lives in `GameState.state`. The load/Rewind paths call `TickMemo.clear()` explicitly, because systems can't listen to signals. Move an existing ad-hoc cache onto TickMemo only if this ticket touches its file. Review §1.2, §1.3.

**Blocked by:** None — can start immediately.

**Relevant files:** `systems/faction_sim.gd` (`trade` ~line 693, `reserve` ~762, `ore_reserve`, `item_reserve`, `traded_goods` ~821), `systems/faction_ai.gd` (`war_prep_stock`), `systems/time_system.gd` (`daily_tick`), `autoload/SaveManager.gd` / `autoload/GameState.gd` (load/Rewind paths, `state_replaced` emit), `scripts/profile_block_end.gd`, `scripts/sim_faction_economy.gd`, `CODEMAP.md`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §1.2, §1.3

**Status:** ready-for-agent

- [ ] `profile_block_end.gd` trade ms reported before/after
- [ ] Seeded `scripts/sim_*.gd` outputs identical before/after
- [ ] Test: TickMemo is empty after close and after a load/Rewind
- [ ] Syntax check clean; tests pass
