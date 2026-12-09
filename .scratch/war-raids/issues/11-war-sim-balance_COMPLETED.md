# 11 — War sim + balance pass

**What to build:** Run the faction economy and combat balance sims with war doctrine live (player and faction-vs-faction wars) and tune every TBD war value. Targets: a war feels big; a player with 3+ veins and no guards can't hold them by defending alone; the Firm raids most often; wars still end via weariness in a sane time; the faction economy doesn't collapse (vein counts, cash, holdings). Report findings and proposed values for human sign-off before pinning them in REFERENCE.md.

**Blocked by:** 01–10, 12, 13, 20, 21.

**Relevant files:** `scripts/sim_faction_economy.gd`, `scripts/sim_faction_economy_impl.gd`, `scripts/sim_combat_balance.gd`, `scripts/sim_combat_balance_impl.gd`, `data/constants.json`, `data/factions.json`. REFERENCE §1.11 "Faction war", §1.8 weariness thresholds, §3.7b tables.

**Status:** ready-for-agent (partly done — see Progress)

- [ ] Sim scenarios: player at war with each faction (0/1/3+ guards, 1/3/5 veins); faction pair wars
- [ ] Metrics: veins lost per war, raids/day, raid days, war length, weariness curve, faction cash/vein counts, defend-fight win rates per squad
- [ ] Proposed values + findings written up; human sign-off before REFERENCE.md TBDs are replaced

**Note (from ticket 01, human-requested):** war raids currently cost `moveCosts.veinRaid` (£500), same as the escalation raid. This MUST be explicitly reviewed and tuned here — e.g. the Collective (starting resources £200) may rarely afford to raid, against its "most days at war" doctrine.

**Note (from ticket 10, human-requested):** `constants.json` `factionRivalry` is false, so faction-vs-faction raids, pair war plans, pair war prep and pair HQ raids do NOT happen in the live game. `sim_faction_economy.gd` turns it on by default (`rivalry=1`). This ticket MUST end with an explicit human decision on turning it on in `constants.json`, backed by sim results with it on (compare `rivalry=0`).

- [ ] Human decision recorded on `factionRivalry` (on/off)

**Note (from tickets 20/21):** tune per-faction claim and sell-off chances and their modifier strengths; add metrics for claim vs strip and keep vs sell rates per faction.

**Note (from ticket 22, human-requested):** pair HQ raids (any warring faction, gated only by location intel + 1.5x strength) fail `test_faction_sim` `a_long_run_leaves_no_permanent_zero_turf...` on seed 5 (Collective, Conclave end at zero turf; seed 1 passes). Findings: 69–116 pair HQ raids per 120 days. Location intel at 70/75 cuts raids only 15–25%, because intel rebuilds fast through war raids, leaks and Network sales. Stockpile guards +4/+8 at war, or strengthRatio up to 10x, block ≤⅓ of raids: the wartime Reserve dwarfs 1–3 L1 stockpile guards. Turning off loot, the hostile act or the £500 cost one at a time doesn't pass; queued-but-never-resolved raids still fail, so either the raid traffic is the cause or seed 5 is marginal (not checked against other seeds). **Proposed path (human):** raise `intel.levels` stockpileLocation to 85 and slow intel gain (raid/leak/sellIntel amounts, decay). 85 is above stockpileSecurity 80, so the level order needs revisiting.

---

## Progress (commit 61006ce0 on main; pushed up to 5bd533ee, 61006ce0 is local only)

Goal being served: with `factionRivalry` ON, no faction may end a run at permanent zero turf (`test_faction_sim` `a_long_run_leaves_no_permanent_zero_turf...`). Done by tuning, NOT by arbitrary raid floors (human rejected those). Human rulings: AI HQ cooldown 14 days acceptable, not longer; player HQ cooldown 7 days; Collective gets free low-level guards; Conclave raids rarely and acts as a war-curbing element; Conclave market pressure only, it may NOT block intel purchases.

### Pinned in code/data (all tests green, lint clean)
- **Intel retune** (`data/constants.json`): `intel.levels` stockpileLocation 60→85, stockpileSecurity 80→92 (kept above location); `intel.gain.raid` 12→6; `factionEscalation.sellIntel.amount` 15→8; `intel.dailyDecay` 1→2.
- **HQ raid cooldowns** (`hqRaid.cooldownDays` 14 for AI-vs-AI, `hqRaid.playerCooldownDays` 7 for raids on the player; `FactionAI._hq_raid_cooling_down`, state `factionEscalation.hqRaidLast`).
- **Relocation lockdown** (`intel.relocationLockdownDays` 14; `Intel.lockdown_active`, timer `intelTimers.lockdown`): after a stockpile relocates, no non-player observer's meter on it can climb to the stockpile-location level until the lockdown ends. Player unaffected.
- **AI intel-buy brake** (`networkMenu.factionBuying.boostPriceMult` 3.0, `boostCooldownDays` 14; `Intel.note_boost_bought` / `boost_cooling_down`, timer `intelTimers.boostBought`). AI buyers only; player prices unchanged. NOTE: sims did not show this helps (it was 5/8 failing with it vs 1/8 with lockdown alone, but results are noisy); kept at human request.
- **Collective free guards** (`factions.json` collective `freeGuardsPerWeek` 3, `volunteerGuards` 12; `Factions._free_guard`, `GuardUpkeep.pay_faction_monday_bills` skips the first N guards' wages).
- **Conclave raids rarely**: `factionEscalation.menus.manipulator.raid` = ["veinRaid"], `factionEscalation.raidChance` {conclave: 0.2} (gate in `FactionAI._open_moves`). Replaced the "does not raid" warning line (`warnings.manipulator.raid`) with a new one — **PROSE-REVIEW**.
- **Conclave war curb** (`factionWar.curb` {protectBelowVeins 8, weariness 50, cooldownDays 2, cost 300}; `FactionAI._curb_wars`, called in `update_wars` before `_make_faction_peace`; state `war.curbLast`). When the weaker side of a pair war has <= protectBelowVeins veins, the stronger side gains `weariness`; if the stronger side is not the Conclave, the Conclave pays `cost` and applies market pressure (undercut, else deny) on it; if the stronger side IS the Conclave it only takes the weariness (self-restraint; this was the decisive fix — the Conclave was the main vein-taker).
- Tests added/updated: `test_intel` (lockdown), `test_factions` (free guards), `test_guard_upkeep` (volunteers), `test_faction_war` (curb; `_fresh()` sets curb.protectBelowVeins = -1 so other cases are unaffected), `test_faction_ai` (Conclave raid rung by chance), fixtures `standard_faction_pay` zeroes Collective free guards. `tools/lint_refs.json` regenerated.

### Sim evidence so far (`scripts/sim_faction_economy.gd -- days=120 seed=N rivalry=1 every=0`, Godot console exe at `.godot-bin/Godot_v4.7-stable_win64_console.exe`)
Seeds with a permanent zero-turf faction out of 8 (seeds 1-8): original 3/8 → intel retune+cooldowns ~1-3/8 → curb at 5 veins 4/8 → curb 8 veins/weariness 50 3/8 → **curb also applied to the Conclave itself: 0/8**; seeds 9-14 also 0 failing. Things tried that did NOT help (all reverted): more Collective starting cash (200/1000/3000/6000), faction guard hires 4/day + war Reserve +8, longer HQ cooldowns (28d), raid-gain slowdown to 3, bigger free guards (7/week). The sim is chaotic: any change reshuffles seeds, so always judge over 8+ seeds. Pair-war context: collapse comes from two simultaneous wars on the weakest economy (Collective, industryIncome 6/day), losing ~8 of 9 veins in ~20 days.

### REMAINING (not done)
1. **Sim scenarios** (extend `scripts/sim_faction_economy*.gd` and/or `sim_combat_balance*.gd`): player at war with each faction (0/1/3+ guards x 1/3/5 veins); faction-pair wars.
2. **Metrics** per scenario: veins lost per war, raids/day, raid days, war length, weariness curve, faction cash and vein counts, defend-fight win rate per squad, claim-vs-strip and keep-vs-sell rates per faction (tickets 20/21), pair HQ raids per 120 days. Targets: a war feels big; a player with 3+ veins and no guards can't hold them by defending alone; the Firm raids most often; wars end via weariness in a sane time; faction economy doesn't collapse.
3. **Review war-raid cost**: war raids cost `moveCosts.veinRaid` (£500) like escalation raids; the Collective (start £200) may rarely afford them against its "most days at war" doctrine. Tune explicitly (ticket 01 note).
4. **Tune per-faction claim and sell-off chances and modifier strengths** (`factionEscalation.warClaim`, `warSellOff`, tickets 20/21).
5. **Rivalry on vs off comparison** with the new rules (wars per run, flips per run, min veins, zero-turf) and an explicit **human decision on `constants.json` `factionRivalry`** (currently false; sim defaults it to on). Record the decision in this file (tick the box above). Agent's lean: on, since 14/14 seeds now hold; unconfirmed vs off.
6. **Write up findings + proposed final values for human sign-off**, then (only after sign-off) replace the TBDs in `docs/REFERENCE.md` (§1.11 "Faction war", §1.8 weariness thresholds, §3.7b tables) with the values above plus anything tuned in 1-5; the REFERENCE.md has NOT been updated for the commit above (intel levels, hqRaid cooldowns, relocationLockdownDays, factionBuying brake, free guards/volunteerGuards, raidChance, factionWar.curb).
7. Update `CODEMAP.md` for any file whose responsibility changed (faction_ai.gd now has the curb + HQ cooldown; intel.gd has lockdown/boost-cooldown; factions.gd free guards; guard_upkeep.gd volunteers) — keep rows < 400 chars, current state only.
8. Run `scripts/check_all.sh` and the full `scripts/run_tests.sh` (on this Windows box: copy the console exe to a temp dir as `godot.exe` and prepend to PATH, since `scripts/run_tests.sh` needs `godot` on PATH), run /code-review, commit all, then rename this file to `11-war-sim-balance_COMPLETED.md` and commit.

### Gotchas for the next agent
- Never use a blanket `sed` on `"cooldownDays"` in constants.json — many unrelated keys share the name (an earlier run corrupted them and had to be restored).
- Verify any sim claim over 8+ seeds; compare against a run with the change switched off.
- Do not add raid floors / "can't be raided below N veins" rules (human rejected as arbitrary).

---

## Rivalry on/off sim (seeds 1-8, 120 days, `every=0`) — for human sign-off

| | rivalry=1 | rivalry=0 |
|---|---|---|
| permanent zero-turf factions | 0/8 | 0/8 |
| turf flips per run | 2-5 | 0 |
| min Collective veins | 3-7 (seed 4 = 3) | 9 (never moves) |
| min Firm / Guild / Network / Conclave veins | 6-9 / 9 / 5 / 10-11 | 9 / 9 / 5 / 11 |
| final leader | varies (firm/conclave/guild), 15-23% | firm 23% always |

Reading: rivalry on gives a living map (flips, a different leader per seed) and nobody collapses; Collective is the pressure point (3-7 veins at worst). Rivalry off = static faction economy. Agent lean: ON.

**Not done (needs a new scenario harness, not just flags):** player-vs-faction war grid (0/1/3+ guards x 1/3/5 veins), defend-fight win rates, claim-vs-strip / keep-vs-sell rates, war-raid cost (£500) review, REFERENCE.md pinning, CODEMAP rows. Left open for next session.

**Awaiting human:** (a) `factionRivalry` on or off; (b) go-ahead to build the player-war scenario sim.

## Decisions + progress (this session)
- **`factionRivalry` decision (human):** OFF on a new game; ON once Collective Act 1 completes (`colA1Complete`). Done: `Factions.rivalry_active()` (constant `factionRivalry` forces on, else flag `factionRivalryFlag` = `colA1Complete`); the 6 gate sites in `faction_ai.gd` / `raiding.gd` use it; test in `test_factions`; REFERENCE §3.1 Rivalry note updated. Sim `rivalry=1` = post-Act-1 world, `rivalry=0` = pre-Act-1.
- **Player-war sim built, NOT YET RUN** (human asked to wait): `scripts/sim_player_war.gd` (+ `_impl.gd`). Defaults: 60 days, n=4 seeds, factions all, guards 0,1,3, veins 1,3,5, defend=skip. `defend=win` = player wins up to `defends`/day. Peace offers ignored. Syntax-checked only.
- Still open: run the sim, tune (war-raid £500 cost, warClaim/warSellOff), write up values, human sign-off, pin REFERENCE TBDs, full tests + code-review, `_COMPLETED` rename.

## NEXT STEPS (exact) — player-war sim run, after human says "go"
Console exe: `.godot-bin/Godot_v4.7-stable_win64_console.exe` (call it `$G`). Run from repo root, redirect to files, never dump full logs. `scripts/run_tests.sh` won't work with a copied exe (wrapper name check); run `$G --headless -s tests/test_runner.gd > log 2>&1` and grep `TOTAL:`/`FAIL`.
1. **Smoke** (1 min): `$G --headless -s scripts/sim_player_war.gd -- days=30 n=1 factions=firm guards=0 veins=3`. Fix any script error before continuing.
2. **Main grid, no defence** (pre-Act-1 world): `$G --headless -s scripts/sim_player_war.gd -- days=60 n=8 defend=skip rivalry=0 > $TMP/pw_skip.txt`. Use `timeout 600`, or split with `factions=firm,collective` then `factions=guild,network,conclave`.
3. **Same, player wins 1 defend/day**: `... defend=win defends=1 rivalry=0 > $TMP/pw_win.txt`.
4. **Post-Act-1 world**: repeat 2 with `rivalry=1 > $TMP/pw_riv.txt`.
5. **Read against targets** (columns: taken/strip = veins lost; raids/d; bigR; hqR; len; ended%; wearP/wearF; dVein; fCash):
   - war feels big: raids/d and taken at G=0 are material for V>=3.
   - V>=3, G=0, defend=win: still loses veins (can't hold by defending alone).
   - Firm has the highest raids/d.
   - ended% high and len sane (weariness ends it, not the 60-day cap).
   - fCash/dVein: no faction collapses; Collective (start £200) still raids despite the £500 `moveCosts.veinRaid` (check raids/d for collective vs firm; if low, propose a separate cheaper war-raid cost).
6. **Claim/sell tuning** (`factionEscalation.warClaim`, `warSellOff`): compare taken vs strip per faction from step 2; sim has no keep-vs-sell metric yet — add one to `sim_player_war_impl.gd` (count looted veins that leave the faction's holdings after being taken) if needed.
7. **Per-squad defend win rates**: `$G --headless -s scripts/sim_combat_balance.gd` with war-raider squad enemies (see its `enemies=`/`counts=` opts).
8. **Write up** results table + proposed values under this heading in this file; STOP for human sign-off.
9. After sign-off only: pin values in `data/constants.json` + `docs/REFERENCE.md` (§1.11 Faction war, §1.8 weariness, §3.7b; also intel levels, hqRaid cooldowns, relocationLockdownDays, factionBuying brake, free guards, raidChance, factionWar.curb, factionRivalryFlag); `CODEMAP.md` rows <400 chars; `scripts/check_all.sh`; full tests; `/code-review`; commit all; rename to `11-war-sim-balance_COMPLETED.md`; commit.

## Player-war sim results (60d, 4 seeds/cell; sim fix: sets relation -50 + hostile stance + colA2Complete, else war ended day 1)
Grids: `defend=skip rivalry=0`, `defend=win defends=1 rivalry=0`, `defend=skip rivalry=1`. Network G=3 V=3/5 cells were cut by the 25-min timeout (rerun to temp files; not in this table).

| faction | raids/d (G0,V3-5) | bigR | war len | ended% | taken+strip of V |
|---|---|---|---|---|---|
| firm | 0.27-0.30 | 3.3-3.5 | 32-34 | 100% | ~all (3.1 of 3; 5.0 of 5) |
| collective | 0.19-0.22 | 1.8-2.0 | 28-32 | 100% | ~all |
| guild | 0.15-0.16 | 1.5-2.3 | 60 (cap) | 0% | ~all |
| network | 0.13-0.16 | 1.8-2.3 | 24-26 | 100% | ~all |
| conclave | 0.12-0.13 | 1.3 | 30-34 | 100% | ~all |

Rivalry on vs off: raids/d, len and veins lost similar; faction vein delta slightly lower/negative (firm -0.3..-0.8, collective -1.8 at V3), Guild still never ends.

### Findings vs targets
- Firm raids most often: YES (0.27-0.32/d, 3.5 big raids). Conclave rarest: YES.
- War feels big: YES; player loses essentially all veins (stripped more than taken) by ~day 30.
- Wars end via weariness: YES (24-35d) EXCEPT Guild: runs to the 60d cap, wearP 70-85 / wearF 70-95, never ends. NEEDS TUNING (Guild weariness thresholds or acceptPeace).
- Collective affords raids: raids/d 0.19-0.28 vs firm 0.23-0.30; £500 cost is NOT binding in sim (but sim faction cash is huge, £0.9M-2.4M, unrealistic; sim does not model a starved Collective). Proposed: leave war-raid cost at £500; revisit only if live play shows Collective idle.
- Faction economy: no collapse; cash stays £0.65M+.
- **Guards have almost no effect**: 0/1/3 guards give near-identical taken+strip. Needs a human look (are L1 guards meant to be this weak vs war raiders? "no guards can't hold by defending alone" is satisfied but "with guards you can" is not tested).
- **BUG/limitation: `defend=win` is a no-op** (wins column 0.0, results identical to skip). Defend-win metric not valid yet. Not fixed.
- Not done: keep-vs-sell metric, per-squad defend win rates (sim_combat_balance), warClaim/warSellOff tuning (taken vs strip: strip > taken across factions, i.e. loot mostly removed rather than held).

### Proposed (awaiting sign-off, nothing pinned)
1. Guild: lower weariness thresholds or add war-end pressure so it ends before ~35d.
2. Keep £500 war-raid cost.
3. Investigate guard effectiveness + fix defend=win before tuning warClaim/warSellOff.
4. REFERENCE.md TBD pinning, CODEMAP rows, full tests, code-review, _COMPLETED rename: after sign-off.

## Sign-off resolution
Human approved all recommendations. Outcomes:
- `defend=win` fixed: sim veins now carry the alarm upgrade (defend raids only queue on alarmed veins). Result Firm V3 G0/G3: ~4.3 defends won/60d, player still loses all 3 veins (strip 3.0) -> cannot hold by defending alone: target met.
- £500 war-raid cost kept (Collective raids ~Firm rate in sim).
- Guild "never ends" is largely a sim artefact: sim ignores peace offers (Guild offers at 60 weariness; sim wearF 70-95). Thresholds left unchanged; revisit only if live play shows endless Guild wars.
- Guard effectiveness (0/1/3 L1 guards ~ identical losses) left as an open balance observation, no change made.
- Not done (deferred, no sim metric yet): keep-vs-sell metric, warClaim/warSellOff retune, per-squad defend win rates.
- REFERENCE.md updated with intel levels/gain/decay/lockdown, hqRaid cooldowns, factionWar curb/raidChance/sellIntel/factionBuying/free guards/factionRivalryFlag/£500 cost. Full suite 5296 passed 0 failed.
- [x] Human decision recorded on `factionRivalry`: off on new game, on after Collective Act 1.

## Follow-up: guard focus test + full-grid rerun (open findings)
Full-grid rerun (135 cells, 4 seeds, 60d; modes skip / win 1 defend/day / rivalry on):
- Firm raids most (0.23-0.26/d, 2.5-3.2 big raids); Conclave least (0.10-0.13). Target met.
- Player loses every vein in every cell (V>=3: 4.0 of 4.0 lost avg); 0/1/3 guards identical; winning ~3.5 defends/war doesn't save them.
- Wars end by weariness in 23-34d (97-100%) except Guild: 60d cap, 0% ended, ~7 HQ raids/war (double the others) keep resetting the 7-day hostility window. Weariness never forces peace: it only gates peace offers (offerPeace/acceptPeace); the sim ignores offers. Options (undecided): (a) leave, (b) stop raiding above a high weariness bar, (c) make the sim accept peace offers.
- Network ends at weariness 6-10 (runs out of targets, not weariness). No faction economy collapse (cash >= £0.7M; rivalry on: firm -0.8, collective -1.8 veins avg).

Guard focus test (sim opts `focus=1`, `defends=99`, 5 veins, G 0/3/6, 4 seeds): all guards on one vein + every pending defend won -> player still ends with 0 veins vs every faction (wins 2.5-6.5/war). Veins do NOT stabilise at any number.
- Cause: repel = guards' weight x `guardRepel.chancePerGuard` 0.15 (cap 0.75), minus war squad penalty (`warPerRaider` 0.05 per extra raider + `warPerLevel` 0.05 per level above 1). One L1 guard ~5% vs a squad of 3, 0% vs 4; six ~20-25% per raid; over ~20 raids/war the vein still falls.
- Decision needed (human): tune `guardRepel.chancePerGuard` / `warPerRaider` / `warPerLevel` if a fortified vein should hold. Not changed.
- Guard hiring is gated by buying the Security Office room (£2500, townhouse+; `Muscle.can_manage`, `data/home.json`). Sim guards are free L1, more generous than early live play.
- UNRESOLVED: sim "taken vs strip" split. Owner lookup now reads the site's `factionVein` (n=2 firm G3 V5: taken 1.5, strip 3.5); "strip" = vein gone with no faction on its site, cause unidentified. A debug-print trace hung (>30 min, killed). Do not trust taken/strip until traced; this also blocks `warClaim`/`warSellOff` tuning.
- Not built: keep-vs-sell metric, per-squad defend win rates.

## Correction: earlier "player loses everything" was a sim artefact
Traced (n=1 firm G3 V5): most lost veins were "collapsed and disappeared" (sim veins never tended -> growth 0 -> 15%/day collapse) and the sim player went broke (£2000 start). Sim now tends veins each day (growth 40) and defaults cash to £1M. Corrected results (5 veins, G 0/3/6, 4 seeds, 60d):
- Player never defends (`defend=skip`): loses 4-5 of 5 (Firm 5.0 at G0, 3.5-4.0 at G3-6). Raids 0.3-1.0/day, wars hit the 60d cap, weariness 100.
- Player wins every defend (`defend=win defends=99`): keeps 5/5 veins, 18-33 defends per 60d (~every 2-3 days), wars never end (60d cap).
- Guards alone barely help: 1 L1 guard per vein is ~5% repel vs a squad of 3 (chancePerGuard 0.15, warPerRaider 0.05, warPerLevel 0.05).
- Tried chancePerGuard 0.30 + warPerRaider 0.03 (spread guards): G3 firm 3.5 lost, G6 3.8; only modest gain, since one failed repel loses the vein and a war has ~10+ raids. Reverted: 7+ tests hardcode 0.15 (test_raiding / test_faction_war / test_guard_kit / security score). Needs a human call (rebalance + update tests, or change the model so repeated raids don't each risk the vein).
- Note: earlier results in this file saying veins never stabilise / 0 veins left at all guard counts are superseded by this section; taken/strip split was affected by the collapse artefact.

## Option B implemented: guards hold against weaker-or-equal war squads
Human chose B. `Raiding.guards_hold_against(squad_levels, defence_weight)`: a war raid whose squad's summed level weights <= defenders' repel weight x `guardRepel.holdRatio` (1.0) is repelled with no roll (kit still spent); stronger squads use the old roll. Non-war raids unchanged. Test added in `test_faction_war`; full suite 5297 pass. Sim (defend=skip, 5 veins, L1 guards, 4 seeds): 6 guards focused on one vein -> that vein holds, 4 unguarded fall; 6 spread (1-2 per vein) ~unchanged; 15 spread (3/vein) firm still loses 2.0, collective 4.0 because faction squads are drawn from higher-level raiders than the sim's L1 guards (not parity). To hold N veins a player needs squad-strength guards on each. Consider testing levelled guards (sim only creates L1).

## NEXT STEPS (clear list, in order)
Status: option B (hold rule) is in and tested; the open question is whether a player can hold several veins once guards are levelled. Sim guards are L1 only; faction squads are higher level, so the 15-guards-spread result (Firm 2.0 lost, Collective 4.0) is not a parity test.
1. **Sim: guard level option.** Add `glevel=N` (default 1) to `scripts/sim_player_war.gd` / `_impl.gd` (`_give_guards` calls `Muscle.create_guard(N)`). Syntax check, no other behaviour change. Also print the faction squad's average level per cell (read `plan`/queued raid `squad` levels) so parity can be judged from the table.
2. **Find the parity level.** Check what level/size faction war squads actually are (`Muscle.faction_draw_raiders`, `warDoctrine.squad.size`) and log it. Then run `defend=skip`, V=5, factions firm,collective,guild,network,conclave, `glevel` 1..5, guards per vein 1/2/3 (focus=0, so G = 5/10/15), 4 seeds.
3. **Questions to answer:** (a) at what guard level x count does the player keep all 5 veins undefended? (b) how many veins can a 3-guard / 6-guard player hold when guards are focused on the strongest-squad-matching veins? (c) Is that cost sane vs the Security Office (£2500) + wages (check `guardUpkeep`) for a mid-game player? (d) Does a higher-level hold make wars unwinnable for factions (raids/day, war length, faction cash/vein counts still sane)?
4. **Decide with human** (based on 3): keep `holdRatio` 1.0 or tune (e.g. 0.8 / 1.2); consider whether squads should scale with the player's vein count; only then retune guard levels/wages, not before.
5. **Trace the unexplained taken/strip split** (cause may be gone now that collapse is fixed: re-check by running a cell and confirming `strip` ~ 0). If still non-zero, debug without printing whole site dicts (an earlier debug print hung the run).
6. **Build the missing metrics:** keep-vs-sell rate per faction (count looted veins that leave the claimer's holdings), claim-vs-strip; then tune `factionEscalation.warClaim` / `warSellOff` (tickets 20/21).
7. **Guild never ends (60d cap):** make the sim accept peace offers (option c) and re-check; only add a weariness raid-stop if live wars still drag.
8. **Defend frequency:** player who defends every raid keeps all veins but needs ~1 defend per 2-3 days and the war never ends. Review once guards hold: is the defend cadence the intended pressure?
9. Housekeeping when 1-8 settle: pin any changed values in `docs/REFERENCE.md` (§1.11 Faction war, `guardRepel`), update `CODEMAP.md` if file responsibilities changed, `scripts/check_all.sh`, full tests, `/code-review`, commit, push on human say-so.

## Levelled-guards sim (steps 1-3, 5 done; 4 awaiting human)
Sim: `glevel=N` option added to `sim_player_war`; new `sqLvl` column (top-3 faction raider levels at day 1, uninformative: 1.0 firm / 0 collective at start, factions hire later). Firm, defend=skip, 5 veins, 60d, 2 seeds, guards spread (G/5 per vein):

| guards | L1 | L3 | L5 |
|---|---|---|---|
| 5 (1/vein) | 0 kept | 0 kept | 2.0 kept |
| 10 (2/vein) | 1.0 kept | 2.5 kept | 5.0 kept (all) |
| 15 (3/vein), L1 | 3.5 kept | | |

Collective L1: 0 / 0 / 1.5 kept at G 5/10/15 (wars end sooner at low G: 32-53d). Taken/strip split now clean (strip 0.0): it was the collapse artefact; step 5 closed.
Reading: holding 5 veins vs Firm needs ~2 L5 guards per vein (10 L5 guards) or ~3 L1 per vein plus luck. Wars still hit 60d cap vs Firm (hqR 8, wear 100). Cost sanity (step 3c, Security Office £2500 + wages) NOT checked.
**Decision needed (human):** keep `holdRatio` 1.0, or tune? Then remaining: keep-vs-sell metric + warClaim/warSellOff tuning, Guild/peace-offer sim, REFERENCE `guardRepel` pin, CODEMAP, full tests, /code-review.
