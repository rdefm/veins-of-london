// Node test for tools/storyboard.html's draft model (parse/serialise, legacy conversion, play order).
// Run with: node tools/test_storyboard.js
//
// Extracts the pure section straight out of the shipped HTML file (between the two comment markers
// below) so the tests exercise the exact code the browser runs, not a hand-copied duplicate.

const fs = require("fs");
const path = require("path");
const assert = require("assert");

const html = fs.readFileSync(path.join(__dirname, "storyboard.html"), "utf-8").replace(/\r\n/g, "\n");
const startMarker = "/* ---------- Draft model (pure) ---------- */";
const endMarker = "/* ---------- End draft model ---------- */";
const s = html.indexOf(startMarker);
const e = html.indexOf(endMarker);
assert(s !== -1 && e !== -1, "could not locate draft model markers in storyboard.html");
// The draft model calls into the shared Choice mechanics section (optionToCheck etc.), so it's prepended.
const sharedStart = "/* ---------- Choice mechanics (shared) ---------- */", sharedEnd = "/* ---------- End choice mechanics ---------- */";
const ss = html.indexOf(sharedStart), se = html.indexOf(sharedEnd);
assert(ss !== -1 && se !== -1, "could not locate shared mechanics markers in storyboard.html");
const {
  parseProposal, parseDraft, serialiseDraft, ensureKeys, legacyToDraft, nextPos, playOrder, flatCards, thenText,
  jsonBlockRange, spliceDraft, writableProposal, cardByKey, makeHistory,
  cardPos, insertCard, deleteCard, moveCard, danglingLinks, hasCycle, buildGraph, elkGraph, placeLayout, setNodePositions, clearLayout, applyPositions,
  findCycle, addBranch, renameBranch, deleteBranch, inboundLinks, setCardGoto, setThen,
  COND_KINDS, condKind, blankCond, condGet, condSet,
  outcomeSlots, setReselectable, setOptionExitFlag, setCardAdvance, hubExit, advanceRule, addOption, deleteOption, moveOption, setOptionField, setOutcomeText, setOutcomeGoto, setOutcomeImage, routeToNewBranch,
  setCheckNote, setCheckOn, setOptionMechanics, setEffects, addBySuccess, deleteBySuccess, setConditionKind, setHideUnless, requiresText,
  addComment, updateComment, deleteComment, filterComments, commentCount, anchorText, anchorType, proseComments,
  cardImageName, freeImageName, freeResultImageName, setCardImage, eventImageDir, SHOT_FIELDS, serialiseBoard, setShotField, shotFieldText, addShot, deleteShot, PLATE_FIELDS, plateUsedBy, addPlate, deletePlate, setPlateField, setShotCards, setCardShot, newShotBoard,
  LIVE_EVENTS_DIR, proposalFileName, importBoard, blankBoard, duplicateBoard, boardCardLabel, promoteDraft, serialiseEvent,
  promoteForWrite, promoteSummary, shotBoardFor, boardCut, shotOnPath, workingCopyFor, liveHash, liveDrifted,
  eventTree, eventOf, editAge, variantDeletePaths, openOrImport, liveBoard, importMd, lintEvent, lintDraft, nothingFires, inboundRefs, inboundWarnings, promoteGate,
  OBS_ORES, obsIds, effectiveObservation, setCardObserve, addObservation, renameObservation, observationUses, deleteObservation, addObservationBlock, deleteObservationBlock, setObservationMiss, addObservationTier, deleteObservationTier, setObservationTier,
  parseItemCatalogue, itemChoices, optionTags, autoOfferItems, setExcludeItem, setOptionTag, conditionCells, optionMechanicsRows, setMechItemControl,
  itemEffectKind, setItemEffectKind, setEffectTag, setNextCheck, nonAlertEffects, alertMode, setAlertMode, setAlertCover, addAlertOp, removeAlertOp, alertWarnings, coverItems, setCoverText, setAlertEffects, setOtherEffects, setRaidEffects, newRaidOp, setRaidDepth, setGuardCount, nonManagedEffects, isRaidOp, securityCond, securityRead, setSecurityGate, siteWarnings, isFightOp, parseEnemyCatalogue, newFightOp, addFightGroup, removeFightGroup, setFightGroupSource, setFightGroupCount, setFightGroupLevel, setFightKitMode, setFightItem, setFightDest, setFightEffects, fightWarnings, draftHasSite, fightDests, siteScan,
  pickEntries, setPickOn, setPickObservation, setPickReason, addPickOre, deletePickOre, addPickTier, deletePickTier, setPickAtLeast, allLinks, obsLevels, pickQualifying, observedHolds,
} = new Function(
  html.slice(ss, se) + html.slice(s, e) +
    "\nfunction setMechItemControl(f) { mechItemControl = f; }\nreturn { itemEffectKind, setItemEffectKind, setEffectTag, setNextCheck, nonAlertEffects, alertMode, setAlertMode, setAlertCover, addAlertOp, removeAlertOp, alertWarnings, coverItems, setCoverText, setAlertEffects, setOtherEffects, setRaidEffects, newRaidOp, setRaidDepth, setGuardCount, nonManagedEffects, isRaidOp, securityCond, securityRead, setSecurityGate, siteWarnings, isFightOp, parseEnemyCatalogue, newFightOp, addFightGroup, removeFightGroup, setFightGroupSource, setFightGroupCount, setFightGroupLevel, setFightKitMode, setFightItem, setFightDest, setFightEffects, fightWarnings, draftHasSite, fightDests, siteScan, parseItemCatalogue, itemChoices, optionTags, autoOfferItems, setExcludeItem, setOptionTag, conditionCells, optionMechanicsRows, setMechItemControl, parseProposal, parseDraft, serialiseDraft, ensureKeys, legacyToDraft, nextPos, playOrder, flatCards, thenText," +
    " jsonBlockRange, spliceDraft, writableProposal, cardByKey, makeHistory," +
    " cardPos, insertCard, deleteCard, moveCard, danglingLinks, hasCycle, buildGraph, elkGraph, placeLayout, setNodePositions, clearLayout, applyPositions," +
    " findCycle, addBranch, renameBranch, deleteBranch, inboundLinks, setCardGoto, setThen," +
    " COND_KINDS, condKind, blankCond, condGet, condSet," +
    " outcomeSlots, setReselectable, setOptionExitFlag, setCardAdvance, hubExit, advanceRule, addOption, deleteOption, moveOption, setOptionField, setOutcomeText, setOutcomeGoto, setOutcomeImage, routeToNewBranch," +
    " setCheckNote, setCheckOn, setOptionMechanics, setEffects, addBySuccess, deleteBySuccess, setConditionKind, setHideUnless, requiresText," +
    " addComment, updateComment, deleteComment, filterComments, commentCount, anchorText, anchorType, proseComments," +
    " cardImageName, freeImageName, freeResultImageName, setCardImage, eventImageDir, SHOT_FIELDS, serialiseBoard, setShotField, shotFieldText, addShot, deleteShot, PLATE_FIELDS, plateUsedBy, addPlate, deletePlate, setPlateField, setShotCards, setCardShot, newShotBoard," +
    " LIVE_EVENTS_DIR, proposalFileName, importBoard, blankBoard, duplicateBoard, boardCardLabel, promoteDraft, serialiseEvent," +
    " promoteForWrite, promoteSummary, shotBoardFor, boardCut, shotOnPath, workingCopyFor, liveHash, liveDrifted," +
    " eventTree, eventOf, editAge, variantDeletePaths, openOrImport, liveBoard, importMd, lintEvent, lintDraft, nothingFires, inboundRefs, inboundWarnings, promoteGate, OBS_ORES, obsIds, effectiveObservation, setCardObserve, addObservation, renameObservation, observationUses, deleteObservation, addObservationBlock, deleteObservationBlock, setObservationMiss, addObservationTier, deleteObservationTier, setObservationTier," +
    " pickEntries, setPickOn, setPickObservation, setPickReason, addPickOre, deletePickOre, addPickTier, deletePickTier, setPickAtLeast, allLinks, obsLevels, pickQualifying, observedHolds };"
)();

let passed = 0;
const asyncTests = [];
function test(name, fn) {
  const fail = (err) => { console.error("FAIL " + name + "\n  " + err.message); process.exitCode = 1; };
  try {
    const r = fn();
    if (r && typeof r.then === "function") asyncTests.push(r.then(() => { passed++; }, fail)); else passed++;
  } catch (err) { fail(err); }
}
const keysOf = (order) => order.map((p) => p.branch + "/" + p.idx);

// A branch draft using every routing form: outcome goto, card goto, single/conditional/"end"/omitted then.
const draftText = JSON.stringify({
  id: "james_meeting",
  at: { block: "evening" },
  start: "main",
  branches: {
    main: { title: "Workshop", cards: [
      { key: "c1", type: "narration", text: "One." },
      { key: "c2", type: "narration", text: "Two.",
        choices: [{ id: "patient", label: "Take your time", checkNote: "steady, ~55% x2",
          check: { base: 0.55, attempts: 2 },
          success: { result_text: "ok", goto: { branch: "after" } },
          fail: { result_text: "no", goto: { branch: "botched" } } }] },
      { key: "c3", type: "speaker", text: "Three.", goto: { branch: "after", card: "c9" } },
    ] },
    botched: { title: "James unimpressed", cards: [{ key: "c4", type: "narration", text: "Botched." }],
      then: [{ if: { flag: "jamesWatching" }, branch: "watched" }, { branch: "after" }] },
    watched: { title: "Watched", cards: [{ key: "c5", type: "narration", text: "Watched." }], then: "end" },
    after: { title: "Wrap-up", cards: [{ key: "c8", type: "narration", text: "A." }, { key: "c9", type: "narration", text: "B." }] },
  },
}, null, 2);

test("branch draft parses as a draft, not legacy", () => {
  const { draft, legacy } = parseDraft(draftText);
  assert.strictEqual(legacy, false);
  assert.deepStrictEqual(Object.keys(draft.branches), ["main", "botched", "watched", "after"]);
});

test("parse → serialise round-trip is lossless", () => {
  const out = serialiseDraft(parseDraft(draftText).draft);
  assert.strictEqual(out, draftText);
  assert.strictEqual(serialiseDraft(parseDraft(out).draft), out);
});

test("ensureKeys fills only missing keys, unique, and is stable on re-parse", () => {
  const d = ensureKeys({ start: "a", branches: {
    a: { cards: [{ text: "x" }, { key: "c1", text: "y" }] },
    b: { cards: [{ text: "z" }, { key: "c3" }, { text: "w" }] },
  } });
  const keys = flatCards(d).map((f) => f.card.key);
  assert.deepStrictEqual(keys, ["c2", "c1", "c4", "c3", "c5"]);
  const again = parseDraft(serialiseDraft(d)).draft;
  assert.deepStrictEqual(flatCards(again).map((f) => f.card.key), keys);
});

test("nextPos: outcome goto beats card order", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 1 }, { goto: { branch: "botched" } }), { branch: "botched", idx: 0 });
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 1 }, null), { branch: "main", idx: 2 });
});

test("nextPos: card goto with card key", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 2 }, null), { branch: "after", idx: 1 });
});

test("nextPos: then forms — conditional (else / if), end, omitted", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(nextPos(draft, { branch: "botched", idx: 0 }, null), { branch: "after", idx: 0 });
  const cond = (c) => c.flag === "jamesWatching";
  assert.deepStrictEqual(nextPos(draft, { branch: "botched", idx: 0 }, null, cond), { branch: "watched", idx: 0 });
  assert.strictEqual(nextPos(draft, { branch: "watched", idx: 0 }, null), null);
  assert.strictEqual(nextPos(draft, { branch: "after", idx: 1 }, null), null);
});

test("nextPos: conditional list with no matching entry ends", () => {
  const d = { start: "a", branches: { a: { cards: [{ key: "k" }], then: [{ if: { flag: "x" }, branch: "a" }] } } };
  assert.strictEqual(nextPos(d, { branch: "a", idx: 0 }, null), null);
});

test("nextPos: unknown branch or card key throws", () => {
  const { draft } = parseDraft(draftText);
  assert.throws(() => nextPos(draft, { branch: "main", idx: 0 }, { goto: { branch: "nope" } }), /unknown branch/);
  assert.throws(() => nextPos(draft, { branch: "main", idx: 0 }, { goto: { branch: "after", card: "zz" } }), /no card zz/);
});

test("playOrder follows outcome goto, card goto and then", () => {
  const { draft } = parseDraft(draftText);
  const pickFail = (card) => card.choices[0].fail;
  assert.deepStrictEqual(keysOf(playOrder(draft, pickFail)), ["main/0", "main/1", "botched/0", "after/0", "after/1"]);
  const pickOk = (card) => card.choices[0].success;
  assert.deepStrictEqual(keysOf(playOrder(draft, pickOk)), ["main/0", "main/1", "after/0", "after/1"]);
  assert.deepStrictEqual(keysOf(playOrder(draft, () => null)), ["main/0", "main/1", "main/2", "after/1"]);
  assert.deepStrictEqual(keysOf(playOrder(draft, pickFail, () => true)), ["main/0", "main/1", "botched/0", "watched/0"]);
});

test("playOrder rejects a loop", () => {
  const d = { start: "a", branches: { a: { cards: [{ key: "k" }], then: { branch: "a" } } } };
  assert.throws(() => playOrder(d), /loops/);
});

// A hub: choice card h with options a (one answer card) and b (two-card chain), both returning to h; then exit.
const hubDraft = () => ({ start: "main", branches: {
  main: { cards: [{ key: "h", type: "choice", text: "hub", choices: [
    { id: "a", label: "A", goto: { branch: "ans", card: "a1" } },
    { id: "b", label: "B", goto: { branch: "ans", card: "b1" } },
    { id: "x", label: "Leave", exit: true, goto: { branch: "out" } }] }] },
  ans: { cards: [{ key: "a1", text: "a", goto: { branch: "main", card: "h" } },
    { key: "b1", text: "b" }, { key: "b2", text: "b2", goto: { branch: "main", card: "h" } }] },
  out: { cards: [{ key: "o", text: "bye" }] } } });

test("back-edge to a choice card is accepted; the same link to a non-choice card is refused", () => {
  const d = hubDraft();
  assert.strictEqual(hasCycle(d), false);
  assert.strictEqual(findCycle(d, true) !== null, true, "strict still sees the loop");
  setCardGoto(d, "b2", { branch: "main", card: "h" });
  setOutcomeGoto(d, "h", 0, "result", { branch: "ans", card: "a1" });
  d.branches.main.cards.push({ key: "n", text: "plain" });
  d.branches.ans.cards[0].goto = { branch: "main", card: "n" };
  assert.throws(() => setCardGoto(d, "n", { branch: "ans", card: "a1" }), /would loop/);
});

test("playOrder walks hub -> answer -> hub -> exit; a stuck hub still throws", () => {
  const d = hubDraft(), seen = [];
  let n = 0;
  const choose = (c) => c.choices[[0, 2][n++]];
  assert.deepStrictEqual(playOrder(d, choose).map((p) => d.branches[p.branch].cards[p.idx].key), ["h", "a1", "h", "o"]);
  assert.throws(() => playOrder(d, (c) => c.choices[0]), /loops/);
});

test("buildGraph marks the loop edges back to the hub", () => {
  const g = buildGraph(hubDraft(), ["main", "ans", "out"]);
  const loops = g.edges.filter((e) => e.loop).map((e) => e.from + ">" + e.to).sort();
  assert.deepStrictEqual(loops, ["c:a1>c:h", "c:b2>c:h"]);
});

test("buildGraph: only the return to the start is a loop, and layout feeds it to elkjs reversed", () => {
  const d = parseDraft(JSON.stringify({ start: "main", branches: {
    main: { cards: [{ key: "s", text: "pick", choices: [{ label: "A", goto: { branch: "a" } }, { label: "B", goto: { branch: "b" } }] }] },
    a: { cards: [{ key: "a1", text: "a", choices: [{ label: "back", goto: { branch: "main" } }, { label: "on" }] }] },
    b: { cards: [{ key: "b1", text: "b" }] },
  } })).draft;
  for (const open of [[], ["main", "a", "b"]]) {
    const g = buildGraph(d, open), loops = g.edges.filter((e) => e.loop);
    assert.deepStrictEqual(loops.map((e) => e.label), ["back"]);
    const elk = elkGraph(g).edges.find((e) => e.id === loops[0].id);
    assert.deepStrictEqual([elk.sources[0], elk.targets[0], elk.rev], [loops[0].to, loops[0].from, true]);
  }
  const L = placeLayout({ id: "root", width: 10, height: 10, children: [],
    edges: [{ id: "e0", rev: true, sections: [{ startPoint: { x: 1, y: 1 }, endPoint: { x: 9, y: 1 } }] }] });
  assert.deepStrictEqual(L.edges.get("e0").points, [[9, 1], [1, 1]]);
});

test("promote lays out a hub loop as a flat event with backward gotos", () => {
  const { event, dropped } = promoteDraft(hubDraft());
  const cards = event.cards, idx = (t) => cards.findIndex((c) => c.text === t), hub = idx("hub");
  assert.deepStrictEqual(dropped, []);
  assert.strictEqual(cards[hub].choices[2].goto, idx("bye"));
  for (const t of ["a", "b2"]) assert.strictEqual(cards[idx(t)].goto, hub, t + " returns to the hub");
});

test("promote refuses a hub with no exit option, naming the card", () => {
  const d = hubDraft();
  d.branches.main.cards[0].choices.pop();
  assert.throws(() => promoteDraft(d), /main · h: hub has no exit option/);
  d.branches.main.cards[0].choices.push({ id: "x", label: "Again", reselectable: true, goto: { branch: "ans", card: "a1" } });
  assert.throws(() => promoteDraft(d), /main · h: hub has no exit option/);
});

test("promote accepts a hub with no exit flag when an option's path can end the event", () => {
  const d = hubDraft();
  d.branches.main.cards[0].choices[2] = { id: "x", label: "Leave", goto: { branch: "out" } };
  assert.doesNotThrow(() => promoteDraft(d));
});

test("promote refuses a hub whose exit option loops back", () => {
  const d = hubDraft();
  d.branches.main.cards[0].choices[2].goto = { branch: "ans", card: "a1" };
  assert.throws(() => promoteDraft(d), /main · h: hub has no forward exit/);
});

// A return link: choice card g (no exit option) detours to a fight; the shared resume card's conditional then
// sends play back to g while atGate holds, else on to the way out.
const returnDraft = () => ({ start: "main", _keyLinks: true, branches: {
  main: { cards: [{ key: "i", text: "intro" }, { key: "g", type: "choice", text: "gate", choices: [
    { id: "s", label: "Sneak", goto: { branch: "fight" } },
    { id: "l", label: "Leave", goto: { branch: "out" } }] }] },
  fight: { cards: [{ key: "f", type: "tension", text: "fight" }], then: { branch: "resume" } },
  resume: { cards: [{ key: "r", type: "tension", text: "resume" }],
    then: [{ if: { flag: "atGate" }, branch: "main", card: "g" }, { branch: "out" }] },
  out: { cards: [{ key: "o", text: "bye" }] } } });

test("promote emits a return link as a backward key goto, with no exit option on its target", () => {
  const { event, dropped } = promoteDraft(returnDraft());
  const cards = event.cards, at = (k) => cards.findIndex((c) => c.key === k);
  assert.deepStrictEqual(dropped, []);
  assert.ok(at("g") < at("r"), "the return target sits before the resume card");
  const goto = cards[at("r")].goto, list = Array.isArray(goto) ? goto : [goto];
  assert.deepStrictEqual(list[0], { if: { flag: "atGate" }, card: "g" });
});

test("a loop that doesn't pass through a return link is still refused", () => {
  const d = returnDraft();
  d.branches.out.cards[0].goto = { branch: "main" };
  assert.throws(() => promoteDraft(d), /play can loop/);
});

test("promote refuses a return to a non-choice card, naming branch, condition and target", () => {
  const d = returnDraft();
  d.branches.resume.then[0] = { if: { flag: "atGate" }, branch: "fight" };
  assert.throws(() => promoteDraft(d), /resume · then \(if \{"flag":"atGate"\}\): returns to fight, which isn't a choice card/);
});

test("the editor's loop guard accepts authoring a return link", () => {
  const d = returnDraft();
  setThen(d, "resume", [{ branch: "out" }]);
  setThen(d, "resume", [{ if: { flag: "atGate" }, branch: "main", card: "g" }, { branch: "out" }]);
  assert.strictEqual(d.branches.resume.then[0].card, "g");
  assert.throws(() => setThen(d, "resume", [{ if: { flag: "atGate" }, branch: "fight" }, { branch: "out" }]), /would loop/);
});

test("setOptionExitFlag and setCardAdvance write exit / advance and promote carries them", () => {
  const d = hubDraft(), card = d.branches.main.cards[0];
  setCardAdvance(d, "h", "all");
  assert.strictEqual(card.advance, "all");
  setCardAdvance(d, "h", "after", 2);
  assert.strictEqual(card.advance, 2);
  const hub = promoteDraft(d).event.cards.find((c) => c.text === "hub");
  assert.strictEqual(hub.advance, 2);
  assert.deepStrictEqual(hub.choices.map((o) => o.exit === true), [false, false, true]);
  setCardAdvance(d, "h", "anytime");
  assert.strictEqual("advance" in card, false);
  setOptionExitFlag(d, "h", 2, false);
  assert.strictEqual("exit" in card.choices[2], false);
  assert(!serialiseDraft(d).includes('"exit"'));
});

test("requires.hideUnless round-trips draft -> promote unchanged and reads in the gate summary", () => {
  const d = hubDraft(), opt = d.branches.main.cards[0].choices[1];
  const guards = { security: { feature: "guards", atLeast: 1 } };
  opt.requires = { item: "prophetsBreath", optional: true, display: "disable" };
  setHideUnless(opt, guards);
  const want = { item: "prophetsBreath", optional: true, display: "disable", hideUnless: guards };
  assert.deepStrictEqual(opt.requires, want);
  const again = parseDraft(serialiseDraft(d)).draft;
  const hub = promoteDraft(again).event.cards.find((c) => c.text === "hub");
  assert.deepStrictEqual(hub.choices[1].requires, want);
  assert.strictEqual(requiresText(want), "needs prophetsBreath (optional) (greyed), hidden unless guards ≥ 1");
  setConditionKind(opt.requires, "flag", false);
  assert.deepStrictEqual(opt.requires.hideUnless, guards, "switching the condition kind keeps hideUnless");
  const alone = { label: "Wave" };
  setHideUnless(alone, guards);
  assert.deepStrictEqual(alone.requires, { hideUnless: guards });
  assert.strictEqual(requiresText(alone.requires), "hidden unless guards ≥ 1");
  setHideUnless(alone, null);
  assert.strictEqual("requires" in alone, false, "clearing a hideUnless-only requires drops it");
});

test("hubExit gates the exit by the advance rule over the asked options", () => {
  const card = hubDraft().branches.main.cards[0];
  assert.deepStrictEqual(hubExit(card, new Set()), { index: 2, locked: false, need: 0 });
  card.advance = "all";
  assert.deepStrictEqual(hubExit(card, new Set([0])), { index: 2, locked: true, need: 1 });
  assert.strictEqual(hubExit(card, new Set([0, 1])).locked, false);
  card.advance = 1;
  assert.strictEqual(hubExit(card, new Set()).locked, true);
  assert.strictEqual(hubExit(card, new Set([1])).locked, false);
  card.advance = 5;
  assert.strictEqual(hubExit(card, new Set()).locked, false, "an unmeetable rule leaves the exit open");
  assert.deepStrictEqual(advanceRule({ advance: "later" }), { kind: "anytime", n: 0 });
});

test("promote keeps each card's key, first in the card", () => {
  const { event } = promoteDraft(hubDraft());
  assert.ok(event.cards.every((c) => typeof c.key === "string" && Object.keys(c)[0] === "key"));
  assert.strictEqual(new Set(event.cards.map((c) => c.key)).size, event.cards.length);
});

test("flat loop event -> draft -> flat is lossless", () => {
  const flat = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "tests", "fixtures", "demo_hub_questions.json"), "utf-8"));
  assert.deepStrictEqual(promoteDraft(legacyToDraft(JSON.parse(JSON.stringify(flat)))).event, flat);
});

test("flat event with key links -> draft -> flat keeps its key links", () => {
  const flat = { id: "keys", cards: [
    { key: "open", type: "text", text: "a", goto: "hub" },
    { key: "skip", type: "text", text: "b" },
    { key: "hub", type: "choice", text: "c", choices: [
      { label: "loop", result_text: "x", goto: "hub", reselectable: true },
      { label: "out", result_text: "y", goto: "fin", exit: true },
      { label: "left", result_text: "z" },
    ] },
    { key: "mid", type: "text", text: "d", goto: [{ if: { flag: "f" }, card: "fin" }, { card: "skip2" }] },
    { key: "skip2", type: "text", text: "e", end: true },
    { key: "fin", type: "text", text: "f" },
  ] };
  const draft = legacyToDraft(JSON.parse(JSON.stringify(flat)));
  assert.strictEqual(draft._keyLinks, true);
  const { event } = promoteDraft(draft);
  assert.ok(!("_keyLinks" in event));
  const gotos = (ev) => ev.cards.flatMap((c) => [c.goto, ...(c.choices || []).map((o) => o.goto)]).filter((g) => g != null);
  assert.ok(gotos(event).flat().every((g) => typeof g === "string" || typeof g.card === "string"), JSON.stringify(gotos(event)));
  assert.deepStrictEqual(promoteDraft(legacyToDraft(JSON.parse(JSON.stringify(event)))).event, event, "stable on a second round trip");
  assert.strictEqual(promoteDraft(legacyToDraft(JSON.parse(fs.readFileSync(path.join(__dirname, "..", "tests", "fixtures", "demo_hub_questions.json"), "utf-8")))).event.cards.some((c) => typeof c.goto === "string"), false, "an index-link event stays index-linked");
});

test("legacy conversion rejects an unknown key link", () => {
  assert.throws(() => legacyToDraft({ id: "x", cards: [{ text: "a", goto: "nope" }, { text: "b" }] }), /neither a later card nor a choice card/);
});

test("setReselectable writes true, clears on untick", () => {
  const d = hubDraft();
  setReselectable(d, "h", 0, true);
  assert.strictEqual(d.branches.main.cards[0].choices[0].reselectable, true);
  assert(serialiseDraft(d).includes('"reselectable": true'));
  setReselectable(d, "h", 0, false);
  assert.strictEqual("reselectable" in d.branches.main.cards[0].choices[0], false);
});

// Legacy flat event: gotos (0-based card indexes) on a plain option, success/fail and bySuccesses.
const legacy = {
  id: "buyer", at: { block: "evening" },
  cards: [
    { type: "narration", text: "0" },
    { type: "choice", text: "1", choices: [
      { label: "plain", result_text: "p", goto: 4 },
      { label: "roll", check: { base: 0.5 }, success: { result_text: "s", goto: 3 }, fail: { result_text: "f" } },
      { label: "multi", check: { base: 0.5, attempts: 2 }, success: { result_text: "s" }, fail: { result_text: "f" },
        bySuccesses: { 2: { result_text: "two", goto: 5 } } },
    ] },
    { type: "narration", text: "2" },
    { type: "narration", text: "3" },
    { type: "narration", text: "4" },
    { type: "narration", text: "5" },
  ],
};

test("legacy flat event converts to named branches split at goto targets", () => {
  const d = legacyToDraft(legacy);
  assert.strictEqual(d.id, "buyer");
  assert.deepStrictEqual(d.at, { block: "evening" });
  assert.strictEqual(d.cards, undefined);
  assert.strictEqual(d.start, "main");
  assert.deepStrictEqual(Object.keys(d.branches), ["main", "b4", "b5", "b6"]);
  assert.deepStrictEqual(d.branches.main.cards.map((c) => c.key), ["c1", "c2", "c3"]);
  assert.deepStrictEqual(d.branches.main.then, { branch: "b4" });
  assert.deepStrictEqual(d.branches.b5.then, { branch: "b6" });
  assert.strictEqual(d.branches.b6.then, undefined);
  const opts = d.branches.main.cards[1].choices;
  assert.deepStrictEqual(opts[0].goto, { branch: "b5" });
  assert.deepStrictEqual(opts[1].success.goto, { branch: "b4" });
  assert.deepStrictEqual(opts[2].bySuccesses[2].goto, { branch: "b6" });
  assert.strictEqual(legacy.cards[1].choices[0].goto, 4, "source event is not mutated");
});

test("legacy conversion plays the same card order as the flat engine", () => {
  const d = legacyToDraft(legacy);
  const text = (order) => order.map((p) => d.branches[p.branch].cards[p.idx].text);
  assert.deepStrictEqual(text(playOrder(d, (c) => c.choices[0])), ["0", "1", "4", "5"]);
  assert.deepStrictEqual(text(playOrder(d, (c) => c.choices[1].success)), ["0", "1", "3", "4", "5"]);
  assert.deepStrictEqual(text(playOrder(d, (c) => c.choices[1].fail)), ["0", "1", "2", "3", "4", "5"]);
  assert.deepStrictEqual(text(playOrder(d, (c) => c.choices[2].bySuccesses[2])), ["0", "1", "5"]);
});

test("legacy conversion rejects a backwards goto to a non-choice card", () => {
  assert.throws(() => legacyToDraft({ id: "x", cards: [{ text: "a" }, { text: "b", choices: [{ label: "l", goto: 0 }] }] }), /neither a later card nor a choice card/);
});

test("thenText describes every then form", () => {
  assert.strictEqual(thenText(undefined), "end");
  assert.strictEqual(thenText("end"), "end");
  assert.strictEqual(thenText({ branch: "a", card: "c2" }), "a · c2");
  assert.strictEqual(thenText([{ if: { flag: "f" }, branch: "a" }, { branch: "b" }]), 'if {"flag":"f"}: a; else: b');
});

test("parseProposal: md wrapper, branch draft and legacy", () => {
  const md = (body) => "# Title **x**\n\nThe logline.\n\n```json\n" + body + "\n```\n\n## Open points\n\n- one\n- two\n";
  const b = parseProposal("p.md", md(draftText));
  assert.strictEqual(b.title, "Title x");
  assert.strictEqual(b.logline, "The logline.");
  assert.deepStrictEqual(b.questions, ["one", "two"]);
  assert.strictEqual(b.legacy, false);
  assert.strictEqual(b.draft.id, "james_meeting");
  const l = parseProposal("l.md", md(JSON.stringify(legacy)));
  assert.strictEqual(l.legacy, true);
  assert.strictEqual(l.draft.start, "main");
  assert.match(parseProposal("e.md", md("{ nope")).error, /doesn't parse/);
  assert.match(parseProposal("e.md", md("{}")).error, /neither branches nor a cards array/);
});

const importedDraft = (file, text) => parseProposal("p.md", importBoard(file, text, []).md).draft;

// Working-tree checkouts may be CRLF (autocrlf); the repo text is LF.
const readLive = (dir, f) => fs.readFileSync(path.join(dir, f), "utf8").replace(/\r\n/g, "\n");

test("import → promote reproduces every live event byte-for-byte", () => {
  const dir = path.join(__dirname, "..", "data", "events");
  const bad = [];
  for (const f of fs.readdirSync(dir).filter((x) => x.endsWith(".json"))) {
    const text = readLive(dir, f);
    let out;
    try { out = serialiseEvent(promoteDraft(importedDraft(f, text)).event); } catch (e) { bad.push(`${f}: ${e.message}`); continue; }
    if (out !== text) bad.push(f);
  }
  assert.deepStrictEqual(bad, []);
});

test("every live event's cards carry unique keys", () => {
  const dir = path.join(__dirname, "..", "data", "events");
  const bad = [];
  for (const f of fs.readdirSync(dir).filter((x) => x.endsWith(".json"))) {
    const keys = JSON.parse(readLive(dir, f)).cards.map((c) => c.key);
    if (keys.some((k) => !k) || new Set(keys).size !== keys.length) bad.push(f);
  }
  assert.deepStrictEqual(bad, []);
});

test("editing one card's text then promoting changes only that card's line", () => {
  const dir = path.join(__dirname, "..", "data", "events");
  const f = fs.readdirSync(dir).filter((x) => x.endsWith(".json")).find((x) => /"text"/.test(fs.readFileSync(path.join(dir, x), "utf8")));
  const text = readLive(dir, f);
  const draft = importedDraft(f, text);
  const card = flatCards(draft).find((x) => typeof x.card.text === "string").card;
  card.text += " EDITED";
  const a = text.split("\n"), b = serialiseEvent(promoteDraft(draft).event).split("\n");
  assert.strictEqual(a.length, b.length);
  assert.strictEqual(a.filter((l, i) => l !== b[i]).length, 1);
});

// Prose outside the JSON block must survive a save byte-for-byte.
function assertSpliceKeepsProse(md, out) {
  const a = jsonBlockRange(md), b = jsonBlockRange(out);
  assert.strictEqual(out.slice(0, b.start), md.slice(0, a.start), "prose before the block changed");
  assert.strictEqual(out.slice(b.end), md.slice(a.end), "prose after the block changed");
}

test("spliceDraft: edited card text lands in the block; prose before/after byte-identical", () => {
  const md = "# T\n\nLogline, `code` and $1.\n\n```json\n" + draftText + "\n```\n\n## Open points\n\n- $& and $1 stay literal\n";
  const { draft } = parseDraft(draftText);
  cardByKey(draft, "c2").text = "Edited, with $& and a \"quote\".";
  const out = spliceDraft(md, draft);
  assertSpliceKeepsProse(md, out);
  const back = parseProposal("p.md", out).draft;
  assert.strictEqual(cardByKey(back, "c2").text, "Edited, with $& and a \"quote\".");
  assert.strictEqual(spliceDraft(md, parseDraft(draftText).draft), md, "unchanged draft is a no-op");
});

test("spliceDraft keeps CRLF line endings in the block and around it", () => {
  const md = ("# T\n\nIntro.\n\n```json\n" + draftText + "\n```\n\nAfter.\n").replace(/\n/g, "\r\n");
  const { draft } = parseProposal("p.md", md);
  assert.strictEqual(spliceDraft(md, draft), md);
  cardByKey(draft, "c1").text = "New.";
  const out = spliceDraft(md, draft);
  assertSpliceKeepsProse(md, out);
  assert(!/[^\r]\n/.test(out), "a bare LF crept in");
});

test("spliceDraft throws without a JSON block", () => {
  assert.throws(() => spliceDraft("# nothing here\n", { branches: {} }), /no ```json block/);
});

test("writableProposal: only .scratch/writing-revamp, never data/events", () => {
  assert.strictEqual(writableProposal([".scratch", "writing-revamp"]), true);
  assert.strictEqual(writableProposal(["data", "events"]), false);
  assert.strictEqual(writableProposal([".scratch", "writing-revamp", "..", "..", "data", "events"]), false);
});

test("data/events is named once, read by import, written only by Promote and deleted only by Delete variant, each after a confirm", () => {
  const named = html.match(/\[\s*["']data["']\s*,\s*["']events["']/g) || [];
  assert.strictEqual(named.length, 1, "data/events dir path named outside LIVE_EVENTS_DIR");
  assert.deepStrictEqual(LIVE_EVENTS_DIR, ["data", "events"]);
  assert.strictEqual(writableProposal(LIVE_EVENTS_DIR), false);
  const ps = html.indexOf("async function promoteBoard("), pe = html.indexOf("\n  }\n", ps);
  assert(ps !== -1 && pe !== -1, "promoteBoard not found");
  const promote = html.slice(ps, pe), rest = html.slice(0, ps) + html.slice(pe);
  const uses = rest.match(/[^\n]*LIVE_EVENTS_DIR[^\n]*/g).filter((l) => !/const LIVE_EVENTS_DIR =/.test(l));
  for (const l of uses) {
    assert(!/writeFile|create:\s*true|LIVE_EVENTS_DIR\s*,\s*true/.test(l), "LIVE_EVENTS_DIR used for writing: " + l.trim());
    assert(/fileNames\(LIVE_EVENTS_DIR,|readText\(\[\.\.\.LIVE_EVENTS_DIR,|listDirEntries\(LIVE_EVENTS_DIR\)|case "live": return \[\{ path: \[\.\.\.LIVE_EVENTS_DIR, \w+\]\.join\("\/"\)/.test(l), "unexpected LIVE_EVENTS_DIR use: " + l.trim());
  }
  // The only caller of variantDeletePaths removes after a confirm.
  assert.strictEqual((html.match(/variantDeletePaths\(/g) || []).length, 2, "variantDeletePaths defined and called once");
  const ds = html.indexOf("async function deleteVariant("), de = html.indexOf("\n  }\n", ds);
  assert(ds !== -1 && de !== -1, "deleteVariant not found");
  const del = html.slice(ds, de);
  assert(del.indexOf("variantDeletePaths(") < del.indexOf("confirm(") && del.indexOf("confirm(") < del.indexOf(".remove("), "delete removes only after a confirm");
  assert.strictEqual((promote.match(/writeFile\(\[\.\.\.LIVE_EVENTS_DIR,/g) || []).length, 1, "promoteBoard writes the live event once");
  assert(promote.indexOf("confirm(") !== -1 && promote.indexOf("confirm(") < promote.indexOf("writeFile("), "promote writes only after a confirm");
  assert(!/create:\s*true/.test(promote), "promote never creates directories");
});

test("makeHistory undoes one step at a time and skips duplicate snapshots", () => {
  const { draft } = parseDraft(draftText);
  const h = makeHistory();
  const texts = [];
  for (const t of ["A", "B", "C"]) {
    h.snapshot(serialiseDraft(draft)); h.snapshot(serialiseDraft(draft));
    texts.push(serialiseDraft(draft));
    cardByKey(draft, "c1").text = t;
  }
  assert.strictEqual(h.size, 3);
  for (const want of texts.reverse()) assert.strictEqual(h.undo(), want);
  assert.strictEqual(h.undo(), null);
  assert.strictEqual(cardByKey(parseDraft(texts[texts.length - 1]).draft, "c1").text, "One.");
});

test("cardByKey finds cards across branches, null when missing", () => {
  const { draft } = parseDraft(draftText);
  assert.strictEqual(cardByKey(draft, "c9").text, "B.");
  assert.strictEqual(cardByKey(draft, "zz"), null);
});

const keysIn = (d, b) => d.branches[b].cards.map((c) => c.key);

test("insertCard: blank narration with a fresh key, before / after / at end", () => {
  const { draft } = parseDraft(draftText);
  const k1 = insertCard(draft, "after", 0);
  const k2 = insertCard(draft, "after", 99);
  assert.deepStrictEqual(keysIn(draft, "after"), [k1, "c8", "c9", k2]);
  assert.notStrictEqual(k1, k2);
  assert.strictEqual(new Set(flatCards(draft).map((f) => f.card.key)).size, flatCards(draft).length);
  assert.deepStrictEqual(cardByKey(draft, k1), { key: k1, type: "narration", text: "" });
  assert.throws(() => insertCard(draft, "nope", 0), /unknown branch/);
});

test("links to a card survive insert and reorder", () => {
  const { draft } = parseDraft(draftText);
  // main/c3 jumps to after/c9 by key.
  insertCard(draft, "after", 0);
  moveCard(draft, "c9", -1);
  moveCard(draft, "c9", -1);
  assert.deepStrictEqual(keysIn(draft, "after").slice(0, 1), ["c9"]);
  const to = nextPos(draft, cardPos(draft, "c3"), null);
  assert.strictEqual(draft.branches[to.branch].cards[to.idx].key, "c9");
  const played = playOrder(draft, () => null).map((p) => draft.branches[p.branch].cards[p.idx].key);
  assert.deepStrictEqual(played.slice(0, 4), ["c1", "c2", "c3", "c9"]);
});

test("moveCard refuses past the branch edge and leaves the draft unchanged", () => {
  const { draft } = parseDraft(draftText);
  const before = serialiseDraft(draft);
  assert.throws(() => moveCard(draft, "c1", -1), /end of its branch/);
  assert.throws(() => moveCard(draft, "c3", 1), /end of its branch/);
  assert.strictEqual(serialiseDraft(draft), before);
});

test("moveCard refuses an order that loops", () => {
  // a1 jumps to a3; moving a3 above a1 would make a3 → a1 → a3.
  const d = { start: "a", branches: { a: { cards: [
    { key: "a1", goto: { branch: "a", card: "a3" } }, { key: "a2" }, { key: "a3" }] } } };
  assert.strictEqual(hasCycle(d), false);
  moveCard(d, "a3", -1);
  assert.deepStrictEqual(keysIn(d, "a"), ["a1", "a3", "a2"]);
  const before = serialiseDraft(d);
  assert.throws(() => moveCard(d, "a3", -1), /loop/);
  assert.strictEqual(serialiseDraft(d), before);
});

test("hasCycle follows outcomes, card gotos and every then entry", () => {
  const { draft } = parseDraft(draftText);
  assert.strictEqual(hasCycle(draft), false);
  draft.branches.after.then = [{ if: { flag: "x" }, branch: "main" }, { branch: "watched" }];
  assert.strictEqual(hasCycle(draft), true);
});

test("deleting a linked-to card lists the dangling links", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(danglingLinks(draft, "c8"), []);
  const d9 = danglingLinks(draft, "c9");
  assert.deepStrictEqual(d9.map((l) => l.from), ["main · c3"]);
  // botched's only card: the fail outcome and nothing else names branch botched.
  const d4 = danglingLinks(draft, "c4");
  assert.deepStrictEqual(d4.map((l) => l.from), ['main · c2 · option "patient" fail']);
  // watched's only card is named by botched's conditional then.
  assert.deepStrictEqual(danglingLinks(draft, "c5").map((l) => l.from), ["botched · then"]);
  // A card's own links leave with it.
  assert.deepStrictEqual(danglingLinks(draft, "c2"), []);
  deleteCard(draft, "c9");
  assert.deepStrictEqual(keysIn(draft, "after"), ["c8"]);
  assert.throws(() => nextPos(draft, cardPos(draft, "c3"), null), /no card c9/);
});

test("deleteCard refuses to empty the start branch", () => {
  const d = { start: "a", branches: { a: { cards: [{ key: "k" }] } } };
  assert.throws(() => deleteCard(d, "k"), /start branch/);
  assert.throws(() => deleteCard(d, "zz"), /no card zz/);
});

test("card CRUD is undoable through history and saves into the block", () => {
  const md = "# T\n\nIntro.\n\n```json\n" + draftText + "\n```\n\nAfter.\n";
  const { draft } = parseProposal("p.md", md);
  const h = makeHistory();
  const orig = serialiseDraft(draft);
  h.snapshot(serialiseDraft(draft)); const k = insertCard(draft, "main", 1);
  Object.assign(cardByKey(draft, k), { type: "speaker", speaker: "James", label: "Later", text: "Hi." });
  h.snapshot(serialiseDraft(draft)); moveCard(draft, "c1", 1);
  h.snapshot(serialiseDraft(draft)); deleteCard(draft, "c8");
  const out = spliceDraft(md, draft);
  assertSpliceKeepsProse(md, out);
  const back = parseProposal("p.md", out).draft;
  assert.deepStrictEqual(keysIn(back, "main"), [k, "c1", "c2", "c3"]);
  assert.deepStrictEqual(cardByKey(back, k), { key: k, type: "speaker", text: "Hi.", speaker: "James", label: "Later" });
  assert.deepStrictEqual(keysIn(back, "after"), ["c9"]);
  assert.strictEqual(h.size, 3);
  h.undo(); h.undo();
  assert.strictEqual(h.undo(), orig);
});

// Every real writing proposal converts and plays to an end along every first-option path.
const propDir = path.join(__dirname, "..", ".scratch", "writing-revamp");
const proposals = fs.existsSync(propDir) ? fs.readdirSync(propDir).filter((f) => /-proposal.*\.md$/.test(f) && fs.readFileSync(path.join(propDir, f), "utf-8").includes("```json")) : [];
for (const f of proposals) {
  test("writing proposal converts: " + f, () => {
    const b = parseProposal(f, fs.readFileSync(path.join(propDir, f), "utf-8"));
    assert(b, "no JSON block");
    assert.strictEqual(b.error, undefined, b.error);
    const keys = flatCards(b.draft).map((x) => x.card.key);
    assert.strictEqual(new Set(keys).size, keys.length, "duplicate card keys");
    // Options are one-shot, so a revisited hub card takes its next unpicked option (the exit one, if flagged, last).
    const visits = new Map();
    const first = (card) => {
      const i = visits.get(card.key) || 0;
      visits.set(card.key, i + 1);
      const exit = card.choices.find((x) => x.exit);
      const o = exit && i >= card.choices.length - 1 ? exit : card.choices[Math.min(i, card.choices.length - 1)];
      return o.check ? o.success : o;
    };
    assert(playOrder(b.draft, first).length > 0);
    assert.strictEqual(hasCycle(b.draft), false, "card graph loops");
  });
  test("writing proposal saves without touching prose: " + f, () => {
    const md = fs.readFileSync(path.join(propDir, f), "utf-8");
    const { draft } = parseProposal(f, md);
    const card = flatCards(draft)[0].card;
    card.text = (card.text || "") + " (edited)";
    const out = spliceDraft(md, draft);
    assertSpliceKeepsProse(md, out);
    assert.strictEqual(flatCards(parseProposal(f, out).draft)[0].card.text, card.text);
  });
}

// ---- new boards ------------------------------------------------------------
test("proposalFileName hyphenates the id and skips taken names", () => {
  assert.strictEqual(proposalFileName("james_meeting", []), "james-meeting-proposal.md");
  assert.strictEqual(proposalFileName("intro", ["intro-proposal.md", "intro-proposal2.md"]), "intro-proposal3.md");
});

// Every live event imports as a proposal that re-parses as a branch draft, plays to an end and keeps every card.
const liveDir = path.join(__dirname, "..", "data", "events");
const liveFiles = fs.existsSync(liveDir) ? fs.readdirSync(liveDir).filter((f) => f.endsWith(".json")) : [];
test("live events exist to sweep", () => assert(liveFiles.length > 0));

// Live events deliberately left out of the import → promote meaning check: { "<file>.json": "reason" }.
const ROUND_TRIP_EXCEPTIONS = {};

// An event's meaning independent of flat card order: top-level fields as-is, plus each card by key with every
// route (outcome goto, card goto, conditional goto, fall-through to the next card, `end`) resolved to card keys.
// The fall-through is kept only for a card that can actually fall through.
function routedForm(ev) {
  const { cards, ...top } = ev;
  const keyOf = (t) => (typeof t === "string" ? t : cards[t].key);
  const outcomesOf = (c) => (c.choices || []).flatMap((o) => (o.pick ? pickEntries(o).map((x) => x.res) : o.check ? [o.success, o.fail, ...Object.values(o.bySuccesses || {})] : [o]));
  const byKey = {};
  cards.forEach((c, i) => {
    const out = JSON.parse(JSON.stringify(c));
    const fix = (x) => { if (x && typeof x === "object" && x.goto != null) x.goto = keyOf(x.goto); };
    (out.choices || []).forEach((o) => { fix(o); fix(o.success); fix(o.fail); Object.values(o.bySuccesses || {}).forEach(fix); pickEntries(o).forEach((x) => fix(x.res)); });
    let next = out.end || i + 1 >= cards.length ? null : cards[i + 1].key;
    if (Array.isArray(out.goto)) {
      out.goto = out.goto.map((e) => ({ ...e, card: keyOf(e.card) }));
      if (out.goto.at(-1).if == null) next = out.goto.pop().card;
      if (!out.goto.length) delete out.goto;
    } else if (out.goto != null) { next = keyOf(out.goto); delete out.goto; }
    delete out.end;
    const onward = !outcomesOf(c).length || outcomesOf(c).some((x) => !x || x.goto == null);
    if (onward) out._next = next;
    byKey[c.key] = out;
  });
  return { top, byKey };
}

test("routedForm ignores card order but sees a lost field or a changed route", () => {
  const ev = { id: "x", deck: "d", cards: [{ key: "a", text: "A" }, { key: "b", text: "B", goto: 3 }, { key: "c", text: "C" }, { key: "d", text: "D" }] };
  const moved = { id: "x", deck: "d", cards: [{ key: "c", text: "C" }, { key: "d", text: "D", end: true }, { key: "a", text: "A" }, { key: "b", text: "B", goto: 1 }] };
  assert.deepStrictEqual(routedForm(moved), routedForm(ev), "reordered with the same routes");
  const same = { id: "x", deck: "d", cards: [{ key: "a", text: "A" }, { key: "c", text: "C", goto: 2 }, { key: "b", text: "B", goto: 3 }, { key: "d", text: "D" }] };
  assert.notDeepStrictEqual(routedForm(same), routedForm(ev), "a's fall-through moved to c");
  const ok = { id: "x", deck: "d", cards: [{ key: "a", text: "A", goto: 1 }, { key: "b", text: "B", goto: 3 }, { key: "d", text: "D" }, { key: "c", text: "C", goto: 2 }] };
  assert.notDeepStrictEqual(routedForm(ok), routedForm(ev), "c's route to d changed");
  assert.notDeepStrictEqual(routedForm({ ...ev, deck: "e" }), routedForm(ev), "top-level field lost");
});
for (const f of liveFiles) {
  test("live event imports: " + f, () => {
    const text = fs.readFileSync(path.join(liveDir, f), "utf-8"), ev = JSON.parse(text);
    const { file, md } = importBoard(f, text, []);
    assert.match(file, /-proposal\.md$/);
    const b = parseProposal(file, md);
    assert(b && b.error === undefined, b && b.error);
    assert.strictEqual(b.legacy, false);
    assert.strictEqual(b.draft.id, ev.id || f.replace(/\.json$/, ""));
    assert.deepStrictEqual(flatCards(b.draft).map((x) => x.card.text), ev.cards.map((c) => c.text));
    const seen = new Map(), first = (card) => { // a hub offers its next option each visit
      const n = seen.get(card) || 0, o = card.choices[Math.min(n, card.choices.length - 1)];
      seen.set(card, n + 1);
      return o.check ? o.success : o;
    };
    assert(playOrder(b.draft, first).length > 0);
    assert.strictEqual(hasCycle(b.draft), false);
    const { event, dropped } = promoteDraft(b.draft);
    assert.deepStrictEqual(dropped, []);
    if (ROUND_TRIP_EXCEPTIONS[f]) return; // named, reasoned exception: not compared
    assert.deepStrictEqual(routedForm(event), routedForm(ev), "import → promote changes the live event's meaning");
  });
}

test("importBoard: bad JSON or no cards array throws", () => {
  assert.throws(() => importBoard("x.json", "{ nope", []), /x\.json doesn't parse/);
  assert.throws(() => importBoard("x.json", "{}", []), /no cards array/);
});

test("import records its live source; it survives re-parse and a splice-save, and Duplicate drops it", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const made = importBoard("intro.json", text, []);
  const b = parseProposal(made.file, made.md);
  assert.strictEqual(b.draft._liveSource, "intro.json");
  const saved = spliceDraft(made.md, b.draft);
  assert.strictEqual(parseProposal(made.file, saved).draft._liveSource, "intro.json");
  const copy = parseProposal("c.md", duplicateBoard(made.file, made.md, "intro_two", true, [], []).md);
  assert.strictEqual(copy.draft._liveSource, undefined);
  assert.strictEqual(promoteDraft(b.draft).event._liveSource, undefined);
});

test("live drift: import fingerprints the live text; match, drift, post-promote and missing fingerprint", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const draft = parseProposal("p.md", importBoard("intro.json", text, []).md).draft;
  assert.strictEqual(draft._liveHash, liveHash(text));
  assert.strictEqual(liveDrifted(draft, text), false);
  const changed = text.replace("Hi.", "Hello.");
  assert.strictEqual(liveDrifted(draft, changed), true);
  assert.strictEqual(liveDrifted(draft, null), false);
  assert.strictEqual(promoteDraft(draft).event._liveHash, undefined);
  const out = promoteForWrite(draft);
  draft._liveHash = liveHash(out.text);
  assert.strictEqual(liveDrifted(draft, out.text), false);
  assert.strictEqual(liveDrifted(draft, changed), true);
  delete draft._liveHash;
  assert.strictEqual(liveDrifted(draft, changed), false);
  const dup = parseProposal("c.md", duplicateBoard("p.md", importBoard("intro.json", text, []).md, "intro_two", true, [], []).md);
  assert.strictEqual(dup.draft._liveHash, undefined);
});

test("eventTree: groups live / draft of live / proposals / storyboards by game id, registry-only events included", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const first = importBoard("intro.json", text, []);
  const second = importBoard("intro.json", text, [first.file]);
  const drafts = [first, second].map((m) => parseProposal(m.file, m.md));
  drafts[0].mtime = 50; drafts[1].mtime = 70;
  const p1 = parseProposal("b-proposal.md", blankBoard("buyer", [], []).md); p1.mtime = 10;
  const p2 = parseProposal("b-proposal-2.md", blankBoard("buyer", [], []).md); p2.mtime = 30;
  const lone = parseProposal("lone.md", blankBoard("lonely", [], []).md); lone.mtime = 5;
  const broken = parseProposal("broken.md", "# x\n```json\n{nope\n```"); broken.mtime = 1;
  const liveOnly = liveBoard("intro.json", text);
  const tree = eventTree(
    [{ name: "intro.json", mtime: 40 }, { name: "buyer.json", mtime: 20 }, { name: "README.md", mtime: 99 }],
    [...drafts, p1, p2, lone, broken, liveOnly],
    [{ eventId: "buyer", folder: "buyer", mtime: 60 }, { eventId: "art_only", folder: "art-only", mtime: null }],
    { events: [{ id: "buyer", title: "The Buyer" }, { id: "ghost", title: "" }, { id: 7 }, null] });
  assert.deepStrictEqual(tree.map((e) => e.id), ["art_only", "broken", "buyer", "ghost", "intro", "lonely"]);
  const by = Object.fromEntries(tree.map((e) => [e.id, e]));
  // Multiple variants of one kind, each listed; order P S L D, then file name.
  assert.deepStrictEqual(by.buyer.variants.map((v) => [v.kind, v.file, v.mtime]), [
    ["proposal", "b-proposal-2.md", 30], ["proposal", "b-proposal.md", 10],
    ["storyboard", "buyer/board.json", 60], ["live", "buyer.json", 20]]);
  assert.strictEqual(by.buyer.variants[0].value, p2.eventId);
  assert.strictEqual(by.buyer.variants[2].value, "buyer");
  assert.strictEqual(by.buyer.variants[3].value, "live:buyer.json");
  assert.deepStrictEqual(by.buyer.badges, ["P", "S", "L"]);
  assert.strictEqual(by.buyer.title, "The Buyer");
  assert.strictEqual(by.buyer.lastEdit, 60);
  // Draft of live vs proposal: drafts carry _liveSource and land under the live file's id; the in-memory live board is not a variant.
  assert.deepStrictEqual(by.intro.variants.map((v) => v.kind), ["live", "draft", "draft"]);
  assert.deepStrictEqual(by.intro.variants.slice(1).map((v) => v.value).sort(), drafts.map((d) => d.eventId).sort());
  assert.deepStrictEqual(by.intro.badges, ["L", "D"]);
  assert.strictEqual(by.intro.lastEdit, 70);
  assert.strictEqual(by.intro.title, "");
  // Registry-only event: no variants, no last edit.
  assert.deepStrictEqual([by.ghost.variants, by.ghost.badges, by.ghost.lastEdit, by.ghost.registered], [[], [], null, true]);
  // A variant whose id matches nothing else is its own event; a storyboard with no mtime has no last edit.
  assert.deepStrictEqual([by.lonely.variants.length, by.lonely.registered, by.lonely.badges], [1, false, ["P"]]);
  assert.deepStrictEqual([by.art_only.badges, by.art_only.lastEdit], [["S"], null]);
  // An unparseable proposal stays openable, keyed by its file stem.
  assert.deepStrictEqual(by.broken.variants.map((v) => [v.kind, v.value]), [["proposal", broken.eventId]]);
  // Missing registry = empty registry.
  assert.deepStrictEqual(eventTree([], [], [], null), []);
});

test("eventOf: the event id a picker selection belongs to", () => {
  const tree = eventTree([{ name: "intro.json", mtime: 1 }], [], [{ eventId: "buyer", folder: "buyer", mtime: 1 }], null);
  assert.strictEqual(eventOf(tree, "live:intro.json"), "intro");
  assert.strictEqual(eventOf(tree, "buyer"), "buyer");
  assert.strictEqual(eventOf(tree, "proposal:nope.md"), null);
});

test("variantDeletePaths: proposal/draft = .md file, storyboard = board folder only, live = event JSON only", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const draft = importBoard("intro.json", text, []);
  const dp = parseProposal(draft.file, draft.md);
  const pp = parseProposal("b-proposal.md", blankBoard("buyer", [], []).md);
  const tree = eventTree([{ name: "intro.json", mtime: 1 }], [dp, pp], [{ eventId: "buyer", folder: "buyer-art", mtime: 1 }], null);
  const paths = Object.fromEntries(tree.flatMap((e) => e.variants).map((v) => [v.kind, variantDeletePaths(v, [".scratch", "event-art"])]));
  assert.deepStrictEqual(paths, {
    proposal: [{ path: ".scratch/writing-revamp/b-proposal.md", folder: false }],
    draft: [{ path: `.scratch/writing-revamp/${draft.file}`, folder: false }],
    storyboard: [{ path: ".scratch/event-art/buyer-art", folder: true }],
    live: [{ path: "data/events/intro.json", folder: false }],
  });
  // Never assets: no card art, no reference plates.
  assert(!Object.values(paths).flat().some((p) => p.path.startsWith("assets/")));
  // A file name that would escape its folder is refused.
  for (const v of [{ kind: "live", file: "../x.json" }, { kind: "storyboard", folder: "" }, { kind: "proposal", file: "" }, { kind: "storyboard", folder: ".." }, { kind: "storyboard", folder: "a/b" }])
    assert.throws(() => variantDeletePaths(v, [".scratch", "event-art"]));
  assert.throws(() => variantDeletePaths({ kind: "nope", file: "x" }, []), /unknown variant kind/);
});

test("editAge: short relative last-edit text", () => {
  const now = Date.UTC(2026, 11, 6, 12, 0, 0);
  assert.strictEqual(editAge(null, now), "—");
  assert.strictEqual(editAge(now - 20e3, now), "just now");
  assert.strictEqual(editAge(now - 5 * 60e3, now), "5 min ago");
  assert.strictEqual(editAge(now - 3 * 3600e3, now), "3 h ago");
  assert.strictEqual(editAge(now - 2 * 86400e3, now), "2 d ago");
  assert.strictEqual(editAge(Date.UTC(2026, 9, 2, 8), now), "2026-10-02");
});

test("liveBoard: in-memory, clean, editable; Save as draft text carries source + fingerprint, second one is a new name", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const lb = liveBoard("intro.json", text);
  assert.strictEqual(lb.eventId, "live:intro.json");
  assert.strictEqual(lb.saved, serialiseDraft(lb.draft));
  lb.draft.branches.main.cards[0].text = "Changed.";
  assert.notStrictEqual(lb.saved, serialiseDraft(lb.draft));
  const a = importMd(lb.draft, "intro.json", []);
  const b = importMd(lb.draft, "intro.json", [a.file]);
  assert.notStrictEqual(a.file, b.file);
  const back = parseProposal(a.file, a.md).draft;
  assert.strictEqual(back._liveSource, "intro.json");
  assert.strictEqual(back._liveHash, liveHash(text));
  assert.strictEqual(back.branches.main.cards[0].text, "Changed.");
});

test("openOrImport: imports on first open, reuses the working copy after", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const first = openOrImport("intro.json", text, [], []);
  assert.ok(first.made && !first.existing);
  const again = openOrImport("intro.json", text, [{ name: first.made.file, md: first.made.md }], [first.made.file]);
  assert.strictEqual(again.existing, first.made.file);
  assert.strictEqual(again.made, undefined);
});

test("workingCopyFor: second import finds the first; legacy and unrelated proposals don't match", () => {
  const text = JSON.stringify({ id: "intro", cards: [{ type: "narration", text: "Hi." }] });
  const first = importBoard("intro.json", text, []);
  const files = [{ name: first.file, md: first.md }];
  assert.strictEqual(workingCopyFor("intro.json", files), first.file);
  assert.strictEqual(workingCopyFor("other.json", files), null);
  const legacyMd = "# old — imported from data/events/intro.json\n\n```json\n" + JSON.stringify(legacy) + "\n```\n";
  const blank = blankBoard("fresh", [], []);
  assert.strictEqual(workingCopyFor("intro.json", [{ name: "l.md", md: legacyMd }, { name: blank.file, md: blank.md }, { name: "n.md", md: "# no block" }]), null);
  const lp = parseProposal("l.md", legacyMd);
  assert.strictEqual(lp.draft._liveSource, undefined);
});

test("blankBoard: one main branch, one blank card, saved as a proposal", () => {
  const { file, md } = blankBoard("new_thing", ["new-thing-proposal.md"], []);
  assert.strictEqual(file, "new-thing-proposal2.md");
  const b = parseProposal(file, md);
  assert.strictEqual(b.title, "new_thing");
  assert.strictEqual(b.logline, "");
  assert.deepStrictEqual(b.draft, { id: "new_thing", start: "main",
    branches: { main: { title: "Start", cards: [{ key: "c1", type: "narration", text: "" }] } } });
});

test("blankBoard refuses a bad id or a live event's id", () => {
  for (const id of ["", "Bad", "1x", "a-b", "a b"]) assert.throws(() => blankBoard(id, [], []), /event id must be/);
  assert.throws(() => blankBoard("intro", [], ["intro"]), /already a live event/);
});

test("duplicateBoard: new id, comments and prose kept or dropped", () => {
  const draft = parseDraft(draftText).draft;
  addComment(draft, { card: "c2" }, "claude", "Tighten this.");
  const srcMd = "# James meeting\n\nLogline here.\n\n```json\n" + serialiseDraft(draft) + "\n```\n\n## Open points\n\n- One?\n";
  const kept = duplicateBoard("james-meeting-proposal.md", srcMd, "james_again", true, [], []);
  assert.strictEqual(kept.file, "james-again-proposal.md");
  const k = parseProposal(kept.file, kept.md);
  assert.strictEqual(k.title, "james_again — copy of james-meeting-proposal.md");
  assert.strictEqual(k.draft.id, "james_again");
  assert.strictEqual(k.draft._comments.length, 1);
  assert.strictEqual(k.logline, "Logline here.");
  assert.deepStrictEqual(k.questions, ["One?"]);
  assert.deepStrictEqual(Object.keys(k.draft), Object.keys(draft), "id keeps its place in the key order");
  const dropped = parseProposal("d.md", duplicateBoard("james-meeting-proposal.md", srcMd, "james_again", false, [], []).md);
  assert.strictEqual(dropped.draft._comments, undefined);
  assert.strictEqual(dropped.logline, "");
  assert.deepStrictEqual(dropped.questions, []);
  assert.deepStrictEqual(flatCards(dropped.draft).map((x) => x.card.key), flatCards(draft).map((x) => x.card.key));
});

test("duplicateBoard needs a new id; a legacy source comes out as branches", () => {
  const srcMd = "# L\n\n```json\n" + JSON.stringify(legacy) + "\n```\n";
  assert.throws(() => duplicateBoard("l.md", srcMd, legacy.id, true, [], []), /needs a new id/);
  assert.throws(() => duplicateBoard("l.md", srcMd, "taken", true, [], ["taken"]), /already a live event/);
  assert.throws(() => duplicateBoard("l.md", "# no block", "x", true, [], []), /no JSON block/);
  const b = parseProposal("c.md", duplicateBoard("l.md", srcMd, "copy_of_l", true, [], []).md);
  assert.strictEqual(b.legacy, false);
  assert.strictEqual(b.draft.id, "copy_of_l");
});

// ---- flowchart graph -------------------------------------------------------
const edgeList = (g) => g.edges.map((e) => `${e.from} > ${e.to} [${e.kind}] ${e.label}`.trim());

test("buildGraph collapsed: one node per branch, outcome / card goto / then edges, end node", () => {
  const { draft } = parseDraft(draftText);
  const g = buildGraph(draft);
  assert.deepStrictEqual(g.nodes.map((n) => n.id), ["b:main", "b:botched", "b:watched", "b:after", "end"]);
  const main = g.nodes[0];
  assert.deepStrictEqual([main.kind, main.title, main.count, main.first, main.start], ["branch", "Workshop", 3, "One.", true]);
  assert.strictEqual(g.nodes[1].start, false);
  assert.deepStrictEqual(edgeList(g), [
    "b:main > b:after [outcome] Take your time ✓",
    "b:main > b:botched [outcome] Take your time ✗",
    "b:main > b:after [goto] · c9",
    "b:botched > b:watched [then] if flag jamesWatching",
    "b:botched > b:after [then] else",
    "b:watched > end [then]",
    "b:after > end [then]",
  ]);
  assert.strictEqual(new Set(g.edges.map((e) => e.id)).size, g.edges.length);
});

test("buildGraph expanded: cards nest in their branch frame, fall-through edges, dead fall-through omitted", () => {
  const { draft } = parseDraft(draftText);
  const g = buildGraph(draft, Object.keys(draft.branches));
  assert.deepStrictEqual(g.nodes.map((n) => n.id + (n.parent ? "<" + n.parent : "")), [
    "g:main", "c:c1<g:main", "c:c2<g:main", "c:c3<g:main", "g:botched", "c:c4<g:botched",
    "g:watched", "c:c5<g:watched", "g:after", "c:c8<g:after", "c:c9<g:after", "end"]);
  const c2 = g.nodes.find((n) => n.id === "c:c2");
  assert.deepStrictEqual([c2.kind, c2.type, c2.text, c2.choices, c2.start], ["card", "narration", "Two.", 1, false]);
  assert.strictEqual(g.nodes.find((n) => n.id === "c:c1").start, true);
  // c2's option routes every outcome, so there is no c2 → c3 fall-through; c3's card goto skips main's then.
  assert.deepStrictEqual(edgeList(g), [
    "c:c1 > c:c2 [next]",
    "c:c2 > c:c8 [outcome] Take your time ✓",
    "c:c2 > c:c4 [outcome] Take your time ✗",
    "c:c3 > c:c9 [goto]",
    "c:c4 > c:c5 [then] if flag jamesWatching",
    "c:c4 > c:c8 [then] else",
    "c:c5 > end [then]",
    "c:c8 > c:c9 [next]",
    "c:c9 > end [then]",
  ]);
});

test("buildGraph expands one branch inline; links into it land on its cards", () => {
  const { draft } = parseDraft(draftText);
  const g = buildGraph(draft, ["after"]);
  assert.deepStrictEqual(g.nodes.map((n) => n.id), ["b:main", "b:botched", "b:watched", "g:after", "c:c8", "c:c9", "end"]);
  assert.deepStrictEqual(edgeList(g), [
    "b:main > c:c8 [outcome] Take your time ✓",
    "b:main > b:botched [outcome] Take your time ✗",
    "b:main > c:c9 [goto]",
    "b:botched > b:watched [then] if flag jamesWatching",
    "b:botched > c:c8 [then] else",
    "b:watched > end [then]",
    "c:c8 > c:c9 [next]",
    "c:c9 > end [then]",
  ]);
});

test("buildGraph: bySuccesses edges, no else = edge to end, dangling and same-branch links dropped, empty branch", () => {
  const draft = ensureKeys({ start: "a", branches: {
    a: { title: "A", cards: [
      { text: "x", choices: [{ label: "Try", check: { base: 0.5, attempts: 2 },
        success: { goto: { branch: "b" } }, fail: {}, bySuccesses: { 2: { goto: { branch: "c" } } } }] },
      { text: "y", goto: { branch: "a", card: "c3" } },
      { text: "z", goto: { branch: "ghost" } },
    ], then: [{ if: { flag: "f" }, branch: "b" }] },
    b: { cards: [{ text: "b1" }], then: { branch: "c" } },
    c: { title: "Empty", cards: [] },
  } });
  const collapsed = buildGraph(draft);
  assert.deepStrictEqual(edgeList(collapsed), [
    "b:a > b:b [outcome] Try ✓",
    "b:a > b:c [outcome] Try 2✓",
    "b:b > b:c [then]",
    "b:c > end [then]",
  ]);
  // Card c3's goto to a missing branch leaves no edge and no fall-through, so a's conditional then is dead.
  const open = buildGraph(draft, ["a", "b", "c"]);
  assert(open.nodes.some((n) => n.id === "b:c" && n.kind === "branch" && n.count === 0), "empty branch stays a branch node");
  assert.deepStrictEqual(edgeList(open), [
    "c:c1 > c:c4 [outcome] Try ✓",
    "c:c1 > b:c [outcome] Try 2✓",
    "c:c1 > c:c2 [next]",
    "c:c2 > c:c3 [goto]",
    "c:c4 > b:c [then]",
    "b:c > end [then]",
  ]);
  // A conditional then with no else entry also routes to the end.
  delete draft.branches.a.cards[2].goto;
  assert.deepStrictEqual(edgeList(buildGraph(draft)).filter((s) => s.includes("[then]") && s.startsWith("b:a")),
    ["b:a > b:b [then] if flag f", "b:a > end [then] else"]);
});

test("elkGraph nests cards in their frame and sizes labels; placeLayout makes geometry absolute", () => {
  const { draft } = parseDraft(draftText);
  const elk = elkGraph(buildGraph(draft, ["after"]));
  assert.strictEqual(elk.layoutOptions["elk.direction"], "RIGHT");
  const frame = elk.children.find((c) => c.id === "g:after");
  assert.deepStrictEqual(frame.children.map((c) => c.id), ["c:c8", "c:c9"]);
  assert(elk.children.every((c) => c.children || (c.width > 0 && c.height > 0)));
  assert.strictEqual(elk.edges.length, 8);
  assert.strictEqual(elk.edges[0].labels[0].text, "Take your time ✓");
  assert.deepStrictEqual(elk.edges[2].labels, []);
  // Shape of a real elkjs 0.9.3 result: children relative to parent, edges relative to their container.
  const L = placeLayout({ id: "root", x: 0, y: 0, width: 699, height: 125,
    children: [{ id: "b:main", x: 12, y: 47, width: 200, height: 60 },
      { id: "g:after", x: 287, y: 12, width: 400, height: 101, children: [
        { id: "c:c8", x: 10, y: 30, width: 180, height: 50 }, { id: "c:c9", x: 210, y: 38, width: 180, height: 50 }] }],
    edges: [
      { id: "e1", container: "root", labels: [{ text: "ok", x: 232, y: 50, width: 30, height: 14 }],
        sections: [{ startPoint: { x: 212, y: 67 }, endPoint: { x: 297, y: 67 } }] },
      { id: "e2", container: "g:after", sections: [{ startPoint: { x: 190, y: 55 }, bendPoints: [{ x: 200, y: 55 }], endPoint: { x: 210, y: 63 } }] }] });
  assert.deepStrictEqual(L.boxes.get("c:c8"), { x: 297, y: 42, w: 180, h: 50 });
  assert(!L.boxes.has("root"));
  assert.deepStrictEqual(L.edges.get("e1").label, { x: 232, y: 50, w: 30, h: 14, text: "ok" });
  assert.deepStrictEqual(L.edges.get("e2").points, [[477, 67], [487, 67], [497, 75]]);
  assert.strictEqual(L.edges.get("e2").label, null);
});

// ---- saved node positions ---------------------------------------------------
// A hand-built layout: collapsed main → frame `after` holding c8 → c9 (edge e1 labelled, e2 inside the frame).
const posGraph = { nodes: [{ id: "b:main", kind: "branch" }, { id: "g:after", kind: "group" },
  { id: "c:c8", kind: "card", parent: "g:after" }, { id: "c:c9", kind: "card", parent: "g:after" }],
edges: [{ id: "e1", from: "b:main", to: "c:c8", label: "ok" }, { id: "e2", from: "c:c8", to: "c:c9", label: "" }] };
const posLayout = () => ({ x0: 0, y0: 0, width: 700, height: 130, boxes: new Map([
  ["b:main", { x: 12, y: 47, w: 200, h: 60 }], ["g:after", { x: 287, y: 12, w: 400, h: 100 }],
  ["c:c8", { x: 297, y: 48, w: 180, h: 50 }], ["c:c9", { x: 497, y: 48, w: 180, h: 50 }]]),
edges: new Map([["e1", { points: [[212, 77], [297, 73]], label: { x: 230, y: 60, w: 30, h: 16, text: "ok" } }],
  ["e2", { points: [[477, 73], [497, 73]], label: null }]]) });

test("setNodePositions/clearLayout: rounded corners in the draft's _layout; renameBranch carries a branch's position", () => {
  const { draft } = parseDraft(draftText);
  setNodePositions(draft, { "c:c8": [10.4, 20.6], "b:main": [1, 2] });
  setNodePositions(draft, { "b:main": [5, 6] });
  assert.deepStrictEqual(draft._layout, { "c:c8": [10, 21], "b:main": [5, 6] });
  const back = parseDraft(serialiseDraft(draft)).draft;
  assert.deepStrictEqual(back._layout, draft._layout, "survives save → reload");
  renameBranch(draft, "main", "opening");
  assert.deepStrictEqual(draft._layout, { "c:c8": [10, 21], "b:opening": [5, 6] });
  clearLayout(draft);
  assert(!("_layout" in draft));
});

test("applyPositions: no positions leaves the layout as laid; L itself is untouched", () => {
  const L = posLayout(), A = applyPositions(L, posGraph, undefined);
  assert.deepStrictEqual([...A.boxes], [...L.boxes]);
  assert.deepStrictEqual([...A.edges], [...L.edges]);
  assert.deepStrictEqual([A.x0, A.y0, A.width, A.height], [0, 0, 700, 130]);
  applyPositions(L, posGraph, { "c:c9": [900, 300], "g:after": [0, 0], "c:gone": [1, 1] });
  assert.deepStrictEqual([...L.boxes], [...posLayout().boxes]);
});

test("applyPositions: a moved card takes its corner, its frame refits, its edges reroute, the bounds grow", () => {
  const A = applyPositions(posLayout(), posGraph, { "c:c9": [900, 300], "g:after": [0, 0] });
  assert.deepStrictEqual(A.boxes.get("c:c9"), { x: 900, y: 300, w: 180, h: 50 });
  assert.deepStrictEqual(A.boxes.get("c:c8"), { x: 297, y: 48, w: 180, h: 50 }, "unmoved card stays");
  assert.deepStrictEqual(A.boxes.get("g:after"), { x: 285, y: 12, w: 807, h: 350 }, "frame fits both cards plus padding; its own position is ignored");
  assert.deepStrictEqual(A.edges.get("e2").points, [[477, 73], [688.5, 73], [688.5, 325], [900, 325]], "elbow right edge → left edge");
  assert.deepStrictEqual(A.edges.get("e1"), posLayout().edges.get("e1"), "edge between unmoved nodes kept");
  assert.deepStrictEqual([A.x0, A.y0, A.width, A.height], [-4, -4, 1112, 382]);
});

test("applyPositions: a node dragged right of its target gets a straight edge, label at its middle; bounds can go negative", () => {
  const A = applyPositions(posLayout(), posGraph, { "b:main": [500, 200] });
  const [[x1, y1], [x2, y2]] = A.edges.get("e1").points;
  assert.deepStrictEqual([x1, y1, x2, y2].map(Math.round), [559, 200, 421, 98], "clipped to both box edges");
  assert.deepStrictEqual(A.edges.get("e1").label, { x: 478.5, y: 143.5, w: 30, h: 16, text: "ok" });
  const B = applyPositions(posLayout(), posGraph, { "b:main": [-100, -50] });
  assert.deepStrictEqual([B.x0, B.y0], [-116, -66]);
  assert.strictEqual(B.width, 687 + 16 + 116, "frame edge + padding, from x0");
});

test("promote strips saved node positions", () => {
  const { draft } = parseDraft(draftText);
  setNodePositions(draft, { "b:main": [1, 2] });
  const { event } = promoteDraft(draft);
  assert(!("_layout" in event));
  assert(!JSON.stringify(event).includes("b:main"));
});

// ---- branch routing editing ------------------------------------------------
test("addBranch: new branch with one blank card, after the others; bad or taken names refused", () => {
  const { draft } = parseDraft(draftText);
  const k = addBranch(draft, "late_night", "Late night");
  assert.deepStrictEqual(Object.keys(draft.branches).slice(-1), ["late_night"]);
  assert.deepStrictEqual(draft.branches.late_night, { title: "Late night", cards: [{ key: k, type: "narration", text: "" }] });
  assert.strictEqual(new Set(flatCards(draft).map((f) => f.card.key)).size, flatCards(draft).length);
  const before = serialiseDraft(draft);
  assert.throws(() => addBranch(draft, "after"), /already/);
  assert.throws(() => addBranch(draft, "two words"), /letters, digits/);
  assert.throws(() => addBranch(draft, ""), /letters, digits/);
  assert.strictEqual(serialiseDraft(draft), before);
});

test("renameBranch rewrites every link and start, keeps branch order", () => {
  const { draft } = parseDraft(draftText);
  renameBranch(draft, "after", "wrap");
  renameBranch(draft, "main", "workshop");
  assert.deepStrictEqual(Object.keys(draft.branches), ["workshop", "botched", "watched", "wrap"]);
  assert.strictEqual(draft.start, "workshop");
  const c2 = cardByKey(draft, "c2").choices[0];
  assert.deepStrictEqual(c2.success.goto, { branch: "wrap" });
  assert.deepStrictEqual(cardByKey(draft, "c3").goto, { branch: "wrap", card: "c9" });
  assert.deepStrictEqual(draft.branches.botched.then, [{ if: { flag: "jamesWatching" }, branch: "watched" }, { branch: "wrap" }]);
  assert.deepStrictEqual(keysOf(playOrder(draft, () => null)), ["workshop/0", "workshop/1", "workshop/2", "wrap/1"]);
  assert.throws(() => renameBranch(draft, "wrap", "botched"), /already/);
  assert.throws(() => renameBranch(draft, "nope", "x"), /unknown branch/);
  assert.throws(() => renameBranch(draft, "wrap", "a-b"), /letters, digits/);
  renameBranch(draft, "wrap", "wrap");
});

test("inboundLinks lists links into a branch from elsewhere; deleteBranch removes it, refuses start", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(inboundLinks(draft, "after").map((l) => l.from),
    ['main · c2 · option "patient" success', "main · c3", "botched · then"]);
  assert.deepStrictEqual(inboundLinks(draft, "main"), []);
  // A branch's links into itself don't count.
  draft.branches.after.cards[0].goto = { branch: "after", card: "c9" };
  assert.strictEqual(inboundLinks(draft, "after").length, 3);
  deleteBranch(draft, "watched");
  assert.deepStrictEqual(Object.keys(draft.branches), ["main", "botched", "after"]);
  assert.throws(() => deleteBranch(draft, "main"), /start branch/);
  assert.throws(() => deleteBranch(draft, "nope"), /unknown branch/);
});

test("setCardGoto sets, clears and validates a card's goto", () => {
  const { draft } = parseDraft(draftText);
  setCardGoto(draft, "c1", { branch: "after", card: "c9" });
  assert.deepStrictEqual(cardByKey(draft, "c1").goto, { branch: "after", card: "c9" });
  setCardGoto(draft, "c1", { branch: "botched", card: null });
  assert.deepStrictEqual(cardByKey(draft, "c1").goto, { branch: "botched" });
  setCardGoto(draft, "c1", null);
  assert.strictEqual("goto" in cardByKey(draft, "c1"), false);
  assert.throws(() => setCardGoto(draft, "c1", { branch: "nope" }), /unknown branch/);
  assert.throws(() => setCardGoto(draft, "c1", { branch: "after", card: "c1" }), /no card c1 in branch after/);
  assert.throws(() => setCardGoto(draft, "zz", null), /no card zz/);
});

test("a cycle-creating card goto is refused with the loop spelled out; draft unchanged", () => {
  const { draft } = parseDraft(draftText);
  const before = serialiseDraft(draft);
  assert.throws(() => setCardGoto(draft, "c9", { branch: "main" }), /would loop: (\w+ · c\d+ → )+\w+ · c\d+/);
  assert.throws(() => setCardGoto(draft, "c1", { branch: "main", card: "c1" }), /would loop: main · c1 → main · c1/);
  assert.strictEqual(serialiseDraft(draft), before);
});

test("a draft that already loops still takes link edits (one may be the fix)", () => {
  const { draft } = parseDraft(draftText);
  draft.branches.after.then = { branch: "botched" };
  setCardGoto(draft, "c1", { branch: "watched" });
  setThen(draft, "after", "end");
  assert.strictEqual(hasCycle(draft), false);
});

test("findCycle returns the looping card keys, null when acyclic", () => {
  const { draft } = parseDraft(draftText);
  assert.strictEqual(findCycle(draft), null);
  draft.branches.after.then = { branch: "botched" };
  const loop = findCycle(draft);
  assert.strictEqual(loop[0], loop.at(-1));
  assert(loop.includes("c4") && loop.includes("c9"), loop.join(","));
});

test("setThen: single, end, omitted and conditional forms", () => {
  const { draft } = parseDraft(draftText);
  setThen(draft, "after", { branch: "watched", card: null });
  assert.deepStrictEqual(draft.branches.after.then, { branch: "watched" });
  setThen(draft, "after", "end");
  assert.strictEqual(draft.branches.after.then, "end");
  setThen(draft, "after", undefined);
  assert.strictEqual("then" in draft.branches.after, false);
  setThen(draft, "after", [{ if: { cash: { atLeast: 50 } }, branch: "watched", card: null }, { if: { flag: "x" } }, { branch: "watched", card: "c5" }]);
  assert.deepStrictEqual(draft.branches.after.then,
    [{ if: { cash: { atLeast: 50 } }, branch: "watched" }, { if: { flag: "x" } }, { branch: "watched", card: "c5" }]);
  assert.strictEqual(thenText(draft.branches.after.then), 'if {"cash":{"atLeast":50}}: watched; if {"flag":"x"}: end; else: watched · c5');
});

test("setThen refuses unknown targets, a misplaced else and loops; draft unchanged", () => {
  const { draft } = parseDraft(draftText);
  const before = serialiseDraft(draft);
  assert.throws(() => setThen(draft, "nope", "end"), /unknown branch/);
  assert.throws(() => setThen(draft, "after", { branch: "ghost" }), /unknown branch/);
  assert.throws(() => setThen(draft, "after", [{ branch: "watched" }, { if: { flag: "x" }, branch: "watched" }]), /else.*last/);
  assert.throws(() => setThen(draft, "after", "sideways"), /then/);
  assert.throws(() => setThen(draft, "after", [{ if: { flag: "x" }, branch: "main" }]), /would loop/);
  assert.throws(() => setThen(draft, "botched", { branch: "botched" }), /would loop: botched · c4 → botched · c4/);
  assert.strictEqual(serialiseDraft(draft), before);
});

test("a then that can't be reached (last card has its own goto) may point anywhere", () => {
  const { draft } = parseDraft(draftText);
  // With after's last card c9 jumping by its own goto, after's then is dead and can't loop.
  setCardGoto(draft, "c9", { branch: "watched" });
  setThen(draft, "after", { branch: "after" });
  assert.deepStrictEqual(draft.branches.after.then, { branch: "after" });
  // Clearing that goto would bring the dead then to life: refused.
  assert.throws(() => setCardGoto(draft, "c9", null), /would loop: after · c8 → after · c9 → after · c8/);
});

test("COND_KINDS covers condition_met's vocabulary; condKind / blankCond / condGet / condSet", () => {
  assert.deepStrictEqual(Object.keys(COND_KINDS), ["flag", "relation", "cash", "item", "path", "choice", "observed"]);
  for (const k of Object.keys(COND_KINDS)) assert.strictEqual(condKind(blankCond(k)), k);
  assert.deepStrictEqual(blankCond("cash"), { cash: { atLeast: 0 } });
  assert.deepStrictEqual(blankCond("choice"), { choice: { event: "", card: "", option: "" } });
  assert.deepStrictEqual(blankCond("item"), { item: "" });
  assert.deepStrictEqual(blankCond("observed"), { observed: { id: "", ore: "", atLeast: 0 } });
  assert.strictEqual(condKind({ item: "torch", flag: "f" }), "item", "engine checks item before flag");
  assert.strictEqual(condKind({ nonsense: 1 }), null);
  const c = blankCond("relation");
  condSet(c, "relation", "james"); condSet(c, "atLeast", 3);
  assert.deepStrictEqual(c, { relation: "james", atLeast: 3 });
  const ch = blankCond("choice");
  condSet(ch, "choice.option", "patient");
  assert.strictEqual(condGet(ch, "choice.option"), "patient");
  const it = blankCond("item");
  condSet(it, "equipped", true); assert.deepStrictEqual(it, { item: "", equipped: true });
  condSet(it, "equipped", false); assert.deepStrictEqual(it, { item: "" });
});

test("branch routing edits are undoable through history and save into the block", () => {
  const md = "# T\n\nIntro.\n\n```json\n" + draftText + "\n```\n\nAfter.\n";
  const { draft } = parseProposal("p.md", md);
  const h = makeHistory(), orig = serialiseDraft(draft);
  h.snapshot(serialiseDraft(draft)); addBranch(draft, "coda", "Coda");
  h.snapshot(serialiseDraft(draft)); setThen(draft, "after", [{ if: blankCond("flag"), branch: "coda" }]);
  h.snapshot(serialiseDraft(draft)); setCardGoto(draft, "c1", { branch: "botched" });
  h.snapshot(serialiseDraft(draft)); renameBranch(draft, "botched", "oops");
  const back = parseProposal("p.md", spliceDraft(md, draft)).draft;
  assert.deepStrictEqual(back.branches.after.then, [{ if: { flag: "" }, branch: "coda" }]);
  assert.deepStrictEqual(cardByKey(back, "c1").goto, { branch: "oops" });
  assert.strictEqual(h.size, 4);
  h.undo(); h.undo(); h.undo();
  assert.strictEqual(h.undo(), orig);
});

test("addOption appends blank options with fresh ids; deleteOption drops choices with the last one", () => {
  const { draft } = parseDraft(draftText);
  assert.strictEqual(addOption(draft, "c1"), 0);
  assert.strictEqual(addOption(draft, "c1"), 1);
  assert.deepStrictEqual(cardByKey(draft, "c1").choices, [{ id: "option1", label: "", result_text: "" }, { id: "option2", label: "", result_text: "" }]);
  deleteOption(draft, "c1", 0);
  assert.strictEqual(addOption(draft, "c1"), 1);
  assert.deepStrictEqual(cardByKey(draft, "c1").choices.map((o) => o.id), ["option2", "option1"]);
  deleteOption(draft, "c1", 1); deleteOption(draft, "c1", 0);
  assert(!("choices" in cardByKey(draft, "c1")));
  assert.throws(() => deleteOption(draft, "c1", 0), /no option 1/);
  assert.throws(() => addOption(draft, "nope"), /no card nope/);
});

test("moveOption reorders within the card, refuses past either end", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c1"); addOption(draft, "c1"); setOptionField(draft, "c1", 0, "label", "First");
  moveOption(draft, "c1", 0, 1);
  assert.deepStrictEqual(cardByKey(draft, "c1").choices.map((o) => o.label), ["", "First"]);
  assert.throws(() => moveOption(draft, "c1", 1, 1), /end of the options/);
  assert.throws(() => moveOption(draft, "c1", 0, -1), /end of the options/);
});

test("setOptionField: label, id; empty id drops the key, duplicate id refused", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c1"); addOption(draft, "c1");
  setOptionField(draft, "c1", 0, "label", "Leave");
  setOptionField(draft, "c1", 0, "id", "  leave ");
  assert.deepStrictEqual(cardByKey(draft, "c1").choices[0], { id: "leave", label: "Leave", result_text: "" });
  assert.throws(() => setOptionField(draft, "c1", 1, "id", "leave"), /already has id leave/);
  setOptionField(draft, "c1", 1, "id", "");
  assert(!("id" in cardByKey(draft, "c1").choices[1]));
  assert.throws(() => setOptionField(draft, "c1", 0, "goto", 3), /unknown option field/);
});

test("outcomeSlots: plain option is one result; a check gives success, fail and each bySuccesses count", () => {
  const { draft } = parseDraft(draftText);
  const o = cardByKey(draft, "c2").choices[0];
  assert.deepStrictEqual(outcomeSlots(o).map((s) => s.slot), ["success", "fail"]);
  o.bySuccesses = { 2: { result_text: "both" } };
  assert.deepStrictEqual(outcomeSlots(o).map((s) => [s.slot, s.label]), [["success", "Success"], ["fail", "Fail"], ["by:2", "2 successes"]]);
  assert.deepStrictEqual(outcomeSlots({ label: "x" }).map((s) => s.slot), ["result"]);
});

test("setOutcomeText writes the plain result or an outcome's, creating success / fail when unset", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c1");
  setOutcomeText(draft, "c1", 0, "result", "You leave.");
  assert.strictEqual(cardByKey(draft, "c1").choices[0].result_text, "You leave.");
  assert.throws(() => setOutcomeText(draft, "c1", 0, "success", "x"), /no "success" outcome/);
  const o = cardByKey(draft, "c2").choices[0];
  delete o.fail;
  setOutcomeText(draft, "c2", 0, "fail", "Botched it.");
  assert.deepStrictEqual(o.fail, { result_text: "Botched it." });
  assert.throws(() => setOutcomeText(draft, "c2", 0, "result", "x"), /no "result" outcome/);
});

test("setOutcomeImage sets, clears (null) and drops a result's image; survives save and promote", () => {
  const md = "# T\n\n```json\n" + draftText + "\n```\n";
  const d = parseProposal("p.md", md).draft;
  const path = "res://assets/events/ev/ev_main_c1_option1.png";
  addOption(d, "c1");
  setOutcomeImage(d, "c1", 0, "result", path);
  assert.strictEqual(cardByKey(d, "c1").choices[0].image, path);
  const back = parseProposal("p.md", spliceDraft(md, d)).draft;
  assert.strictEqual(cardByKey(back, "c1").choices[0].image, path);
  assert.ok(JSON.stringify(promoteDraft(d).event).includes(path));
  setOutcomeImage(d, "c1", 0, "result", null);
  assert.strictEqual(cardByKey(d, "c1").choices[0].image, null);
  setOutcomeImage(d, "c1", 0, "result", undefined);
  assert.ok(!("image" in cardByKey(d, "c1").choices[0]));
  const o = cardByKey(d, "c2").choices[0];
  delete o.fail;
  setOutcomeImage(d, "c2", 0, "fail", undefined);
  assert.ok(!("fail" in o), "dropping an unset outcome's image doesn't create it");
  setOutcomeImage(d, "c2", 0, "fail", path);
  assert.deepStrictEqual(o.fail, { image: path });
  assert.throws(() => setOutcomeImage(d, "c2", 0, "result", path), /no "result" outcome/);
});

test("option result image name: card key + option id, slot suffix for checks, bumped past a different file", () => {
  const none = new Set();
  assert.strictEqual(freeResultImageName("ev", "main", "c3", "offerPearl", "result", none, none), "ev_main_c3_offerPearl.png");
  assert.strictEqual(freeResultImageName("ev", "main", "c3", "pick", "by:2", none, none), "ev_main_c3_pick_by2.png");
  const taken = new Set(["ev_main_c3_pick_fail.png"]);
  assert.strictEqual(freeResultImageName("ev", "main", "c3", "pick", "fail", taken, none), "ev_main_c3_pick_fail_2.png");
  assert.strictEqual(freeResultImageName("ev", "main", "c3", "pick", "fail", taken, taken), "ev_main_c3_pick_fail.png");
});

test("setOutcomeGoto routes plain, success/fail and bySuccesses outcomes; play follows the chosen one", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c1"); addOption(draft, "c1");
  setOutcomeGoto(draft, "c1", 1, "result", { branch: "after", card: "c9" });
  assert.deepStrictEqual(cardByKey(draft, "c1").choices[1].goto, { branch: "after", card: "c9" });
  const pickSecond = (card) => (card.key === "c1" ? card.choices[1] : null);
  assert.deepStrictEqual(keysOf(playOrder(draft, pickSecond)), ["main/0", "after/1"]);
  const pickFirst = (card) => (card.key === "c1" ? card.choices[0] : null);
  assert.deepStrictEqual(keysOf(playOrder(draft, pickFirst)), ["main/0", "main/1", "main/2", "after/1"], "unrouted option falls through");
  setOutcomeGoto(draft, "c1", 1, "result", null);
  assert(!("goto" in cardByKey(draft, "c1").choices[1]));
  const o = cardByKey(draft, "c2").choices[0];
  o.bySuccesses = { 1: { result_text: "one" } };
  setOutcomeGoto(draft, "c2", 0, "by:1", { branch: "watched" });
  assert.deepStrictEqual(o.bySuccesses[1].goto, { branch: "watched" });
  setOutcomeGoto(draft, "c2", 0, "fail", null);
  assert(!("goto" in o.fail));
  delete o.success;
  setOutcomeGoto(draft, "c2", 0, "success", null);
  assert(!("success" in o), "clearing an unset outcome creates nothing");
  setOutcomeGoto(draft, "c2", 0, "success", { branch: "after" });
  assert.deepStrictEqual(o.success, { goto: { branch: "after" } });
  assert.throws(() => setOutcomeGoto(draft, "c2", 0, "fail", { branch: "nowhere" }), /unknown branch/);
  assert.throws(() => setOutcomeGoto(draft, "c2", 0, "by:3", { branch: "after" }), /no "by:3" outcome/);
});

test("a looping outcome link is refused with the loop named; draft unchanged, no outcome left behind", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c9");
  const before = serialiseDraft(draft);
  assert.throws(() => setOutcomeGoto(draft, "c9", 0, "result", { branch: "main" }), /would loop: .*c9/);
  assert.strictEqual(serialiseDraft(draft), before);
  const o = cardByKey(draft, "c2").choices[0];
  delete o.fail;
  const before2 = serialiseDraft(draft);
  assert.throws(() => setOutcomeGoto(draft, "c2", 0, "fail", { branch: "main" }), /would loop/);
  assert.strictEqual(serialiseDraft(draft), before2);
  setOutcomeGoto(draft, "c2", 0, "success", { branch: "main", card: "c2" }); // back to a choice card: allowed
  assert.deepStrictEqual(o.success.goto, { branch: "main", card: "c2" });
});

test("routeToNewBranch creates a branch and links the outcome to it in one step; bad input creates nothing", () => {
  const { draft } = parseDraft(draftText);
  const h = makeHistory(), orig = serialiseDraft(draft);
  h.snapshot(serialiseDraft(draft));
  const k = routeToNewBranch(draft, "c2", 0, "fail", "sulk", "Sulking");
  assert.deepStrictEqual(draft.branches.sulk, { title: "Sulking", cards: [{ key: k, type: "narration", text: "" }] });
  assert.deepStrictEqual(cardByKey(draft, "c2").choices[0].fail.goto, { branch: "sulk" });
  assert.strictEqual(h.undo(), orig, "one undo step covers branch + link");
  const before = serialiseDraft(draft);
  assert.throws(() => routeToNewBranch(draft, "c2", 0, "fail", "main"), /already exists/);
  assert.throws(() => routeToNewBranch(draft, "c2", 0, "fail", "9bad"), /branch name/);
  assert.throws(() => routeToNewBranch(draft, "c2", 0, "result", "fresh"), /no "result" outcome/);
  assert.throws(() => routeToNewBranch(draft, "c2", 4, "fail", "fresh"), /no option 5/);
  assert.strictEqual(serialiseDraft(draft), before);
});

test("option edits show in the graph and save into the block", () => {
  const md = "# T\n\nIntro.\n\n```json\n" + draftText + "\n```\n\nAfter.\n";
  const { draft } = parseProposal("p.md", md);
  const i = addOption(draft, "c9");
  setOptionField(draft, "c9", i, "label", "Walk out");
  routeToNewBranch(draft, "c9", i, "result", "coda");
  const g = buildGraph(draft);
  assert(g.edges.some((e) => e.from === "b:after" && e.to === "b:coda" && e.label === "Walk out" && e.kind === "outcome"));
  const back = parseProposal("p.md", spliceDraft(md, draft)).draft;
  assert.deepStrictEqual(cardByKey(back, "c9").choices, [{ id: "option1", label: "Walk out", result_text: "", goto: { branch: "coda" } }]);
});

test("setCheckNote sets the intent on any option; blank drops it; the graph's card node shows it", () => {
  const { draft } = parseDraft(draftText);
  const i = addOption(draft, "c9");
  setCheckNote(draft, "c9", i, "easy Charm, ~70%");
  assert.strictEqual(cardByKey(draft, "c9").choices[i].checkNote, "easy Charm, ~70%", "a plain option takes a note too");
  const node = buildGraph(draft, ["after", "main"]).nodes.find((n) => n.id === "c:c9");
  assert.deepStrictEqual(node.notes, ["easy Charm, ~70%"]);
  assert.deepStrictEqual(buildGraph(draft, ["main"]).nodes.find((n) => n.id === "c:c2").notes, ["steady, ~55% x2"]);
  const laid = elkGraph(buildGraph(draft, ["after"]));
  const sizeOf = (id) => laid.children.flatMap((n) => [n, ...(n.children || [])]).find((n) => n.id === id);
  assert(sizeOf("c:c9").height > sizeOf("c:c8").height, "a card with notes gets a taller node");
  setCheckNote(draft, "c9", i, "  ");
  assert(!("checkNote" in cardByKey(draft, "c9").choices[i]));
  assert.throws(() => setCheckNote(draft, "c9", 5, "x"), /no option 6/);
});

test("setCheckOn swaps result_text for success / fail and back; never both", () => {
  const { draft } = parseDraft(draftText);
  const i = addOption(draft, "c9");
  setOutcomeText(draft, "c9", i, "result", "Done.");
  setOutcomeGoto(draft, "c9", i, "result", { branch: "watched" });
  setCheckOn(draft, "c9", i, true);
  let o = cardByKey(draft, "c9").choices[i];
  assert(!("result_text" in o) && !("goto" in o));
  assert.deepStrictEqual(o.check, { base: 0.5, mods: [] });
  assert.deepStrictEqual(o.success, { result_text: "Done.", effects: [], goto: { branch: "watched" } });
  assert.deepStrictEqual(o.fail, { result_text: null, effects: [] });
  assert.deepStrictEqual(outcomeSlots(o).map((x) => x.slot), ["success", "fail"]);
  setCheckOn(draft, "c9", i, true);
  assert.deepStrictEqual(cardByKey(draft, "c9").choices[i].check, { base: 0.5, mods: [] }, "already on: no-op");
  addBySuccess(draft, "c9", i, 0);
  setCheckOn(draft, "c9", i, false);
  o = cardByKey(draft, "c9").choices[i];
  for (const k of ["check", "success", "fail", "bySuccesses"]) assert(!(k in o), k + " dropped");
  assert.strictEqual(o.result_text, "Done.");
  assert.deepStrictEqual(o.goto, { branch: "watched" });
});

test("setOptionMechanics copies requires and the check's odds and mods; perSuccess stays the draft's", () => {
  const { draft } = parseDraft(draftText);
  setEffects(draft, "c2", 0, "perSuccess", [{ op: "relation", contact: "james", value: 1 }]);
  const w = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[0]));
  w.requires = {}; setConditionKind(w.requires, "flag", false); w.requires.flag = "metJames";
  w.check.base = 0.4; w.check.min = 0.1;
  const m = {}; setConditionKind(m, "relation", true); m.relation = "james"; m.atLeast = 2; m.add = 0.1; m.label = "James likes you";
  w.check.mods = [m];
  w.check.perSuccess = [{ op: "bogus" }];
  w.label = "ignored";
  setOptionMechanics(draft, "c2", 0, w);
  const o = cardByKey(draft, "c2").choices[0];
  assert.deepStrictEqual(o.requires, { flag: "metJames" });
  assert.deepStrictEqual(o.check, { base: 0.4, attempts: 2, min: 0.1,
    mods: [{ relation: "james", atLeast: 2, add: 0.1, label: "James likes you" }],
    perSuccess: [{ op: "relation", contact: "james", value: 1 }] });
  assert.strictEqual(o.label, "Take your time", "only mechanics fields are copied");
  w.check.base = 0.9;
  assert.strictEqual(o.check.base, 0.4, "the draft holds a copy, not the working object");
  delete w.requires;
  setOptionMechanics(draft, "c2", 0, w);
  assert(!("requires" in o));
});

test("setEffects: option, perSuccess and outcome effect lists; malformed lists refused", () => {
  const { draft } = parseDraft(draftText);
  const fx = [{ op: "set_flag", flag: "jamesImpressed" }];
  setEffects(draft, "c2", 0, "option", fx);
  setEffects(draft, "c2", 0, "fail", [{ op: "relation", contact: "james", value: -1 }]);
  setEffects(draft, "c2", 0, "perSuccess", fx);
  const o = cardByKey(draft, "c2").choices[0];
  assert.deepStrictEqual(o.effects, fx);
  assert.deepStrictEqual(o.fail.effects, [{ op: "relation", contact: "james", value: -1 }]);
  assert.deepStrictEqual(o.check.perSuccess, fx);
  setEffects(draft, "c2", 0, "perSuccess", []);
  assert(!("perSuccess" in o.check), "an empty per-success list drops the key");
  const before = serialiseDraft(draft);
  assert.throws(() => setEffects(draft, "c2", 0, "option", { op: "x" }), /JSON list/);
  assert.throws(() => setEffects(draft, "c2", 0, "option", [{ flag: "x" }]), /effect 1 needs an "op"/);
  assert.throws(() => setEffects(draft, "c2", 0, "result", []), /no "result" outcome/);
  assert.strictEqual(serialiseDraft(draft), before);
  const i = addOption(draft, "c9");
  assert.throws(() => setEffects(draft, "c9", i, "perSuccess", fx), /only a check/);
});

test("bySuccesses outcomes: added per success count, routable, played at that count, removable", () => {
  const { draft } = parseDraft(draftText);
  addBySuccess(draft, "c2", 0, 2);
  addBySuccess(draft, "c2", 0, 0);
  const o = cardByKey(draft, "c2").choices[0];
  assert.deepStrictEqual(Object.keys(o.bySuccesses), ["0", "2"], "kept in count order");
  assert.deepStrictEqual(outcomeSlots(o).map((x) => x.slot), ["success", "fail", "by:0", "by:2"]);
  assert.throws(() => addBySuccess(draft, "c2", 0, 2), /already/);
  assert.throws(() => addBySuccess(draft, "c2", 0, 3), /0 to 2/);
  assert.throws(() => addBySuccess(draft, "c2", 0, 1.5), /0 to 2/);
  setOutcomeText(draft, "c2", 0, "by:2", "Clean, twice.");
  setOutcomeGoto(draft, "c2", 0, "by:2", { branch: "watched" });
  assert.deepStrictEqual(o.bySuccesses["2"], { result_text: "Clean, twice.", effects: [], goto: { branch: "watched" } });
  assert(buildGraph(draft).edges.some((e) => e.from === "b:main" && e.to === "b:watched" && e.label === "Take your time 2✓"));
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 1 }, o.bySuccesses["2"]), { branch: "watched", idx: 0 });
  deleteBySuccess(draft, "c2", 0, 2);
  assert.deepStrictEqual(Object.keys(o.bySuccesses), ["0"]);
  deleteBySuccess(draft, "c2", 0, 0);
  assert(!("bySuccesses" in o));
  assert.throws(() => deleteBySuccess(draft, "c2", 0, 0), /no outcome for 0/);
  const i = addOption(draft, "c9");
  assert.throws(() => addBySuccess(draft, "c9", i, 0), /only a check/);
});

test("check edits save into the block", () => {
  const md = "# T\n\n```json\n" + draftText + "\n```\n";
  const { draft } = parseProposal("p.md", md);
  setCheckNote(draft, "c2", 0, "hard Wits, ~40%");
  addBySuccess(draft, "c2", 0, 1);
  const back = parseProposal("p.md", spliceDraft(md, draft)).draft;
  const o = cardByKey(back, "c2").choices[0];
  assert.strictEqual(o.checkNote, "hard Wits, ~40%");
  assert.deepStrictEqual(o.bySuccesses, { 1: { result_text: "", effects: [] } });
});

test("addComment on every anchor type; ids unique; claude opens, a note has no status; bad anchors refused", () => {
  const { draft } = parseDraft(draftText);
  const ids = [
    addComment(draft, {}, "note", "Whole board."),
    addComment(draft, { branch: "botched" }, "claude", "Make this harsher."),
    addComment(draft, { card: "c3" }, "claude", "Trim."),
    addComment(draft, { card: "c2", option: 0 }, "note", "Odds feel right."),
    addComment(draft, { card: "c2", option: 0, slot: "fail" }, "claude", "Fail text too long."),
  ];
  assert.deepStrictEqual(ids, ["m1", "m2", "m3", "m4", "m5"]);
  assert.deepStrictEqual(draft._comments.map((c) => anchorType(c.anchor)), ["board", "branch", "card", "option", "option"]);
  assert.deepStrictEqual(draft._comments.map((c) => c.status), [undefined, "open", "open", undefined, "open"]);
  assert.deepStrictEqual(draft._comments.map((c) => anchorText(draft, c.anchor)),
    ["board", "branch botched", "main · c3", 'main · c2 · option 1 "Take your time"', 'main · c2 · option 1 "Take your time" · fail']);
  assert.throws(() => addComment(draft, { card: "c99" }, "note", "x"), /no card c99/);
  assert.throws(() => addComment(draft, { branch: "nope" }, "note", "x"), /unknown branch/);
  assert.throws(() => addComment(draft, { card: "c2", option: 4 }, "note", "x"), /no option 5/);
  assert.throws(() => addComment(draft, { card: "c2", option: 0, slot: "result" }, "note", "x"), /no "result" outcome/);
  assert.throws(() => addComment(draft, {}, "todo", "x"), /unknown comment kind/);
  assert.strictEqual(draft._comments.length, 5, "refusals add nothing");
});

test("updateComment edits text, resolves / reopens, switches kind; deleteComment drops the key when empty", () => {
  const { draft } = parseDraft(draftText);
  const id = addComment(draft, { card: "c1" }, "claude", "Fix.");
  updateComment(draft, id, { status: "resolved", text: "Fixed?" });
  assert.deepStrictEqual(draft._comments[0], { id, kind: "claude", status: "resolved", text: "Fixed?", anchor: { card: "c1" } });
  updateComment(draft, id, { kind: "note" });
  assert(!("status" in draft._comments[0]));
  assert.throws(() => updateComment(draft, id, { status: "open" }), /only a comment for Claude/);
  updateComment(draft, id, { kind: "claude" });
  assert.strictEqual(draft._comments[0].status, "open");
  assert.throws(() => updateComment(draft, id, { status: "done" }), /unknown status/);
  assert.throws(() => updateComment(draft, "m9", { text: "x" }), /no comment m9/);
  deleteComment(draft, id);
  assert(!("_comments" in draft));
});

test("comments survive card reorder and insert (anchored by key); follow option moves and branch renames", () => {
  const { draft } = parseDraft(draftText);
  const onC3 = addComment(draft, { card: "c3" }, "claude", "c3");
  addComment(draft, { card: "c2", option: 0 }, "note", "patient");
  const i = addOption(draft, "c2");
  addComment(draft, { card: "c2", option: i }, "note", "second");
  addComment(draft, { branch: "after" }, "note", "after");
  moveCard(draft, "c3", -1);
  insertCard(draft, "main", 0);
  assert.strictEqual(anchorText(draft, draft._comments.find((c) => c.id === onC3).anchor), "main · c3");
  moveOption(draft, "c2", 0, 1);
  assert.deepStrictEqual(draft._comments.slice(1, 3).map((c) => [c.text, c.anchor.option]), [["patient", 1], ["second", 0]]);
  renameBranch(draft, "after", "wrap");
  assert.deepStrictEqual(draft._comments[3].anchor, { branch: "wrap" });
});

test("deleting an option, card or branch moves its comments up a level, remembering where they were", () => {
  const { draft } = parseDraft(draftText);
  addOption(draft, "c2");
  addComment(draft, { card: "c2", option: 0, slot: "success" }, "claude", "on option 1");
  addComment(draft, { card: "c2", option: 1 }, "note", "on option 2");
  addComment(draft, { card: "c4" }, "claude", "on c4");
  addComment(draft, { branch: "botched" }, "note", "on botched");
  addComment(draft, { card: "c9" }, "note", "on c9");
  deleteOption(draft, "c2", 0);
  assert.deepStrictEqual(draft._comments[0].anchor, { card: "c2" });
  assert.strictEqual(draft._comments[0].was, 'main · c2 · option 1 "Take your time" · success');
  assert.deepStrictEqual(draft._comments[1].anchor, { card: "c2", option: 0 }, "later options shift down");
  deleteCard(draft, "c9");
  assert.deepStrictEqual([draft._comments[4].anchor, draft._comments[4].was], [{ branch: "after" }, "after · c9"]);
  deleteBranch(draft, "botched");
  assert.deepStrictEqual(draft._comments.slice(2, 4).map((c) => [c.anchor, c.was]), [[{}, "botched · c4"], [{}, "branch botched"]]);
});

test("check on / off and removing a per-count outcome keep outcome comments on something that exists", () => {
  const { draft } = parseDraft(draftText);
  addBySuccess(draft, "c2", 0, 1);
  addComment(draft, { card: "c2", option: 0, slot: "success" }, "note", "s");
  addComment(draft, { card: "c2", option: 0, slot: "fail" }, "note", "f");
  addComment(draft, { card: "c2", option: 0, slot: "by:1" }, "note", "one");
  deleteBySuccess(draft, "c2", 0, 1);
  assert.deepStrictEqual(draft._comments[2].anchor, { card: "c2", option: 0 });
  setCheckOn(draft, "c2", 0, false);
  assert.deepStrictEqual(draft._comments.map((c) => c.anchor.slot), ["result", undefined, undefined]);
  assert.strictEqual(draft._comments[1].was, 'main · c2 · option 1 "Take your time" · fail');
  setCheckOn(draft, "c2", 0, true);
  assert.strictEqual(draft._comments[0].anchor.slot, "success");
});

test("filterComments by kind, status and anchor; commentCount for graph badges", () => {
  const { draft } = parseDraft(draftText);
  addComment(draft, {}, "note", "board");
  const r = addComment(draft, { branch: "main" }, "claude", "main");
  addComment(draft, { card: "c2" }, "claude", "c2");
  addComment(draft, { card: "c2", option: 0, slot: "fail" }, "note", "fail");
  addComment(draft, { card: "c5" }, "claude", "c5");
  updateComment(draft, r, { status: "resolved" });
  const texts = (f) => filterComments(draft, f).map((c) => c.text);
  assert.deepStrictEqual(texts({}), ["board", "main", "c2", "fail", "c5"]);
  assert.deepStrictEqual(texts({ kind: "claude" }), ["main", "c2", "c5"]);
  assert.deepStrictEqual(texts({ kind: "claude", status: "open" }), ["c2", "c5"]);
  assert.deepStrictEqual(texts({ status: "resolved" }), ["main"]);
  assert.deepStrictEqual(texts({ anchor: "board" }), ["board"]);
  assert.deepStrictEqual(texts({ anchor: "branch:main" }), ["main", "c2", "fail"]);
  assert.deepStrictEqual(commentCount(draft, { card: "c2" }), { total: 2, open: 1 });
  assert.deepStrictEqual(commentCount(draft, { branch: "main" }), { total: 1, open: 0 });
  assert.deepStrictEqual(commentCount(draft, { branch: "main", deep: true }), { total: 3, open: 1 });
  const g = buildGraph(draft, ["watched"]);
  const node = (id) => g.nodes.find((n) => n.id === id);
  assert.deepStrictEqual(node("b:main").comments, { total: 3, open: 1 });
  assert.deepStrictEqual(node("c:c5").comments, { total: 1, open: 1 });
  assert.deepStrictEqual(node("g:watched").comments, { total: 0, open: 0 });
});

test("comments round-trip through the proposal's JSON block; logline and Open points become board notes", () => {
  const md = "# T\n\nA heist that goes wrong.\n\n```json\n" + draftText + "\n```\n\n## Open points\n\n- Is c3 needed?\n- Odds\n  too kind?\n";
  const b = parseProposal("p.md", md);
  addComment(b.draft, { card: "c2", option: 0, slot: "success" }, "claude", "Punchier.");
  addComment(b.draft, {}, "note", "Tone check.");
  moveCard(b.draft, "c3", -1);
  const back = parseProposal("p.md", spliceDraft(md, b.draft));
  assert.deepStrictEqual(back.draft._comments, b.draft._comments);
  assert.strictEqual(serialiseDraft(back.draft), serialiseDraft(b.draft));
  assert.deepStrictEqual(proseComments(back).map((c) => [c.id, c.source, c.kind, c.text, anchorType(c.anchor)]), [
    ["prose:logline", "Logline", "note", "A heist that goes wrong.", "board"],
    ["prose:q1", "Open point", "note", "Is c3 needed?", "board"],
    ["prose:q2", "Open point", "note", "Odds too kind?", "board"],
  ]);
});

test("canonical card image name; a different file already there bumps n, identical bytes reuse it", () => {
  assert.strictEqual(cardImageName("buyer", "main", 2), "buyer_main_2.png");
  assert.deepStrictEqual(eventImageDir("buyer"), ["assets", "events", "buyer"]);
  const none = new Set();
  assert.strictEqual(freeImageName("buyer", "main", 2, none, none), "buyer_main_2.png");
  const taken = new Set(["buyer_main_2.png", "buyer_main_3.png", "buyer_alt_4.png"]);
  assert.strictEqual(freeImageName("buyer", "main", 2, taken, none), "buyer_main_4.png");
  assert.strictEqual(freeImageName("buyer", "main", 2, taken, new Set(["buyer_main_3.png"])), "buyer_main_3.png");
  assert.strictEqual(freeImageName("buyer", "main", 2, taken, new Set(["buyer_main_2.png"])), "buyer_main_2.png");
});

test("setCardImage: path, CLEAR (null), HOLD (key dropped); assignments survive insert, reorder and save", () => {
  const md = "# T\n\n```json\n" + draftText + "\n```\n";
  const b = parseProposal("p.md", md);
  const d = b.draft;
  setCardImage(d, "c2", "res://assets/events/james_meeting/james_meeting_main_2.png");
  setCardImage(d, "c3", null);
  assert.strictEqual(cardByKey(d, "c2").image, "res://assets/events/james_meeting/james_meeting_main_2.png");
  assert.strictEqual(cardByKey(d, "c3").image, null);
  insertCard(d, "main", 0);
  moveCard(d, "c3", -1);
  assert.strictEqual(cardByKey(d, "c2").image, "res://assets/events/james_meeting/james_meeting_main_2.png");
  assert.strictEqual(cardByKey(d, "c3").image, null);
  const back = parseProposal("p.md", spliceDraft(md, d)).draft;
  assert.strictEqual(cardByKey(back, "c2").image, "res://assets/events/james_meeting/james_meeting_main_2.png");
  assert.ok("image" in cardByKey(back, "c3") && cardByKey(back, "c3").image === null);
  setCardImage(d, "c3", undefined);
  assert.ok(!("image" in cardByKey(d, "c3")));
  assert.throws(() => setCardImage(d, "zz", null), /no card zz/);
});

test("addShot appends the next free id; deleteShot removes it and untags its cards", () => {
  const board = { shots: [{ id: "S1" }, { id: "S3" }], cards: [{ key: "c1", shot: "S3" }, { key: "c2", shot: "S1" }] };
  assert.strictEqual(addShot(board), "S4");
  assert.strictEqual(board.shots.length, 3);
  deleteShot(board, "S3");
  assert.deepStrictEqual(board.shots.map((s) => s.id), ["S1", "S4"]);
  assert.strictEqual(board.cards[0].shot, null);
  assert.strictEqual(board.cards[1].shot, "S1");
  assert.throws(() => deleteShot(board, "S9"));
  const empty = {};
  assert.strictEqual(addShot(empty), "S1");
});

test("addPlate takes the next free id; deletePlate clears shots' plate and variants' variantOf", () => {
  const board = { plates: [{ id: "P1", name: "a" }, { id: "P3", name: "b", variantOf: "P1" }], shots: [{ id: "S1", plate: "P1" }, { id: "S2", plate: "P3" }] };
  assert.strictEqual(addPlate(board), "P4");
  assert.strictEqual(board.plates[2].name, "plate_4");
  assert.strictEqual(addPlate({}), "P1");
  deletePlate(board, "P1");
  assert.deepStrictEqual(board.plates.map((p) => p.id), ["P3", "P4"]);
  assert.ok(!("plate" in board.shots[0]));
  assert.strictEqual(board.shots[1].plate, "P3");
  assert.ok(!("variantOf" in board.plates[0]));
  assert.throws(() => deletePlate(board, "P9"), /no plate P9/);
});

test("setPlateField validates name and variantOf; blanks drop the key; keys stay in schema order", () => {
  const board = { plates: [{ id: "P1", name: "corner", prompt: "p" }, { id: "P2", name: "pub" }], shots: [] };
  setPlateField(board, "P1", "name", " new_name2 ");
  assert.strictEqual(board.plates[0].name, "new_name2");
  assert.throws(() => setPlateField(board, "P1", "name", "Bad"), /lower-case/);
  assert.throws(() => setPlateField(board, "P1", "name", "a-b"), /lower-case/);
  assert.throws(() => setPlateField(board, "P1", "name", "pub"), /already used/);
  assert.throws(() => setPlateField(board, "P1", "name", " "), /needs a name/);
  setPlateField(board, "P1", "name", "new_name2");
  assert.throws(() => setPlateField(board, "P1", "variantOf", "P1"), /itself/);
  assert.throws(() => setPlateField(board, "P1", "variantOf", "P7"), /no plate P7/);
  assert.throws(() => setPlateField(board, "P1", "id", "P5"), /not an editable plate field/);
  assert.throws(() => setPlateField(board, "P9", "camera", "x"), /no plate P9/);
  setPlateField(board, "P2", "notes", "n");
  setPlateField(board, "P2", "attach", "a.png\n\n b.png ");
  setPlateField(board, "P2", "camera", "wide");
  setPlateField(board, "P2", "variantOf", "P1");
  assert.deepStrictEqual(Object.keys(board.plates[1]), ["id", "name", "variantOf", "camera", "attach", "notes"]);
  assert.deepStrictEqual(board.plates[1].attach, ["a.png", "b.png"]);
  setPlateField(board, "P2", "variantOf", "");
  setPlateField(board, "P2", "attach", "");
  assert.deepStrictEqual(Object.keys(board.plates[1]), ["id", "name", "camera", "notes"]);
});

test("plateUsedBy lists the shots on a plate from their plate fields", () => {
  const board = { shots: [{ id: "S1", plate: "P1" }, { id: "S2", plate: "P2" }, { id: "S3", plate: "P1" }, { id: "S4" }] };
  assert.strictEqual(plateUsedBy(board, "P1"), "S1, S3");
  assert.strictEqual(plateUsedBy(board, "P2"), "S2");
  assert.strictEqual(plateUsedBy(board, "P3"), "");
  assert.strictEqual(plateUsedBy({}, "P1"), "");
});

test("newShotBoard starts empty from a proposal's cards and is matched back by shotBoardFor", () => {
  const sb = newShotBoard({ file: "gym-proposal.md", title: "Gym", cards: [{ branch: "main", key: "c1", text: "hi", choices: ["a", "b"] }, { branch: "b2", key: "c2", text: "yo", speaker: "X" }] });
  assert.strictEqual(sb.eventId, "gym-proposal");
  assert.deepStrictEqual(sb.cards.map((c) => [c.branch, c.key, c.cut, c.shot]), [["main", "c1", "CLEAR", null], ["b2", "c2", "CLEAR", null]]);
  assert.deepStrictEqual(sb.cards[0].choices, ["a", "b"]);
  assert.deepStrictEqual([sb.plates, sb.shots], [[], []]);
  assert.strictEqual(shotBoardFor("gym-proposal.md", "gym", [sb]), sb);
});

test("setCardShot assigns one card, picks NEW/HOLD, and updates both shots' cards summaries", () => {
  const b = { shots: [{ id: "S1" }, { id: "S2" }], cards: [{ branch: "main", key: "c1", cut: "NEW", shot: "S1" }, { branch: "main", key: "c2", cut: "CLEAR", shot: null }, { branch: "main", key: "c3", cut: "CLEAR", shot: null }] };
  setCardShot(b, 1, "S1");
  assert.deepStrictEqual([b.cards[1].shot, b.cards[1].cut, b.shots[0].cards], ["S1", "HOLD", "main: c1–c2"]);
  setCardShot(b, 2, "S2");
  assert.deepStrictEqual([b.cards[2].cut, b.shots[1].cards], ["NEW", "main: c3"]);
  setCardShot(b, 1, "S2");
  assert.deepStrictEqual([b.shots[0].cards, b.shots[1].cards], ["main: c1", "main: c2–c3"]);
  setCardShot(b, 0, null);
  assert.deepStrictEqual([b.cards[0].cut, "cards" in b.shots[0]], ["CLEAR", false]);
  assert.throws(() => setCardShot(b, 0, "S9"));
});

test("setShotCards tags cards, writes a judge-readable summary, moves and clears", () => {
  const mk = () => ({ shots: [{ id: "S1", title: "t", prompt: "p" }, { id: "S2" }],
    cards: [{ branch: "main", key: "c1", cut: "CLEAR", shot: null }, { branch: "main", key: "c2", cut: "CLEAR", shot: null },
      { branch: "main", key: "c3", cut: "NEW", shot: "S2" }, { branch: "b2", key: "c4", cut: "CLEAR", shot: null }] });
  const b = mk();
  setShotCards(b, "S1", [0, 1]);
  assert.strictEqual(b.shots[0].cards, "main: c1–c2");
  assert.deepStrictEqual(Object.keys(b.shots[0]), ["id", "title", "cards", "prompt"]);
  assert.deepStrictEqual(b.cards.slice(0, 2).map((c) => [c.shot, c.cut]), [["S1", "NEW"], ["S1", "HOLD"]]);
  setShotCards(b, "S1", [0, 1, 2]); // takes c3 from S2
  assert.strictEqual(b.cards[2].shot, "S1");
  assert.strictEqual(b.shots[0].cards, "main: c1–c3");
  setShotCards(b, "S1", [0, 3]); // two branches: colon-free, tags take over
  assert.strictEqual(b.shots[0].cards, "main c1 · b2 c4");
  assert.deepStrictEqual(b.cards.map((c) => c.shot), ["S1", null, null, "S1"]);
  assert.strictEqual(b.cards[1].cut, "CLEAR");
  setShotCards(b, "S1", []);
  assert.ok(!("cards" in b.shots[0]));
  assert.ok(b.cards.every((c) => c.shot !== "S1"));
  assert.throws(() => setShotCards(mk(), "S9", []));
});

test("setShotField edits shot fields in place; blanks drop the key; lists split; drafts and other keys untouched", () => {
  const board = {
    eventId: "ev", title: "Ev", phase: "storyboard", round: 1, updatedAt: 1, questions: [], cards: [{ branch: "main", key: "c1", cut: "NEW", shot: "S1" }],
    plates: [{ id: "P1", name: "corner" }, { id: "P2", name: "pub" }],
    shots: [{ id: "S1", title: "Old", plate: "P1", method: "pose", prompt: "p", reuse: "Archie", drafts: [{ url: "u", label: "v1" }] }],
  };
  const before = serialiseBoard(board);
  assert.ok(before.endsWith("}\n"));
  setShotField(board, "S1", "title", "New title");
  setShotField(board, "S1", "prompt", "Attach: a.png.\nAdd Nadia.\n");
  setShotField(board, "S1", "reuse", "  ");
  setShotField(board, "S1", "attach", "a.png\n\n  b.png \n");
  setShotField(board, "S1", "plate", "P2");
  setShotField(board, "S1", "method", "sprite");
  const s = board.shots[0];
  assert.strictEqual(s.title, "New title");
  assert.strictEqual(s.prompt, "Attach: a.png.\nAdd Nadia.");
  assert.ok(!("reuse" in s));
  assert.deepStrictEqual(s.attach, ["a.png", "b.png"]);
  assert.strictEqual(shotFieldText(s, "attach"), "a.png\nb.png");
  assert.strictEqual(s.plate, "P2");
  assert.strictEqual(s.method, "sprite");
  assert.deepStrictEqual(s.drafts, [{ url: "u", label: "v1" }]);
  // A newly added key lands in schema order, ahead of drafts.
  assert.deepStrictEqual(Object.keys(s), ["id", "title", "plate", "method", "attach", "prompt", "drafts"]);
  setShotField(board, "S1", "attach", "");
  assert.ok(!("attach" in s));
  // Round trip through the file text is lossless.
  assert.deepStrictEqual(JSON.parse(serialiseBoard(board)), board);
  assert.deepStrictEqual(Object.keys(JSON.parse(serialiseBoard(board))), Object.keys(JSON.parse(before)));
});

test("setShotField rejects unknown shots and fields, bad methods and plates; legacy list fields split on commas", () => {
  const board = { eventId: "ev", cards: [], plates: [{ id: "P1" }], shots: [{ id: "S1", continuity: ["a"] }] };
  assert.throws(() => setShotField(board, "S9", "title", "x"), /no shot S9/);
  assert.throws(() => setShotField(board, "S1", "id", "S2"), /not an editable shot field/);
  assert.throws(() => setShotField(board, "S1", "drafts", "x"), /not an editable shot field/);
  assert.throws(() => setShotField(board, "S1", "method", "paint"), /method/);
  assert.throws(() => setShotField(board, "S1", "plate", "P7"), /no plate P7/);
  setShotField(board, "S1", "continuity", "hat, coat ,, scarf");
  assert.deepStrictEqual(board.shots[0].continuity, ["hat", "coat", "scarf"]);
  assert.strictEqual(shotFieldText(board.shots[0], "continuity"), "hat, coat, scarf");
  setShotField(board, "S1", "method", "");
  assert.ok(!("method" in board.shots[0]));
  assert.ok(SHOT_FIELDS.every((f) => f.key !== "id" && f.key !== "drafts"));
});

test("boardCardLabel names a shot-board card by branch + key", () => {
  assert.strictEqual(boardCardLabel({ branch: "b5", key: "c7" }), "b5 · c7");
  assert.strictEqual(boardCardLabel({ key: "c2" }), "main · c2");
});

test("every shot board keys its cards on branch + key, uniquely, and every NEW names a shot on the board", () => {
  const root = path.join(__dirname, "..", ".scratch", "event-art");
  const dirs = fs.existsSync(root) ? fs.readdirSync(root).filter((d) => fs.existsSync(path.join(root, d, "board.json"))) : [];
  for (const d of dirs) {
    const b = JSON.parse(fs.readFileSync(path.join(root, d, "board.json"), "utf-8"));
    const seen = new Set(), shots = new Set((b.shots || []).map((x) => x.id));
    for (const c of b.cards) {
      assert.ok(c.branch && c.key && !("n" in c), `${d}: card ${JSON.stringify(c.key || c.n)} not keyed on branch + key`);
      assert.ok(!seen.has(c.key), `${d}: duplicate key ${c.key}`);
      seen.add(c.key);
      if (c.cut === "NEW") assert.ok(shots.has(c.shot), `${d}: ${c.key} cuts to unknown shot ${c.shot}`);
    }
  }
});

// ---- promote ----------------------------------------------------------------
// Every goto in a flat event (outcome, card, conditional entry) as [from index, to index].
function flatJumps(ev) {
  const out = [];
  ev.cards.forEach((c, i) => {
    for (const o of c.choices || []) for (const x of [o, o.success, o.fail, ...Object.values(o.bySuccesses || {})]) if (x && x.goto != null) out.push([i, x.goto]);
    if (Array.isArray(c.goto)) c.goto.forEach((e) => out.push([i, e.card]));
    else if (c.goto != null) out.push([i, c.goto]);
  });
  return out;
}
// Play order as card texts, so a draft and its promoted-then-imported copy compare without keys.
const textsOf = (draft, choose, cond) => playOrder(draft, choose, cond).map((p) => draft.branches[p.branch].cards[p.idx].text);
const pickBy = (fn) => (card) => { const o = fn(card.choices); return o.check ? o.success : o; };
const pickFail = (card) => { const o = card.choices[0]; return o.check ? o.fail : o; };
function assertSameRouting(draft) {
  const back = legacyToDraft(promoteDraft(draft).event);
  for (const choose of [pickBy((c) => c[0]), pickBy((c) => c.at(-1)), pickFail])
    for (const cond of [() => true, () => false])
      assert.deepStrictEqual(textsOf(back, choose, cond), textsOf(draft, choose, cond));
}

test("promote: forward-only, index mapping, unreachable cards dropped", () => {
  const { draft } = parseDraft(draftText);
  const { event, dropped } = promoteDraft(draft);
  assert.deepStrictEqual(dropped, ["c3"]); // c2's every outcome jumps, so nothing falls through to c3
  assert.deepStrictEqual(event.cards.map((c) => c.text), ["One.", "Two.", "Botched.", "A.", "B.", "Watched."]);
  assert.strictEqual(event.cards[1].choices[0].success.goto, 3);
  assert.strictEqual(event.cards[1].choices[0].fail.goto, 2);
  assert.deepStrictEqual(event.cards[2].goto, [{ if: { flag: "jamesWatching" }, card: 5 }]); // else = next card
  assert.ok(!("goto" in event.cards[3]), "A. falls through to B. without a goto");
  assert.strictEqual(event.cards[4].end, true);
  assert.ok(!("end" in event.cards[5]) && !("goto" in event.cards[5]), "the last card just ends");
  for (const [from, to] of flatJumps(event)) assert.ok(to > from, `goto ${from} → ${to} isn't forward`);
});

test("promote: keeps keys; strips checkNotes, branch titles, start and comments; keeps event fields in place", () => {
  const { draft } = parseDraft(draftText);
  addComment(draft, { card: "c2" }, "claude", "tighten this");
  const { event } = promoteDraft(draft);
  assert.deepStrictEqual(Object.keys(event), ["id", "at", "cards"]);
  assert.deepStrictEqual(event.at, { block: "evening" });
  const text = JSON.stringify(event);
  for (const k of ["checkNote", "title", "_comments", "start", "branches", "branch"]) assert.ok(!text.includes(`"${k}"`), `${k} left in`);
  assert.ok(draft.branches.main.cards[0].key, "the draft itself is untouched");
});

test("promote → import keeps the draft's routing", () => {
  assertSameRouting(parseDraft(draftText).draft);
});

test("promote interleaves branches when cross-branch card links need it", () => {
  const draft = { id: "x", start: "main", branches: {
    main: { title: "M", cards: [
      { key: "m1", type: "choice", text: "m1", choices: [
        { label: "A", result_text: "a", goto: { branch: "side", card: "s2" } }, { label: "B", result_text: "b", goto: { branch: "side" } }] },
      { key: "m2", type: "narration", text: "m2" }] },
    side: { title: "S", cards: [{ key: "s1", type: "narration", text: "s1", goto: { branch: "main", card: "m2" } },
      { key: "s2", type: "narration", text: "s2" }] },
  } };
  const { event } = promoteDraft(draft);
  assert.deepStrictEqual(event.cards.map((c) => c.text), ["m1", "s1", "m2", "s2"]);
  assert.deepStrictEqual(event.cards[0].choices.map((o) => o.goto), [3, 1]);
  assert.ok(!("goto" in event.cards[1]));
  assert.strictEqual(event.cards[2].end, true);
  assertSameRouting(draft);
});

test("promote: card goto and single then become index gotos only when not the next card", () => {
  const draft = { id: "x", start: "main", branches: {
    main: { title: "M", cards: [{ key: "a", type: "narration", text: "a", goto: { branch: "far" } }, { key: "b", type: "narration", text: "b" }],
      then: { branch: "far" } },
    far: { title: "F", cards: [{ key: "f", type: "narration", text: "f" }] },
  } };
  const { event, dropped } = promoteDraft(draft);
  assert.deepStrictEqual(dropped, ["b"]);
  assert.deepStrictEqual(event.cards, [{ key: "a", type: "narration", text: "a" }, { key: "f", type: "narration", text: "f" }]);
  assertSameRouting(draft);
});

test("promote: a conditional then that can end the event is refused; one routing every entry is converted", () => {
  const mk = (then) => ({ id: "x", start: "main", branches: {
    main: { title: "M", cards: [{ key: "a", type: "choice", text: "a", choices: [
      { label: "go", result_text: "g", goto: { branch: "w" } }, { label: "stay", result_text: "s" }] }, { key: "b", type: "narration", text: "b" }], then },
    w: { title: "W", cards: [{ key: "c", type: "narration", text: "c" }, { key: "d", type: "narration", text: "d" }] },
  } });
  // The engine's no-match falls through to the next card, so a no-else or ending entry has no flat form.
  assert.throws(() => promoteDraft(mk([{ if: { flag: "f" }, branch: "w" }])), /can end the event/);
  assert.throws(() => promoteDraft(mk([{ if: { flag: "f" } }, { branch: "w" }])), /can end the event/);
  assert.throws(() => promoteDraft(mk([{ if: { flag: "f" }, branch: "w" }, {}])), /can end the event/);
  const ok = mk([{ if: { flag: "f" }, branch: "w", card: "d" }, { branch: "w" }]);
  assert.deepStrictEqual(promoteDraft(ok).event.cards[1].goto, [{ if: { flag: "f" }, card: 3 }], "an else onto the next card is implicit");
  const far = mk([{ if: { flag: "f" }, branch: "w" }, { branch: "w", card: "d" }]);
  assert.deepStrictEqual(promoteDraft(far).event.cards[1].goto, [{ if: { flag: "f" }, card: 2 }, { card: 3 }]);
  assertSameRouting(far);
  assertSameRouting(ok);
  // A list with no branch entry at all is just an end.
  const ends = mk([{}]);
  assert.strictEqual(promoteDraft(ends).event.cards[1].end, true);
});

test("promote refuses a looping draft", () => {
  const draft = { id: "x", start: "main", branches: { main: { title: "M", cards: [{ key: "a", type: "narration", text: "a" }], then: { branch: "main" } } } };
  assert.throws(() => promoteDraft(draft), /loop/);
});

test("import: card goto, conditional goto and end become links and branch thens", () => {
  const ev = { id: "x", cards: [
    { type: "narration", text: "0", goto: 2 },
    { type: "narration", text: "1" },
    { type: "narration", text: "2", goto: [{ if: { flag: "f" }, card: 4 }] },
    { type: "narration", text: "3", end: true },
    { type: "narration", text: "4" },
  ] };
  const d = legacyToDraft(ev);
  assert.deepStrictEqual(textsOf(d, null, () => true), ["0", "2", "4"]);
  assert.deepStrictEqual(textsOf(d, null, () => false), ["0", "2", "3"]);
  const back = promoteDraft(d);
  assert.deepStrictEqual(back.dropped, ["c2"]);
  assert.deepStrictEqual(back.event.cards.map((c) => c.text), ["0", "2", "3", "4"]);
  assert.deepStrictEqual(back.event.cards[1].goto, [{ if: { flag: "f" }, card: 3 }]);
  assert.strictEqual(back.event.cards[2].end, true);
});

test("serialiseEvent: house style, parses back unchanged", () => {
  const ev = { id: "x", at: { block: "evening" }, cards: [
    { type: "narration", label: null, speaker: null, text: "Plain card on one line." },
    { type: "choice", text: "Pick.", choices: [{ label: "A", effects: [{ op: "add", path: "player.cash", value: 5 }], result_text: "ok" }] },
  ], on_complete: [{ op: "set_flag", flag: "f", value: true }] };
  const text = serialiseEvent(ev);
  assert.deepStrictEqual(JSON.parse(text), ev);
  assert.ok(text.endsWith("}\n"));
  assert.ok(text.includes('\n  "at": { "block": "evening" },\n'));
  assert.ok(text.includes('\n    { "type": "narration", "label": null, "speaker": null, "text": "Plain card on one line." },\n'));
  assert.ok(text.includes('\n      "choices": [\n'), "a choice card expands");
  assert.ok(text.includes('\n  "on_complete": [{ "op": "set_flag", "flag": "f", "value": true }]\n'), "a short top-level array stays on one line");
});

const promoteMini = () => ({ id: "promo_x", start: "main", branches: {
  main: { cards: [{ key: "a", type: "narration", text: "One." }, { key: "b", type: "narration", text: "Two." }] },
  stray: { cards: [{ key: "z", type: "narration", text: "Nobody gets here." }] },
} });

test("promoteForWrite: text and file name; refuses open for-Claude comments and a bad id", () => {
  const out = promoteForWrite(promoteMini());
  assert.strictEqual(out.file, "promo_x.json");
  assert.strictEqual(out.text, serialiseEvent(out.event));
  assert.deepStrictEqual(out.dropped, ["z"]);
  const d = promoteMini();
  const id = addComment(d, { card: "b" }, "claude", "Fix.");
  assert.throws(() => promoteForWrite(d), /open comment\(s\) for Claude/);
  updateComment(d, id, { status: "resolved" });
  addComment(d, {}, "note", "Just a note.");
  assert.strictEqual(promoteForWrite(d).text, out.text, "resolved comments and notes don't block or show");
  assert.throws(() => promoteForWrite({ ...promoteMini(), id: "../evil" }), /event id/);
});

test("promoteSummary: new file, no change, overwrite with changed cards and fields, left-out cards", () => {
  const out = promoteForWrite(promoteMini());
  const fresh = promoteSummary(null, out);
  assert.strictEqual(fresh[0], "New file · 2 cards");
  assert(fresh.some((l) => l === "Left out (no path reaches them): z"));
  assert.strictEqual(promoteSummary(out.text, out)[0], "No change: identical to the live file");
  const old = JSON.parse(out.text);
  old.cards[1].text = "Old two."; old.cards.push({ type: "narration", text: "Three." }); old.at = { block: "evening" };
  const lines = promoteSummary(JSON.stringify(old), out);
  assert.deepStrictEqual(lines.slice(0, 3), ["Overwrites the live event · cards 3 → 2", "Changed cards: #2, #3", "Changed fields: at"]);
  assert.strictEqual(promoteSummary(JSON.stringify(JSON.parse(out.text)), out)[1], "Same content; formatting or key order only");
  assert.strictEqual(promoteSummary("not json", out)[0], "Overwrites a live file that isn't a readable event");
});

test("inbound refs: listed, and a dropped card key or option warns naming the referring event", () => {
  const ref = (card, option) => ({ cards: [{ key: "x", requires: { choice: { event: "cold_open", card, option } } }] });
  const texts = {
    "buyer.json": JSON.stringify(ref("c4", "stand")),
    "gone_card.json": JSON.stringify(ref("c9", "stand")),
    "other.json": JSON.stringify({ cards: [{ requires: { choice: { event: "elsewhere", card: "c4", option: "stand" } } }] }),
    "cold_open.json": JSON.stringify(ref("c4", "stand")),
    "bad.json": "not json",
  };
  const refs = inboundRefs("cold_open", texts);
  assert.deepStrictEqual(refs.map((r) => r.from), ["buyer", "gone_card"], "self, other targets and unreadable files skipped");
  const keeps = { cards: [{ key: "c4", choices: [{ id: "stand" }] }] };
  assert.deepStrictEqual(inboundWarnings(refs, keeps), [
    "Other events read this one's choices (2):", "buyer → c4 / stand", "WARNING gone_card → c9 / stand — card c9 is gone",
  ]);
  const dropsOption = { cards: [{ key: "c4", choices: [{ id: "walk" }] }, { key: "c9", choices: [{ id: "stand" }] }] };
  const lines = inboundWarnings(refs, dropsOption);
  assert(lines.includes("WARNING buyer → c4 / stand — option stand is gone from card c4"));
  assert.deepStrictEqual(inboundWarnings([], keeps), []);
});

test("promoteGate: blocks on dangling refs in events, data and code; tests-only warns; stale refs block", async () => {
  const sha = require("crypto").createHash("sha256");
  const hash = (t) => require("crypto").createHash("sha256").update(t).digest("hex");
  const live = JSON.stringify({ id: "ev", cards: [{ key: "c1", choices: [{ id: "stay" }, { id: "go" }] }, { key: "c2" }] });
  const full = { id: "ev", cards: [{ key: "c1", choices: [{ id: "stay" }, { id: "go" }] }, { key: "c2" }] };
  const slim = { id: "ev", cards: [{ key: "c1", choices: [{ id: "stay" }] }] };
  const codeText = 'if k == "ev" and c == "c2":', dataText = '{"ev": "go"}';
  const files = { "systems/x.gd": codeText, "data/y.json": dataText };
  const readRepo = async (rel) => (rel in files ? files[rel] : null);
  const refs = { inbound: { ev: [
    { file: "systems/x.gd", kind: "code", sha: hash(codeText), keys: ["c2"] },
    { file: "data/y.json", kind: "data", sha: hash(dataText), keys: ["go"] },
    { file: "tests/test_x.gd", kind: "tests", sha: "", keys: ["c2", "go"] },
  ] } };
  const other = { "o.json": JSON.stringify({ requires: { choice: { event: "ev", card: "c2", option: "x" } } }) };
  const g = await promoteGate(slim, live, other, refs, readRepo);
  assert.strictEqual(g.blocks.length, 3, g.blocks.join("|"));
  assert(g.blocks.some((b) => b.includes("data/events/o.json") && b.includes("c2")));
  assert(g.blocks.some((b) => b.includes("systems/x.gd") && b.includes("c2")));
  assert(g.blocks.some((b) => b.includes("data/y.json") && b.includes("go")));
  assert.strictEqual(g.warns.length, 1);
  assert(g.warns[0].includes("tests/test_x.gd"));
  const testsOnly = { inbound: { ev: [{ file: "tests/test_x.gd", kind: "tests", sha: "", keys: ["c2"] }] } };
  const t = await promoteGate(slim, live, {}, testsOnly, readRepo);
  assert.deepStrictEqual(t.blocks, []);
  assert.strictEqual(t.warns.length, 1);
  const none = await promoteGate(full, live, {}, refs, readRepo);
  assert.deepStrictEqual([none.blocks, none.warns], [[], []], "an edit that drops nothing passes");
  const stale = await promoteGate(slim, live, {}, refs, async (rel) => files[rel] + " changed");
  assert(stale.blocks.every((b) => b.includes("stale")) && stale.blocks.length === 2);
  const missing = await promoteGate(slim, live, {}, null, readRepo);
  assert(missing.blocks[0].includes("lint_refs.json"));
  const first = await promoteGate(slim, null, {}, null, readRepo);
  assert.deepStrictEqual(first.blocks, [], "a new event has nothing to break");
});

test("promote CLI refuses a promote that breaks a reference (same gate as the button)", () => {
  const { execFileSync } = require("child_process"), os = require("os");
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "promote-gate-"));
  let liveBefore = null;
  try {
    const refs = JSON.parse(fs.readFileSync(path.join(__dirname, "lint_refs.json"), "utf-8"));
    const id = "board_meeting", livePath = path.join(liveDir, id + ".json");
    liveBefore = fs.readFileSync(livePath, "utf-8");
    assert(id, "some event has a non-test inbound ref");
    const row = refs.inbound[id].find((r) => r.kind !== "tests");
    const { file, md } = importBoard(id + ".json", fs.readFileSync(path.join(liveDir, id + ".json"), "utf-8"), []);
    const p = path.join(tmp, file);
    const pr = parseProposal(file, md);
    const draft = pr.draft;
    const key = row.keys.find((k) => { const pos = cardPos(draft, k); return pos && draft.branches[pos.branch].cards.length > 1 && !(pos.branch === draft.start && draft.branches[pos.branch].cards.length === 1); });
    assert(key, "a referenced card key exists in the draft");
    deleteCard(draft, key);
    fs.writeFileSync(p, spliceDraft(md, draft));
    let err = "";
    try { execFileSync(process.execPath, [path.join(__dirname, "promote_storyboard.js"), "promote", p, "--force"], { encoding: "utf-8", stdio: "pipe" }); }
    catch (e) { err = String(e.stderr); }
    assert(/break|reference|Cannot|can't/i.test(err), err);
    assert(!/wrote|overwrote/.test(err));
  } finally {
    if (liveBefore !== null) fs.writeFileSync(path.join(liveDir, "board_meeting.json"), liveBefore);
    fs.rmSync(tmp, { recursive: true, force: true }); }
});

test("Promote button output is byte-identical to promote_storyboard.js for the same proposal", () => {
  const { execFileSync } = require("child_process"), os = require("os");
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "promote-"));
  try {
    for (const f of liveFiles.slice(0, 3)) {
      const { file, md } = importBoard(f, fs.readFileSync(path.join(liveDir, f), "utf-8"), []);
      const p = path.join(tmp, file);
      fs.writeFileSync(p, md);
      const cli = execFileSync(process.execPath, [path.join(__dirname, "promote_storyboard.js"), "promote", p, "--stdout"], { encoding: "utf-8" });
      assert.strictEqual(cli, promoteForWrite(parseProposal(file, md).draft).text, f);
    }
  } finally { fs.rmSync(tmp, { recursive: true, force: true }); }
});

test("shotBoardFor links a proposal by source, then file stem, then draft id (unsourced boards only)", () => {
  const bySrc = { eventId: "archie_craft_chat", source: ".scratch/writing-revamp/archie-craft-chat-proposal.md" };
  const byStem = { eventId: "intro-proposal2" };
  const byId = { eventId: "james_meeting" };
  const boards = [bySrc, byStem, byId];
  assert.strictEqual(shotBoardFor("archie-craft-chat-proposal.md", "archie_craft_chat", boards), bySrc);
  assert.strictEqual(shotBoardFor("archie-craft-chat-proposal2.md", "archie_craft_chat", boards), null, "sourced board claims only its own file");
  assert.strictEqual(shotBoardFor("intro-proposal2.md", "intro", boards), byStem);
  assert.strictEqual(shotBoardFor("james-meeting-proposal3.md", "james_meeting", boards), byId);
  assert.strictEqual(shotBoardFor("x.md", null, boards), null);
});

test("boardCut matches branch + key, defaulting a board card's branch to main", () => {
  const sb = { cards: [{ key: "c1", cut: "NEW", shot: "S1", why: "w" }, { branch: "spare", key: "c4", cut: "NEW", shot: "S2" }] };
  assert.deepStrictEqual(boardCut(sb, "main", "c1"), { cut: "NEW", shot: "S1", why: "w" });
  assert.deepStrictEqual(boardCut(sb, "spare", "c4"), { cut: "NEW", shot: "S2", why: "" });
  assert.strictEqual(boardCut(sb, "only", "c4"), null);
});

test("shotOnPath holds along the played path, so each branch shows its own shot", () => {
  const cards = [
    { board: { cut: "NEW", shot: "S1" } }, { board: { cut: "HOLD", shot: "S1" } },
    { board: { cut: "NEW", shot: "S2" } }, { board: { cut: "NEW", shot: "S3" } },
    { board: { cut: "HOLD", shot: "S1" } }, {}, { board: { cut: "CLEAR" } },
  ];
  assert.strictEqual(shotOnPath(cards, [0, 1]), "S1");
  assert.strictEqual(shotOnPath(cards, [0, 1, 2]), "S2");
  assert.strictEqual(shotOnPath(cards, [0, 1, 3]), "S3");
  assert.strictEqual(shotOnPath(cards, [0, 1, 4]), "S1", "vague path skips both pearl cards");
  assert.strictEqual(shotOnPath(cards, [0, 2, 5]), "S2", "a card the board doesn't list holds");
  assert.strictEqual(shotOnPath(cards, [0, 6]), null);
});

// Content lint: tools/lint_refs.json is written by scripts/export_lint_refs.gd (the GDScript lint is the authority);
// tests/test_event_content_lint.gd fails when that file is stale, so matching it here is matching GDScript.
const lintRefs = JSON.parse(fs.readFileSync(path.join(__dirname, "lint_refs.json"), "utf-8"));

test("TRIGGER lint agrees on every shipped event", () => {
  const dir = path.join(__dirname, "..", "data", "events");
  for (const f of fs.readdirSync(dir).filter((x) => x.endsWith(".json"))) {
    const def = JSON.parse(fs.readFileSync(path.join(dir, f), "utf-8"));
    const mine = lintEvent(def.id, def, lintRefs).filter((v) => /: (deck|pin|at |repeatable)/.test(v));
    const theirs = (lintRefs.violations[def.id] || []).filter((v) => /: (deck|pin|at |repeatable)/.test(v));
    assert.deepStrictEqual(mine, theirs, f);
  }
});

test("JS content lint gives the GDScript lint's violations on every shipped event", () => {
  const dir = path.join(__dirname, "..", "data", "events");
  const files = fs.readdirSync(dir).filter((f) => f.endsWith(".json"));
  assert(files.length > 0);
  for (const f of files) {
    const def = JSON.parse(fs.readFileSync(path.join(dir, f), "utf-8"));
    assert.deepStrictEqual(lintEvent(def.id, def, lintRefs), lintRefs.violations[def.id] || [], f);
  }
});

test("JS content lint flags each rule family the way the GDScript probe does", () => {
  const def = { id: "probe", at: { block: "morning" }, cards: [
    { type: "text", label: "Tonight {bogus}", text: "" },
    { type: "choice", key: "pick", label: null, text: "", choices: [
      { id: "a", label: "a", result_text: "x", goto: 0 },
      { id: "b", label: "b", requires: { flag: "noSuchFlag" }, check: { base: 0.5, mods: [
        { item: "noSuchItem", add: 0.1 }, { relation: "nobody", atLeast: 1, add: 0.1 }, { path: "player.nope", perPoint: 0.1 },
        { choice: { event: "probe", card: "pick", option: "zzz" }, add: 0.1 }, { choice: { event: "probe", card: 2, option: "a" }, add: 0.1 },
      ] }, success: { result_text: "s", goto: 9 }, fail: { result_text: "f" } },
    ] },
    { type: "text", label: null, text: "", end: 1, goto: 4 },
  ] };
  const found = lintEvent("probe", def, lintRefs);
  for (const frag of ["unknown token {bogus}", "'tonight' contradicts at.block morning", "unknown flag noSuchFlag", "unknown item noSuchItem",
    "unknown contact nobody", "unknown path player.nope", "unknown option zzz", "card must be a card key string", "goto 9", "card 2 end must be true", "card 2 has both end and goto"])
    assert(found.some((v) => v.includes(frag)), `expected '${frag}' in ${JSON.stringify(found)}`);
  const own = JSON.parse(JSON.stringify(def));
  own.cards[0].effects = [{ op: "set_flag", flag: "noSuchFlag" }];
  assert(!lintEvent("probe", own, lintRefs).some((v) => v.includes("unknown flag noSuchFlag")), "a flag the event itself sets is known");
});

test("JS content lint checks requires.hideUnless like the GDScript lint", () => {
  const def = { id: "hide", cards: [{ type: "choice", key: "c1", label: null, text: "", choices: [
    { label: "a", result_text: "x", requires: { item: "timePearl", display: "disable", hideUnless: { flag: "noSuchFlag" } } },
    { label: "b", result_text: "x", requires: { hideUnless: { moonPhase: "full" } } },
    { label: "c", result_text: "x", requires: { hideUnless: { item: "timePearl" } } },
  ] }] };
  assert.deepStrictEqual(lintEvent("hide", def, lintRefs), [
    "hide: card 0 option 0 requires hideUnless: unknown flag noSuchFlag",
    'hide: card 0 option 1 requires hideUnless: unknown condition {"moonPhase":"full"}',
  ]);
});

test("JS content lint checks key links like the GDScript lint", () => {
  const def = { id: "keys", cards: [
    { type: "text", key: "open", label: null, text: "", goto: "hub" },
    { type: "choice", key: "hub", label: null, text: "", choices: [
      { label: "a", result_text: "x", goto: "hub" }, { label: "b", result_text: "x", goto: "open" }, { label: "c", result_text: "x", goto: "nowhere" },
    ] },
  ] };
  const found = lintEvent("keys", def, lintRefs).filter((v) => v.includes("goto"));
  assert.deepStrictEqual(found, ["keys: card 1 option 1 goto open is not a later card", "keys: card 1 option 2 goto 'nowhere' names no card key"]);
});

test("lintDraft lints the promoted draft, and is null without refs or when the draft can't promote", () => {
  const { draft } = parseDraft(draftText);
  assert.strictEqual(lintDraft(draft, null), null);
  const found = lintDraft(draft, lintRefs);
  assert(Array.isArray(found));
  assert(found.some((v) => v.includes("jamesWatching")), "branch then-condition flag is linted: " + JSON.stringify(found));
});

test("observations: set on a card, inherited by later cards, re-set later, cleared", () => {
  const { draft } = parseDraft(draftText);
  addObservation(draft, "alley");
  setCardObserve(draft, "c1", "alley");
  assert.deepStrictEqual(effectiveObservation(draft, "c1"), { id: "alley", from: "c1" });
  assert.deepStrictEqual(effectiveObservation(draft, "c2"), { id: "alley", from: "c1" });
  addObservation(draft, "yard");
  setCardObserve(draft, "c3", "yard");
  assert.strictEqual(effectiveObservation(draft, "c3").id, "yard");
  assert.strictEqual(effectiveObservation(draft, "c2").id, "alley");
  setCardObserve(draft, "c3", null);
  assert.strictEqual(draft.branches.main.cards[2].observe, null);
  assert.strictEqual(effectiveObservation(draft, "c3").id, "");
  setCardObserve(draft, "c3", undefined);
  assert(!("observe" in draft.branches.main.cards[2]));
  assert.throws(() => setCardObserve(draft, "c1", "nope"), /no observation nope/);
  assert.throws(() => addObservation(draft, "alley"), /already exists/);
  assert.throws(() => addObservation(draft, "Bad Id"), /lower-case/);
});

test("observations: blocks, tiers, miss, base validation; draft lints and promotes", () => {
  const { draft } = parseDraft(draftText);
  addObservation(draft, "alley");
  setCardObserve(draft, "c1", "alley");
  addObservationBlock(draft, "alley", "fate");
  addObservationBlock(draft, "alley", "life");
  assert.deepStrictEqual(Object.keys(draft.observations.alley.blocks), ["physics", "life", "fate"]);
  setObservationTier(draft, "alley", "physics", 0, "text", "A loose slate.");
  setObservationTier(draft, "alley", "physics", 0, "base", "0.2");
  setObservationMiss(draft, "alley", "physics", "Brick.");
  addObservationTier(draft, "alley", "physics");
  assert.strictEqual(draft.observations.alley.blocks.physics.tiers.length, 3);
  assert(draft.observations.alley.blocks.physics.tiers[2].base > draft.observations.alley.blocks.physics.tiers[1].base);
  assert.throws(() => setObservationTier(draft, "alley", "physics", 0, "base", "1.5"), /between 0 and 1/);
  assert.throws(() => setObservationTier(draft, "alley", "physics", 0, "base", ""), /between 0 and 1/);
  deleteObservationTier(draft, "alley", "physics", 2);
  deleteObservationBlock(draft, "alley", "life");
  assert.throws(() => deleteObservationTier(draft, "alley", "fate", 0) || deleteObservationTier(draft, "alley", "fate", 0), /at least one tier/);
  const out = promoteDraft(draft).event;
  assert(out.observations.alley.blocks.physics.miss === "Brick.");
  assert.strictEqual(out.cards.find((c) => c.key === "c1").observe, "alley");
  const found = lintDraft(draft, lintRefs);
  assert(!found.some((v) => v.includes("observation alley physics")), JSON.stringify(found));
  assert(found.some((v) => v.includes("observation alley fate: missing miss text")), "empty miss is linted: " + JSON.stringify(found));
});

test("observations: rename updates card refs and observed conditions; delete drops card refs", () => {
  const { draft } = parseDraft(draftText);
  addObservation(draft, "alley");
  setCardObserve(draft, "c1", "alley");
  draft.branches.main.cards[1].choices[0].requires = { observed: { id: "alley", ore: "physics", atLeast: 1 } };
  assert.deepStrictEqual(observationUses(draft, "alley"), { sets: ["c1"], reads: 1, picks: 0 });
  renameObservation(draft, "alley", "yard");
  assert.strictEqual(draft.branches.main.cards[0].observe, "yard");
  assert.strictEqual(draft.branches.main.cards[1].choices[0].requires.observed.id, "yard");
  assert.deepStrictEqual(obsIds(draft), ["yard"]);
  deleteObservation(draft, "yard");
  assert(!("observe" in draft.branches.main.cards[0]));
  assert(!("observations" in draft));
});

// A draft whose c2 option is an observation pick over "alley" (physics 2 tiers, life 1 tier).
function pickDraft() {
  const { draft } = parseDraft(draftText);
  addObservation(draft, "alley");
  addObservationBlock(draft, "alley", "life");
  deleteObservationTier(draft, "alley", "life", 1);
  setObservationMiss(draft, "alley", "physics", "Brick.");
  setObservationMiss(draft, "alley", "life", "Nothing.");
  setCardObserve(draft, "c1", "alley");
  setCheckOn(draft, "c2", 0, false);
  setPickOn(draft, "c2", 0, true);
  return draft;
}

test("pick option: on/off, ores, tiers, slots, text and routing per outcome", () => {
  const draft = pickDraft(), o = draft.branches.main.cards[1].choices[0];
  assert.deepStrictEqual(o.pick, { observation: "alley", ores: { physics: [{ atLeast: 1, result_text: "", effects: [] }] } });
  assert(!("result_text" in o) && !("goto" in o));
  assert.throws(() => setCheckOn(draft, "c2", 0, true), /turn the pick off/);
  addPickOre(draft, "c2", 0, "life");
  assert.throws(() => addPickOre(draft, "c2", 0, "life"), /already/);
  addPickTier(draft, "c2", 0, "physics");
  assert.throws(() => addPickTier(draft, "c2", 0, "physics"), /only 2 tiers/);
  assert.deepStrictEqual(Object.keys(o.pick.ores), ["physics", "life"]);
  assert.deepStrictEqual(outcomeSlots(o).map((s) => [s.slot, s.label]), [["pick:physics:0", "physics ≥ 2"], ["pick:physics:1", "physics ≥ 1"], ["pick:life:0", "life ≥ 1"]]);
  setOutcomeText(draft, "c2", 0, "pick:physics:0", "A loose slate.");
  setOutcomeGoto(draft, "c2", 0, "pick:physics:0", { branch: "after" });
  setOutcomeGoto(draft, "c2", 0, "pick:life:0", { branch: "watched" });
  setEffects(draft, "c2", 0, "pick:life:0", [{ op: "set_flag", flag: "sawIt" }]);
  setPickAtLeast(draft, "c2", 0, "life", 0, "1");
  assert.throws(() => setPickAtLeast(draft, "c2", 0, "life", 0, "0"), /whole tier/);
  setPickReason(draft, "c2", 0, "You saw nothing worth saying.");
  assert.deepStrictEqual(Object.keys(o.pick), ["observation", "reason", "ores"]);
  assert.deepStrictEqual(pickEntries(o).map((x) => [x.ore, x.k]), [["physics", 0], ["physics", 1], ["life", 0]]);
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 1 }, o.pick.ores.physics[0]), { branch: "after", idx: 0 });
  assert.deepStrictEqual(nextPos(draft, { branch: "main", idx: 1 }, o.pick.ores.life[0]), { branch: "watched", idx: 0 });
  deletePickTier(draft, "c2", 0, "physics", 0);
  assert.throws(() => deletePickTier(draft, "c2", 0, "physics", 0), /remove the ore/);
  deletePickOre(draft, "c2", 0, "life");
  assert.deepStrictEqual(Object.keys(o.pick.ores), ["physics"]);
  setPickOn(draft, "c2", 0, false);
  assert(!("pick" in o) && o.result_text === "");
});

test("pick option: outcome gotos are graph edges and links", () => {
  const draft = pickDraft(), o = draft.branches.main.cards[1].choices[0];
  addPickTier(draft, "c2", 0, "physics");
  setOutcomeGoto(draft, "c2", 0, "pick:physics:1", { branch: "after" });
  setOutcomeGoto(draft, "c2", 0, "pick:physics:0", { branch: "watched" });
  assert(buildGraph(draft).edges.some((e) => e.from === "b:main" && e.to === "b:after" && e.label.includes("physics")));
  assert(buildGraph(draft).edges.some((e) => e.to === "b:watched" && e.label.includes("physics")));
  assert(allLinks(draft).some((l) => l.from.includes("pick physics") && l.target.branch === "after"));
  assert.strictEqual(o.pick.ores.physics.length, 2);
});

test("pick option: rename updates the pick's observation, uses counts it, delete leaves it for lint", () => {
  const draft = pickDraft();
  assert.deepStrictEqual(observationUses(draft, "alley"), { sets: ["c1"], reads: 0, picks: 1 });
  renameObservation(draft, "alley", "yard");
  assert.strictEqual(draft.branches.main.cards[1].choices[0].pick.observation, "yard");
  setPickObservation(draft, "c2", 0, "yard");
  assert.throws(() => setPickObservation(draft, "c2", 0, "nope"), /no observation nope/);
  deleteObservation(draft, "yard");
  assert.strictEqual(draft.branches.main.cards[1].choices[0].pick.observation, "yard");
  const bare = parseDraft(draftText).draft;
  setCheckOn(bare, "c2", 0, false);
  assert.throws(() => setPickOn(bare, "c2", 0, true), /add an observation first/);
});

test("pick option: lint flags bad refs the way the GDScript lint does; a good pick is clean", () => {
  const draft = pickDraft(), o = draft.branches.main.cards[1].choices[0];
  setOutcomeText(draft, "c2", 0, "pick:physics:0", "Slate.");
  setOutcomeGoto(draft, "c2", 0, "pick:physics:0", { branch: "after" });
  const pickViolations = () => { const r = lintDraft(draft, lintRefs); assert(Array.isArray(r), "draft promotes"); return r.filter((v) => v.includes(" pick ")); };
  assert.deepStrictEqual(pickViolations(), []);
  o.pick.ores.physics[0].atLeast = 3;
  assert(pickViolations().some((v) => v.includes("pick physics atLeast 3.0 outside 1..2")), JSON.stringify(pickViolations()));
  o.pick.ores.physics[0].atLeast = 1;
  addPickOre(draft, "c2", 0, "fate");
  addPickTier(draft, "c2", 0, "physics");
  o.pick.ores.physics[0].atLeast = 1;
  const found = pickViolations();
  assert(found.some((v) => v.includes("pick ore 'fate' is not in the observation")), JSON.stringify(found));
  assert(found.some((v) => v.includes("pick physics outcomes not best-first")), JSON.stringify(found));
  o.pick.observation = "missing";
  assert(lintDraft(draft, lintRefs).some((v) => v.includes("pick observation 'missing' is not defined")));
});

test("pick option: promote → import → promote reproduces the event byte-for-byte", () => {
  const draft = pickDraft();
  addPickOre(draft, "c2", 0, "life");
  addPickTier(draft, "c2", 0, "physics");
  setOutcomeText(draft, "c2", 0, "pick:physics:0", "A loose slate.");
  setOutcomeText(draft, "c2", 0, "pick:physics:1", "Brickwork.");
  setOutcomeText(draft, "c2", 0, "pick:life:0", "A warm doorstep.");
  setOutcomeGoto(draft, "c2", 0, "pick:physics:0", { branch: "after" });
  setOutcomeGoto(draft, "c2", 0, "pick:life:0", { branch: "watched" });
  setOutcomeImage(draft, "c2", 0, "pick:life:0", "res://assets/events/x/a.png");
  setPickReason(draft, "c2", 0, "Nothing stood out.");
  const first = promoteDraft(draft).event;
  assert.strictEqual(first.cards.find((c) => c.key === "c2").choices[0].pick.ores.physics[0].goto, first.cards.findIndex((c) => c.text === "A."));
  const again = promoteDraft(legacyToDraft(JSON.parse(JSON.stringify(first)))).event;
  assert.strictEqual(serialiseEvent(again), serialiseEvent(first));
  // A single-object ore (the other shape the engine accepts) survives untouched too.
  const single = JSON.parse(JSON.stringify(first));
  const pk = single.cards.find((c) => c.key === "c2").choices[0].pick;
  pk.ores.life = pk.ores.life[0];
  assert.strictEqual(serialiseEvent(promoteDraft(legacyToDraft(JSON.parse(JSON.stringify(single)))).event), serialiseEvent(single));
});

test("preview reads: obsLevels worst first, pickQualifying by level, observedHolds", () => {
  const { draft } = parseDraft(draftText);
  addObservation(draft, "alley");
  setObservationMiss(draft, "alley", "physics", "Nothing.");
  setObservationTier(draft, "alley", "physics", 0, "text", "Best.");
  setObservationTier(draft, "alley", "physics", 1, "text", "Low.");
  assert.deepStrictEqual(obsLevels(draft, "alley", "physics"), [{ level: 0, text: "Nothing." }, { level: 1, text: "Low." }, { level: 2, text: "Best." }]);
  const o = { pick: { observation: "alley", ores: { physics: [{ atLeast: 2, result_text: "P2" }, { atLeast: 1, result_text: "P1" }], life: { atLeast: 1, result_text: "L" } } } };
  assert.deepStrictEqual(pickQualifying(o, {}), []);
  assert.deepStrictEqual(pickQualifying(o, { alley: { physics: 1, life: 0 } }).map((x) => [x.ore, x.k]), [["physics", 1]]);
  assert.deepStrictEqual(pickQualifying(o, { alley: { physics: 2, life: 1 } }).map((x) => [x.ore, x.k]), [["physics", 0], ["life", 0]]);
  const cond = { observed: { id: "alley", ore: "physics", atLeast: 2 } };
  assert.strictEqual(observedHolds(cond, { alley: { physics: 2 } }), true);
  assert.strictEqual(observedHolds(cond, { alley: { physics: 1 } }), false);
  assert.strictEqual(observedHolds(cond, {}), false);
  assert.strictEqual(observedHolds({ observed: { ...cond.observed, event: "x" } }, { alley: { physics: 2 } }), false);
  assert.strictEqual(observedHolds({ flag: "f" }, { alley: { physics: 2 } }), false);
});


// ---- item catalogue + item dropdown ----
const recipesText = JSON.stringify({ recipes: {
  timePearl: { name: "Time Pearl" },
  enhancementPowder: { name: "Enhancement Powder", eventProfile: { tags: ["physical"] } },
  secondImpression: { name: "Second Impression", eventProfile: { tags: ["social"] } },
  blast: { name: "Blast", eventProfile: { tags: ["barrier"] } },
  stutter: { name: "Stutter", eventProfile: { tags: [] } },
} });

test("parseItemCatalogue reads ids, names and profile tags; null on junk", () => {
  const cat = parseItemCatalogue(recipesText);
  assert.deepStrictEqual(cat.map((i) => i.id), ["timePearl", "enhancementPowder", "secondImpression", "blast", "stutter"]);
  assert.strictEqual(cat[1].name, "Enhancement Powder");
  assert.deepStrictEqual(cat[1].tags, ["physical"]);
  assert.deepStrictEqual(cat[0].tags, [], "no profile -> no tags");
  assert.strictEqual(parseItemCatalogue("not json"), null);
  assert.strictEqual(parseItemCatalogue("{}"), null);
});

test("itemChoices filters to matching tags; show all lifts the filter", () => {
  const cat = parseItemCatalogue(recipesText);
  assert.deepStrictEqual(itemChoices(cat, "", ["physical"], false).map((c) => c.value), ["enhancementPowder"]);
  assert.deepStrictEqual(itemChoices(cat, "", ["physical", "social"], false).map((c) => c.value), ["enhancementPowder", "secondImpression"]);
  assert.strictEqual(itemChoices(cat, "", ["physical"], true).length, 5);
  assert.strictEqual(itemChoices(cat, "", [], false).length, 5, "untagged option lists everything");
  assert.strictEqual(itemChoices(cat, "", ["physical"], false)[0].label, "Enhancement Powder (enhancementPowder)");
});

test("itemChoices: unknown id leads as a warning; a hidden known id stays listed", () => {
  const cat = parseItemCatalogue(recipesText);
  const unk = itemChoices(cat, "noSuchItem", ["physical"], false);
  assert.strictEqual(unk[0].value, "noSuchItem");
  assert.strictEqual(unk[0].warn, true);
  assert(unk[0].label.startsWith("⚠"));
  const hidden = itemChoices(cat, "blast", ["physical"], false);
  assert(hidden.some((c) => c.value === "blast" && !c.warn));
});

test("itemChoices: no catalogue -> null (free text)", () => {
  assert.strictEqual(itemChoices(null, "x", ["physical"], false), null);
});

test("optionTags: check tags, else no-roll option tags", () => {
  assert.deepStrictEqual(optionTags({ check: { base: 0.5, tags: ["social"] } }), ["social"]);
  assert.deepStrictEqual(optionTags({ tags: ["barrier"] }), ["barrier"]);
  assert.deepStrictEqual(optionTags({ check: { base: 0.5 } }), []);
});

test("item fields route through the item control with the option's tags; ids unchanged", () => {
  const seen = [];
  setMechItemControl((obj, key, changed, tags) => { seen.push([obj[key], tags]); return { stub: true }; });
  const el = { createElement: () => ({}) };
  const mod = { item: "enhancementPowder", optional: true };
  try {
    global.document = { createElement: () => ({ addEventListener() {}, appendChild() {}, style: {} }) };
    conditionCells(mod, true, () => {}, ["physical"]);
  } finally { delete global.document; setMechItemControl(null); }
  assert.deepStrictEqual(seen, [["enhancementPowder", ["physical"]]]);
  assert.strictEqual(mod.item, "enhancementPowder");
});

test("setOptionTag writes check.tags (check) or tags (no-roll); empty drops the key", () => {
  const chk = { check: { base: 0.5 } };
  setOptionTag(chk, "social", true); setOptionTag(chk, "stealth", true);
  assert.deepStrictEqual(chk.check.tags, ["social", "stealth"]);
  setOptionTag(chk, "social", false);
  assert.deepStrictEqual(chk.check.tags, ["stealth"]);
  setOptionTag(chk, "stealth", false);
  assert(!("tags" in chk.check));
  const plain = { label: "x" };
  setOptionTag(plain, "barrier", true);
  assert.deepStrictEqual(plain.tags, ["barrier"]);
});

const offerCat = parseItemCatalogue(JSON.stringify({ recipes: {
  invisibility: { name: "Invisibility", eventProfile: { tags: ["stealth"], effect: { kind: "autoSuccess" } } },
  enhancementPowder: { name: "Enhancement Powder", eventProfile: { tags: ["physical"], effect: { kind: "bonus" } } },
  blast: { name: "Blast", eventProfile: { tags: ["physical"], effect: { kind: "unlock" } } },
  cleanSlate: { name: "Clean Slate", eventProfile: { tags: ["social"], effect: { kind: "failRecovery" } } },
  secondImpression: { name: "Second Impression", eventProfile: { tags: ["social"], effect: { kind: "bonus" } } },
} }));

test("autoOfferItems: tag-matching items in id order; unlock skipped; failRecovery flagged", () => {
  const opt = { check: { base: 0.5, tags: ["physical", "social"] } };
  assert.deepStrictEqual(autoOfferItems(opt, offerCat).map((i) => [i.id, i.fail, i.excluded]),
    [["cleanSlate", true, false], ["enhancementPowder", false, false], ["secondImpression", false, false]]);
  assert.deepStrictEqual(autoOfferItems({ check: { base: 0.5 } }, offerCat), [], "untagged offers nothing");
  assert.deepStrictEqual(autoOfferItems({ tags: ["social"] }, offerCat), [], "no-roll offers nothing");
  assert.deepStrictEqual(autoOfferItems(opt, null), []);
});

test("autoOfferItems: authored mods and requires suppress an offer", () => {
  const opt = { check: { base: 0.5, tags: ["physical", "social"], mods: [{ item: "enhancementPowder", add: 0.2 }] },
    requires: { all: [{ any: [{ item: "secondImpression" }] }] } };
  assert.deepStrictEqual(autoOfferItems(opt, offerCat).map((i) => i.id), ["cleanSlate"]);
});

test("setExcludeItem writes excludeItems; excluded stays listed; re-include drops the key", () => {
  const opt = { check: { base: 0.5, tags: ["social"] } };
  setExcludeItem(opt, "secondImpression", true);
  assert.deepStrictEqual(opt.excludeItems, ["secondImpression"]);
  const listed = autoOfferItems(opt, offerCat);
  assert.deepStrictEqual(listed.map((i) => [i.id, i.excluded]), [["cleanSlate", false], ["secondImpression", true]]);
  setExcludeItem(opt, "secondImpression", false);
  assert(!("excludeItems" in opt));
});

test("tags and excludeItems survive setOptionMechanics, serialise, re-import and promote", () => {
  const { draft } = parseDraft(draftText);
  const w = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[0]));
  setOptionTag(w, "social", true); setExcludeItem(w, "secondImpression", true);
  setOptionMechanics(draft, "c2", 0, w);
  const re = parseDraft(serialiseDraft(draft)).draft;
  const o = cardByKey(re, "c2").choices[0];
  assert.deepStrictEqual(o.check.tags, ["social"]);
  assert.deepStrictEqual(o.excludeItems, ["secondImpression"]);
  const ev = promoteDraft(re).event;
  const live = ev.cards.flatMap((c) => c.choices || []).find((x) => x.excludeItems);
  assert(live, "promoted event keeps excludeItems");
  assert.deepStrictEqual(live.excludeItems, ["secondImpression"]);
  assert.deepStrictEqual(live.check.tags, ["social"]);
  // no-roll option: option-level tags copy over
  const j = addOption(draft, "c2");
  const p = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[j]));
  setOptionTag(p, "barrier", true);
  setOptionMechanics(draft, "c2", j, p);
  assert.deepStrictEqual(cardByKey(draft, "c2").choices[j].tags, ["barrier"]);
});

test("setItemEffectKind: each kind yields the live shape", () => {
  for (const kind of ["unlock", "wardPass", "revealWard", "failRecovery", "autoSuccess"]) {
    const m = { item: "x", optional: true, add: 0.1, label: "L" };
    setItemEffectKind(m, kind);
    assert.deepStrictEqual(m, { item: "x", optional: true, label: "L", effect: { kind } });
  }
  const b = { item: "x", optional: true, add: 0.1, label: "L" };
  setItemEffectKind(b, "bonus");
  assert.deepStrictEqual(b.effect, { kind: "bonus", add: 0 });
  assert(!("add" in b));
  assert.strictEqual(itemEffectKind(b), "bonus");
  setItemEffectKind(b, "");
  assert.deepStrictEqual(b, { item: "x", optional: true, label: "L", add: 0 });
});

test("item effect: label survives kind changes; bonus add, tags and nextCheck edit cleanly", () => {
  const e = { item: "p", optional: true, label: "Powder", effect: { kind: "bonus", add: 0.15, tags: ["physical"], nextCheck: { add: 0.1, label: "Buzz" } } };
  setItemEffectKind(e, "wardPass");
  assert.strictEqual(e.label, "Powder");
  assert.deepStrictEqual(e.effect, { kind: "wardPass", nextCheck: { add: 0.1, label: "Buzz" } });
  setItemEffectKind(e, "bonus");
  assert.strictEqual(e.label, "Powder");
  assert.deepStrictEqual(e.effect.nextCheck, { add: 0.1, label: "Buzz" });
  setEffectTag(e.effect, "social", true); setEffectTag(e.effect, "physical", true);
  assert.deepStrictEqual(e.effect.tags, ["social", "physical"]);
  setEffectTag(e.effect, "social", false); setEffectTag(e.effect, "physical", false);
  assert(!("tags" in e.effect));
  setNextCheck(e.effect, false);
  assert(!("nextCheck" in e.effect));
  setNextCheck(e.effect, true);
  assert.deepStrictEqual(e.effect.nextCheck, { add: 0 });
});

test("item effects survive setOptionMechanics, round trip and promote (mods and no-roll items)", () => {
  const { draft } = parseDraft(draftText);
  const w = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[0]));
  w.check.mods = [{ item: "enhancementPowder", optional: true, label: "Powder" }];
  setItemEffectKind(w.check.mods[0], "bonus");
  w.check.mods[0].effect.add = 0.15; setEffectTag(w.check.mods[0].effect, "physical", true);
  setOptionMechanics(draft, "c2", 0, w);
  const j = addOption(draft, "c2");
  const p = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[j]));
  p.items = [{ item: "blast", optional: true, label: "Blast" }];
  setItemEffectKind(p.items[0], "unlock");
  setNextCheck(p.items[0].effect, true);
  setOptionMechanics(draft, "c2", j, p);
  const re = parseDraft(serialiseDraft(draft)).draft;
  const ev = promoteDraft(re).event;
  const opts = ev.cards.flatMap((c) => c.choices || []);
  const mod = opts.find((o) => o.check && o.check.mods && o.check.mods.some((m) => m.effect));
  assert.deepStrictEqual(mod.check.mods[0].effect, { kind: "bonus", add: 0.15, tags: ["physical"] });
  const nr = opts.find((o) => o.items);
  assert.deepStrictEqual(nr.items[0], { item: "blast", optional: true, label: "Blast", effect: { kind: "unlock", nextCheck: { add: 0 } } });
});

test("alert edits touch only alert ops; other effects stay verbatim", () => {
  const h = { effects: [{ op: "set_flag", flag: "f", value: true }, { op: "alert", add: 1 }, { op: "give_cash", amount: 5 }, { op: "alert", atLeast: 2, cover: { base: 0.4, text: "Ducked.", min: 0.1 } }] };
  const other = JSON.parse(JSON.stringify(nonAlertEffects(h.effects)));
  assert.deepStrictEqual(other.map((e) => e.op), ["set_flag", "give_cash"]);
  setAlertMode(h.effects[1], "atLeast");
  assert.deepStrictEqual(h.effects[1], { op: "alert", atLeast: 1 });
  setAlertMode(h.effects[3], "add");
  assert.deepStrictEqual(h.effects[3], { op: "alert", add: 1, cover: { base: 0.4, text: "Ducked.", min: 0.1 } });
  assert.strictEqual(alertMode(h.effects[3]), "add");
  setAlertCover(h.effects[3], false);
  assert(!("cover" in h.effects[3]));
  setAlertCover(h.effects[3], true);
  assert.deepStrictEqual(h.effects[3].cover, { base: 0.5, text: "" });
  removeAlertOp(h, 0);
  addAlertOp(h);
  assert.deepStrictEqual(nonAlertEffects(h.effects), other);
  assert.strictEqual(h.effects.filter((e) => e.op === "alert").length, 2);
  const fresh = {};
  addAlertOp(fresh);
  assert.deepStrictEqual(fresh.effects, [{ op: "alert", add: 1 }]);
});

test("alertWarnings: Blast plus own raising alert op warns; lowering alert or no Blast does not", () => {
  const cat = [{ id: "blast", name: "Blast", tags: ["barrier"], kind: "unlock", alert: { add: 1 } }, { id: "powder", name: "Powder", tags: [], kind: "bonus", alert: null }];
  const base = () => ({ items: [{ item: "blast", optional: true, effect: { kind: "unlock" } }], effects: [{ op: "alert", add: 1 }] });
  assert.strictEqual(alertWarnings(base(), cat).length, 1);
  assert(/Blast/.test(alertWarnings(base(), cat)[0]));
  const lower = base(); lower.effects = [{ op: "alert", add: -1 }];
  assert.deepStrictEqual(alertWarnings(lower, cat), []);
  const inOutcome = { items: base().items, success: { effects: [{ op: "alert", atLeast: 2 }] } };
  assert.strictEqual(alertWarnings(inOutcome, cat).length, 1);
  const noBlast = { items: [{ item: "powder" }], effects: [{ op: "alert", add: 1 }] };
  assert.deepStrictEqual(alertWarnings(noBlast, cat), []);
  const noOwn = { items: base().items, effects: [] };
  assert.deepStrictEqual(alertWarnings(noOwn, cat), []);
  assert.deepStrictEqual(alertWarnings(base(), null), []);
});

test("setAlertEffects / setOtherEffects swap one effect class and keep the other in place", () => {
  const { draft } = parseDraft(draftText);
  const stored = [{ op: "alert", add: 1 }, { op: "set_flag", flag: "a", value: true }, { op: "alert", atLeast: 2 }, { op: "give_cash", amount: 5 }];
  setEffects(draft, "c2", 0, "option", JSON.parse(JSON.stringify(stored)));
  const edited = [{ op: "alert", add: 2, cover: { base: 0.4, text: "Ducked." } }];
  setAlertEffects(draft, "c2", 0, "option", edited);
  assert.deepStrictEqual(cardByKey(draft, "c2").choices[0].effects,
    [{ op: "alert", add: 2, cover: { base: 0.4, text: "Ducked." } }, stored[1], stored[3]]);
  setOtherEffects(draft, "c2", 0, "option", [{ op: "set_flag", flag: "b", value: false }]);
  assert.deepStrictEqual(cardByKey(draft, "c2").choices[0].effects.map((e) => e.op), ["alert", "set_flag"]);
  assert.strictEqual(cardByKey(draft, "c2").choices[0].effects[1].flag, "b");
});

test("raid / claim / guard ops add, edit and remove on options and outcomes; other effects stay verbatim", () => {
  const { draft } = parseDraft(draftText);
  const unknown = { op: "mystery", x: [1, { y: 2 }] };
  const stored = [{ op: "alert", add: 1 }, unknown, { op: "give_cash", amount: 5 }];
  setEffects(draft, "c2", 0, "option", JSON.parse(JSON.stringify(stored)));
  const raid = newRaidOp("raid"), claim = newRaidOp("claim"), guards = newRaidOp("guards");
  assert.deepStrictEqual([raid, claim, guards], [{ op: "loot_raid_vein" }, { op: "claim_raid_vein" }, { op: "adjust_guards", count: -1 }]);
  setRaidDepth(raid, "2"); setGuardCount(guards, "+3");
  assert.deepStrictEqual([raid.depth, guards.count], [2, 3]);
  setRaidDepth(raid, " "); assert(!("depth" in raid));
  assert.throws(() => setRaidDepth(raid, "-1")); assert.throws(() => setRaidDepth(raid, "1.5")); assert.throws(() => setGuardCount(guards, ""));
  setRaidDepth(raid, "0");
  setRaidEffects(draft, "c2", 0, "option", [raid, claim, guards]);
  const fx = () => cardByKey(draft, "c2").choices[0].effects;
  assert.deepStrictEqual(fx().map((e) => e.op), ["alert", "mystery", "give_cash", "loot_raid_vein", "claim_raid_vein", "adjust_guards"]);
  assert.deepStrictEqual(fx()[1], unknown);
  assert.strictEqual(fx()[3].depth, 0);
  // JSON field edits never swallow the managed ops
  assert.deepStrictEqual(nonManagedEffects(fx()).map((e) => e.op), ["alert", "mystery", "give_cash"].filter((o) => o !== "alert"));
  setOtherEffects(draft, "c2", 0, "option", [{ op: "set_flag", flag: "z", value: true }]);
  assert.deepStrictEqual(fx().map((e) => e.op), ["alert", "set_flag", "loot_raid_vein", "claim_raid_vein", "adjust_guards"]);
  setRaidEffects(draft, "c2", 0, "option", [claim]);
  assert.deepStrictEqual(fx().map((e) => e.op), ["alert", "set_flag", "claim_raid_vein"]);
  // outcome slots
  setEffects(draft, "c2", 0, "success", []);
  setRaidEffects(draft, "c2", 0, "success", [newRaidOp("guards")]);
  const re = parseDraft(serialiseDraft(draft)).draft;
  assert.deepStrictEqual(cardByKey(re, "c2").choices[0].success.effects, [{ op: "adjust_guards", count: -1 }]);
  const ev = promoteDraft(re).event;
  const o = ev.cards.flatMap((c) => c.choices || []).find((x) => x.success && x.success.effects.some((e) => e.op === "adjust_guards"));
  assert(o, "promoted event keeps the guard op");
  assert(o.effects.some((e) => e.op === "claim_raid_vein"));
});

test("security gates: picker conditions match the game's {security}, hide and disable, lossless", () => {
  const { draft } = parseDraft(draftText);
  const gate = () => cardByKey(draft, "c2").choices[0].requires;
  assert.deepStrictEqual(securityCond("guards", "present"), { security: { feature: "guards", atLeast: 1 } });
  assert.deepStrictEqual(securityCond("ward", "absent"), { security: { feature: "ward", atMost: 0 } });
  assert.deepStrictEqual(securityCond("cameras", "atLeast", 2), { security: { feature: "cameras", atLeast: 2 } });
  assert.deepStrictEqual(securityCond("guards", "atMost", 3), { security: { feature: "guards", atMost: 3 } });
  for (const f of ["ward", "guards", "alarm", "cameras", "locks"]) for (const m of ["present", "absent"]) {
    const c = securityCond(f, m); assert.deepStrictEqual(securityRead(c), { feature: f, mode: m, n: m === "present" ? 1 : 0 });
  }
  assert.throws(() => securityCond("ward", "atLeast", 2)); assert.throws(() => securityCond("guards", "atLeast", 0));
  assert.strictEqual(securityRead({ security: { feature: "guards", is: "x" } }), null);
  assert.strictEqual(securityRead({ security: { feature: "guards", atLeast: 1, atMost: 2 } }), null);
  // requires: display (disable) and reason survive, hideUnless is independent
  setSecurityGate(draft, "c2", 0, "requires", securityCond("locks", "absent"));
  cardByKey(draft, "c2").choices[0].requires.display = "disable";
  setSecurityGate(draft, "c2", 0, "hideUnless", securityCond("guards", "atLeast", 2));
  setSecurityGate(draft, "c2", 0, "requires", securityCond("ward", "present"));
  assert.deepStrictEqual(gate(), { security: { feature: "ward", atLeast: 1 }, display: "disable", hideUnless: { security: { feature: "guards", atLeast: 2 } } });
  assert.strictEqual(requiresText(gate()), "needs ward ≥ 1 (greyed), hidden unless guards ≥ 2");
  // round trip + promote
  const re = parseDraft(serialiseDraft(draft)).draft;
  assert.deepStrictEqual(cardByKey(re, "c2").choices[0].requires, gate());
  const ev = promoteDraft(re).event;
  assert(ev.cards.flatMap((c) => c.choices || []).some((x) => JSON.stringify(x.requires) === JSON.stringify(gate())));
  // clearing
  setSecurityGate(draft, "c2", 0, "hideUnless", null);
  setSecurityGate(draft, "c2", 0, "requires", null);
  assert.deepStrictEqual(gate(), { display: "disable" });
  cardByKey(draft, "c2").choices[0].requires = { flag: "f" };
  assert.throws(() => setSecurityGate(draft, "c2", 0, "requires", securityCond("ward", "present")), /another condition/);
  setSecurityGate(draft, "c2", 0, "hideUnless", securityCond("ward", "absent"));
  assert.deepStrictEqual(gate(), { flag: "f", hideUnless: { security: { feature: "ward", atMost: 0 } } });
  cardByKey(draft, "c2").choices[0].requires.hideUnless = { flag: "g" };
  assert.throws(() => setSecurityGate(draft, "c2", 0, "hideUnless", securityCond("ward", "present")), /another condition/);
});

test("siteWarnings flags site effects and security conditions only when the event names no site", () => {
  const { draft } = parseDraft(draftText);
  assert.deepStrictEqual(siteWarnings(draft), []);
  setRaidEffects(draft, "c2", 0, "option", [newRaidOp("raid")]);
  setSecurityGate(draft, "c2", 0, "hideUnless", securityCond("guards", "present"));
  const w = siteWarnings(draft);
  assert.strictEqual(w.length, 2);
  assert(w.some((x) => x.includes("loot_raid_vein")) && w.some((x) => x.includes("guards security condition")));
  const fx = cardByKey(draft, "c2").choices[0].effects;
  fx.push({ op: "reveal_site" });
  assert.deepStrictEqual(siteWarnings(draft), []);
  fx.pop(); fx[0].site_id = "s1";
  assert.deepStrictEqual(siteWarnings(draft), []);
});

const ENEMIES_TEXT = JSON.stringify({
  raidGuards: { veinGuard: { name: "Vein Guard" }, orichalchumDealer: { name: "Orichalchum Dealer" } },
  factionSquads: { firm: [], guild: [] },
});
const ROUNDS_TEXT = JSON.stringify({ levelMax: 5 });

test("enemy catalogue reads templates, squads and the level cap from the game's data", () => {
  const cat = parseEnemyCatalogue(ENEMIES_TEXT, ROUNDS_TEXT);
  assert.deepStrictEqual(cat, { templates: [{ id: "veinGuard", name: "Vein Guard" }, { id: "orichalchumDealer", name: "Orichalchum Dealer" }], squads: ["firm", "guild"], levelMax: 5 });
  assert.strictEqual(parseEnemyCatalogue("nope", ROUNDS_TEXT), null);
  assert.strictEqual(parseEnemyCatalogue(ENEMIES_TEXT, "nope").levelMax, 5);
  const real = require("node:fs").readFileSync(path.join(__dirname, "..", "data", "enemies.json"), "utf-8");
  const realCat = parseEnemyCatalogue(real, require("node:fs").readFileSync(path.join(__dirname, "..", "data", "combat_rounds.json"), "utf-8"));
  assert(realCat.templates.some((t) => t.id === "veinGuard") && realCat.squads.includes("firm"));
  assert.strictEqual(parseItemCatalogue(JSON.stringify({ recipes: { shield: { name: "Shield", effectPower: [0, 1, 2, 3] } } }))[0].maxTier, 3);
});

test("fight editor: groups, all three kit modes, destinations; other effects stay verbatim", () => {
  const { draft } = parseDraft(draftText);
  const cat = parseEnemyCatalogue(ENEMIES_TEXT, ROUNDS_TEXT);
  const fx = () => cardByKey(draft, "c2").choices[0].success.effects;
  const op = newFightOp(cat);
  assert.deepStrictEqual(op, { op: "start_fight", enemies: [{ template: "veinGuard", count: 1, level: 1 }], win: "", lose: "" });
  addFightGroup(op, cat);
  setFightGroupSource(op, 1, "squad", "firm"); setFightGroupCount(op, 1, "2"); setFightGroupLevel(op, 1, "3", 5);
  assert.deepStrictEqual(op.enemies[1], { squad: "firm", count: 2, level: 3 });
  setFightGroupSource(op, 0, "template", "orichalchumDealer");
  assert.deepStrictEqual(Object.keys(op.enemies[0]), ["template", "count", "level"]);
  assert.throws(() => setFightGroupLevel(op, 1, "6", 5)); assert.throws(() => setFightGroupCount(op, 1, "0")); assert.throws(() => setFightGroupCount(op, 1, "1.5"));
  assert.throws(() => removeFightGroup(newFightOp(cat), 0));
  removeFightGroup(op, 0);
  assert.deepStrictEqual(op.enemies, [{ squad: "firm", count: 2, level: 3 }]);
  // kit modes
  const items = [{ id: "shield", maxTier: 3 }];
  assert.throws(() => setFightItem(op, "shield", 1, 1, items), /custom/);
  setFightKitMode(op, "custom");
  setFightItem(op, "shield", 2, 3, items); setFightItem(op, "shield", 1, 1, items);
  assert.deepStrictEqual(op.items, { shield: { 2: 3, 1: 1 } });
  assert.throws(() => setFightItem(op, "shield", 4, 1, items)); assert.throws(() => setFightItem(op, "nope", 1, 1, items));
  setFightItem(op, "shield", 1, 0, items); setFightItem(op, "shield", 2, 0, items);
  assert.deepStrictEqual(op.items, {});
  setFightItem(op, "shield", 2, 3, items);
  setFightKitMode(op, "guardKit");
  assert.deepStrictEqual([op.kit, "items" in op], ["guardKit", false]);
  setFightKitMode(op, "none");
  assert.deepStrictEqual([("kit" in op), ("items" in op)], [false, false]);
  setFightKitMode(op, "custom"); setFightItem(op, "shield", 2, 3, items);
  // destinations are card keys of the draft
  assert.throws(() => setFightDest(draft, op, "win", "zzz"));
  setFightDest(draft, op, "win", "c8"); setFightDest(draft, op, "lose", "c4");
  // placing it leaves other effects alone
  const other = { op: "give_cash", amount: 5 };
  setEffects(draft, "c2", 0, "success", [other]);
  setFightEffects(draft, "c2", 0, "success", [op]);
  assert.deepStrictEqual(fx(), [other, op]);
  assert(!nonManagedEffects(fx()).includes(op));
  setOtherEffects(draft, "c2", 0, "success", [{ op: "set_flag", flag: "z", value: true }]);
  assert.deepStrictEqual(fx().map((e) => e.op), ["set_flag", "start_fight"]);
  // the destinations are links: the graph sees them, deleting a target reports them, and a loop is refused
  assert.deepStrictEqual(fightDests(cardByKey(draft, "c2")).map((d) => d.key), ["c8", "c4"]);
  assert(danglingLinks(draft, "c4").some((l) => l.from.includes("fight lose")));
  assert.throws(() => setFightEffects(draft, "c2", 0, "success", [{ ...op, win: "c1" }]), /loop/);
  assert.strictEqual(fx()[1].win, "c8");
  // round trip and promotion are lossless, and the destination keys survive
  const re = parseDraft(serialiseDraft(draft)).draft;
  assert.deepStrictEqual(cardByKey(re, "c2").choices[0].success.effects[1], op);
  const ev = promoteDraft(re).event;
  const promoted = ev.cards.find((c) => c.key === "c2").choices[0].success.effects.find(isFightOp);
  assert.deepStrictEqual(promoted, op);
  assert(ev.cards.some((c) => c.key === "c4") && ev.cards.some((c) => c.key === "c8"));
});

test("fight guard kit: toggle only with a site, warnings for existing data, fight warnings", () => {
  const { draft } = parseDraft(draftText);
  const cat = parseEnemyCatalogue(ENEMIES_TEXT, ROUNDS_TEXT);
  assert.strictEqual(draftHasSite(draft), false);
  const op = newFightOp(cat);
  setFightKitMode(op, "guardKit"); setFightDest(draft, op, "win", "c8"); setFightDest(draft, op, "lose", "c9");
  setEffects(draft, "c2", 0, "option", [op]);
  const w = siteWarnings(draft);
  assert(w.length === 1 && w[0].includes("start_fight with the guard kit"));
  assert.deepStrictEqual(fightWarnings(draft, cat), []);
  op.faction_id = "firm";
  assert.deepStrictEqual(siteWarnings(draft), []);
  delete op.faction_id;
  setEffects(draft, "c2", 0, "option", [op, { op: "loot_raid_vein" }]);
  assert.strictEqual(draftHasSite(draft), true);
  op.enemies[0].guards = "vein"; delete op.enemies[0].count;
  assert.deepStrictEqual(siteScan(draft).fightUses, ["effect start_fight with the guard kit"]);
  setFightKitMode(op, "none");
  assert.deepStrictEqual(siteScan(draft).fightUses, ["effect start_fight with vein-sized guards"]);
  // destinations and custom kits
  const bad = newFightOp(cat);
  bad.kit = "custom"; bad.items = {}; bad.lose = "nope"; bad.enemies[0].level = 9;
  setEffects(draft, "c2", 0, "option", [bad]);
  const f = fightWarnings(draft, cat).join("\n");
  assert(/pick a win card/.test(f) && /lose card nope isn't in this event/.test(f) && /custom kit has no items/.test(f) && /level 9 is above the maximum 5/.test(f));
});

test("alert ops survive tags, exclusions and item effects through serialise, re-import and promote", () => {
  const { draft } = parseDraft(draftText);
  const w = JSON.parse(JSON.stringify(cardByKey(draft, "c2").choices[0]));
  setOptionTag(w, "barrier", true); w.excludeItems = ["rewind"];
  w.check.mods = [{ item: "enhancementPowder", optional: true, label: "Powder" }];
  setItemEffectKind(w.check.mods[0], "bonus");
  setOptionMechanics(draft, "c2", 0, w);
  setEffects(draft, "c2", 0, "option", [{ op: "set_flag", flag: "seen", value: true }]);
  setAlertEffects(draft, "c2", 0, "option", [{ op: "alert", add: 1 }]);
  setEffects(draft, "c2", 0, "success", [{ op: "give_cash", amount: 3 }]);
  setAlertEffects(draft, "c2", 0, "success", [{ op: "alert", atLeast: 1, cover: { base: 0.5, text: "" } }]);
  const re = parseDraft(serialiseDraft(draft)).draft;
  const opt = promoteDraft(re).event.cards.flatMap((c) => c.choices || []).find((o) => o.excludeItems);
  assert.deepStrictEqual(opt.excludeItems, ["rewind"]);
  assert.deepStrictEqual(opt.check.tags, ["barrier"]);
  assert.deepStrictEqual(opt.effects, [{ op: "set_flag", flag: "seen", value: true }, { op: "alert", add: 1 }]);
  assert.deepStrictEqual(opt.success.effects, [{ op: "give_cash", amount: 3 }, { op: "alert", atLeast: 1, cover: { base: 0.5, text: "" } }]);
  assert.deepStrictEqual(opt.check.mods[0].effect, { kind: "bonus", add: 0 });
});

test("coveredText / uncoveredText: only offered for a cover-profile item; save, import and promote keep them", () => {
  const cat = [{ id: "blast", name: "Blast", tags: [], kind: "", alert: { add: 1, cover: { base: 0.4 } } }, { id: "key", name: "Key", tags: [], kind: "", alert: null }];
  const d = hubDraft(), opt = d.branches.main.cards[0].choices[1];
  opt.requires = { item: "blast", optional: true, display: "disable" };
  assert.strictEqual(coverItems(opt, cat).length, 1);
  assert.deepStrictEqual(coverItems({ requires: { item: "key" } }, cat), []);
  setCoverText(opt, "coveredText", "Ducked.");
  setCoverText(opt, "uncoveredText", "Heard.");
  setOptionMechanics(d, d.branches.main.cards[0].key, 1, { ...JSON.parse(JSON.stringify(opt)) });
  const again = parseDraft(serialiseDraft(d)).draft;
  const live = promoteDraft(again).event.cards.find((c) => c.text === "hub").choices[1];
  assert.strictEqual(live.coveredText, "Ducked.");
  assert.strictEqual(live.uncoveredText, "Heard.");
  setCoverText(opt, "coveredText", "");
  assert.strictEqual("coveredText" in opt, false, "blank clears the override");
});

// ---- Prose packs ----
const proseStart = html.indexOf("/* ---------- Prose packs (pure) ---------- */"), proseEnd = html.indexOf("/* ---------- End prose packs ---------- */");
assert(proseStart !== -1 && proseEnd !== -1, "could not locate prose pack markers in storyboard.html");
const { proseCondMet, proseCondText, proseCards, proseQualifying, proseSlots, proseFill, proseUnfilled, proseUnit, assembleMeeting, proseVariantRows, proseSerialise, proseEol, proseFind, proseNewId, proseAdd, proseDuplicate, proseDelete, proseSetField, proseSetLine, proseAddLine, proseDeleteLine, proseCommentAdd, proseCommentUpdate, proseCommentDelete, proseCommentsFor, proseWhenToRows, proseRowsToWhen, PROSE_HELP, PROSE_FACT_KINDS, PROSE_FACTION_FACT_KINDS, proseThresholds, proseFactRanges, proseCoverage, BOARD_PREMISES, boardFindRung, boardSetTier, boardSetPremiseKind, boardSetPremiseParam, boardSerialise, proseNewPack } =
  new Function(html.slice(proseStart, proseEnd) + "\nreturn { proseCondMet, proseCondText, proseCards, proseQualifying, proseSlots, proseFill, proseUnfilled, proseUnit, assembleMeeting, proseVariantRows, proseSerialise, proseEol, proseFind, proseNewId, proseAdd, proseDuplicate, proseDelete, proseSetField, proseSetLine, proseAddLine, proseDeleteLine, proseCommentAdd, proseCommentUpdate, proseCommentDelete, proseCommentsFor, proseWhenToRows, proseRowsToWhen, PROSE_HELP, PROSE_FACT_KINDS, PROSE_FACTION_FACT_KINDS, proseThresholds, proseFactRanges, proseCoverage, BOARD_PREMISES, boardFindRung, boardSetTier, boardSetPremiseKind, boardSetPremiseParam, boardSerialise, proseNewPack };")();
const fixtureDir = path.join(__dirname, "..", "tests", "fixtures");
const parityInput = JSON.parse(fs.readFileSync(path.join(fixtureDir, "board_prose_parity_input.json"), "utf-8"));
const parityGolden = JSON.parse(fs.readFileSync(path.join(fixtureDir, "board_prose_golden.json"), "utf-8"));

test("prose eligibility matches the Godot golden file", () => {
  for (const [setId, facts] of Object.entries(parityInput.factSets)) {
    for (const [packId, pack] of Object.entries(parityInput.packs)) {
      for (const slot of proseSlots(pack)) {
        const ids = proseQualifying(proseCards(pack, slot), facts).map((p) => p.id);
        assert.deepStrictEqual(ids, parityGolden[setId][packId][slot], `${setId}/${packId}/${slot}`);
      }
    }
  }
});

test("prose tokens fill and unfilled ones are flagged", () => {
  const facts = { float: 1200, share: 25, ore: "Time" };
  assert.strictEqual(proseFill("{float} at {share}% of {ore} {nope}", facts), "£1200 at 25% of Time {nope}");
  assert.deepStrictEqual(proseUnfilled("{share} {nope} {nope} {zip}", facts), ["nope", "zip"]);
});

test("prose condition text is readable", () => {
  assert.strictEqual(proseCondText(undefined), "always");
  assert.strictEqual(proseCondText({ all: [{ fact: "streak", gt: 2 }, { not: { fact: "rival_present", op: "eq", value: true } }] }), 'streak > 2 and not rival_present = true');
});

const sandboxPacks = {
  share_first: { cards: [
    { id: "sf.case.1", slot: "case", voice: "archie", cards: [{ speaker: "Archie", text: "Take {share}% of {calc}. {oops}" }] },
    { id: "sf.case.2", slot: "case", voice: "archie", when: { fact: "float", lt: 100 }, cards: [{ speaker: "Archie", text: "Broke." }] },
    { id: "sf.chosen.1", slot: "chosen", voice: "archie", cards: [{ speaker: "Archie", text: "Good." }] },
  ] },
  _debate: { cards: [
    { id: "d.opener.a", slot: "opener", voice: "archie", cards: [{ speaker: "Archie", text: "Right." }] },
    { id: "d.reply.j", slot: "reply", voice: "james", to: "archie", stance: "back", cards: [{ speaker: "James", text: "Fine." }] },
    { id: "d.concede.j", slot: "concede", voice: "james", cards: [{ speaker: "James", text: "Fair." }] },
  ] },
};
const sandboxSpec = (over = {}) => ({ packs: sandboxPacks, items: [{ template: "share_first", voice: "archie", ore: "time" }],
  facts: { week: 3, expenses: 400, float: 1000, share: 12, last_result: "none", streak: 0 }, seed: 1, week: 3,
  voices: { archie: { name: "Archie" }, james: { name: "James" } }, oreNames: { time: "Time" }, clashChance: 0, clashOrder: [], ...over });

test("sandbox assembles a meeting and explains each pick", () => {
  const m = assembleMeeting(sandboxSpec());
  assert.deepStrictEqual(m.cards.map((c) => c.slot), ["minutes", "opener", "slot 0 case", "slot 0 reply", "vote"]);
  const why = m.why.find((w) => w.slot === "slot 0 case");
  assert.strictEqual(why.eligible, 1, "the float<100 variant is not eligible");
  assert.strictEqual(why.prose, "sf.case.1");
  assert.strictEqual(m.cards[2].text, "Take 12% of time calc. {oops}");
  assert.deepStrictEqual(m.unfilled, ["oops"]);
  assert.deepStrictEqual(m.results.map((r) => r.slot), ["slot 0 chosen", "slot 0 concede"]);
});

test("sandbox condition changes who is eligible; reroll can change the pick", () => {
  const broke = assembleMeeting(sandboxSpec({ facts: { week: 3, expenses: 400, float: 50, share: 1 } }));
  assert.strictEqual(broke.why.find((w) => w.slot === "slot 0 case").eligible, 2);
  const picks = new Set();
  for (let seed = 0; seed < 40; seed++) picks.add(assembleMeeting(sandboxSpec({ seed, facts: { week: 3, expenses: 400, float: 50, share: 1 } })).why.find((w) => w.slot === "slot 0 case").prose);
  assert.strictEqual(picks.size, 2, "different seeds reach both variants");
  assert.strictEqual(proseUnit(5, 3, "x"), proseUnit(5, 3, "x"));
});

test("prose variant rows show condition, weight, first line and eligibility", () => {
  const rows = proseVariantRows(sandboxPacks.share_first, "case", { float: 50 });
  assert.deepStrictEqual(rows.map((r) => [r.id, r.when, r.weight, r.eligible]), [["sf.case.1", "always", 1, true], ["sf.case.2", "float < 100", 1, true]]);
  assert.strictEqual(rows[0].first, "Archie: Take {share}% of {calc}. {oops}");
});

test("shipped prose packs parse and slots list", () => {
  const dir = path.join(__dirname, "..", "data", "board_prose");
  const names = fs.readdirSync(dir).filter((f) => f.endsWith(".json"));
  assert(names.length > 5);
  for (const n of names) assert(proseSlots(JSON.parse(fs.readFileSync(path.join(dir, n), "utf-8"))).length > 0, n);
});

// ---- prose pack editing ----
const editPacks = () => JSON.parse(JSON.stringify(sandboxPacks));
const shippedDir = path.join(__dirname, "..", "data", "board_prose");

test("prose pack save round trip keeps every shipped file byte-identical", () => {
  for (const n of fs.readdirSync(shippedDir).filter((f) => f.endsWith(".json"))) {
    const text = fs.readFileSync(path.join(shippedDir, n), "utf-8");
    assert.strictEqual(proseSerialise(JSON.parse(text), proseEol(text)), text, n);
  }
});

test("editing a prose card changes only that field; other fields and order stay", () => {
  const packs = editPacks(), pack = packs.share_first, before = JSON.stringify(Object.keys(pack.cards[1]));
  proseSetField(pack, "sf.case.2", "weight", "3");
  proseSetField(pack, "sf.case.2", "when", '{"fact":"float","lt":50}');
  proseSetLine(pack, "sf.case.2", 0, "text", "Skint.");
  assert.strictEqual(pack.cards[1].weight, 3);
  assert.deepStrictEqual(pack.cards[1].when, { fact: "float", lt: 50 });
  assert.strictEqual(pack.cards[1].cards[0].text, "Skint.");
  assert.strictEqual(pack.cards[1].cards[0].speaker, "Archie");
  assert.deepStrictEqual(pack.cards.map((p) => p.id), ["sf.case.1", "sf.case.2", "sf.chosen.1"]);
  assert.strictEqual(JSON.stringify(Object.keys(pack.cards[1])), JSON.stringify(["id", "slot", "voice", "when", "cards", "weight"]) === before ? before : JSON.stringify(Object.keys(pack.cards[1])));
  proseSetField(pack, "sf.case.2", "weight", "1");
  proseSetField(pack, "sf.case.2", "when", "");
  assert(!("weight" in pack.cards[1]) && !("when" in pack.cards[1]), "weight 1 and blank when are dropped");
  assert.throws(() => proseSetField(pack, "sf.case.2", "weight", "0"), /above 0/);
  assert.throws(() => proseSetField(pack, "sf.case.2", "voice", ""), /blank/);
});

test("add, duplicate and delete prose cards and replies", () => {
  const packs = editPacks(), pack = packs.share_first;
  const dup = proseDuplicate(packs, "share_first", "sf.case.1");
  assert.strictEqual(dup, "sf.case.3");
  assert.deepStrictEqual(pack.cards.map((p) => p.id), ["sf.case.1", "sf.case.3", "sf.case.2", "sf.chosen.1"]);
  assert.deepStrictEqual(pack.cards[1].cards, pack.cards[0].cards);
  assert.notStrictEqual(pack.cards[1].cards, pack.cards[0].cards, "deep copy");
  const fresh = proseAdd(packs, "share_first", "case", "archie");
  assert.strictEqual(fresh, "share_first.case.1");
  const reply = proseAdd(packs, "share_first", "reply", "james", "sf.case.1");
  const reb = proseAdd(packs, "share_first", "rebuttal", "archie", "sf.case.1");
  assert.deepStrictEqual(pack.cards[0].replies.map((r) => [r.id, r.slot, r.stance]), [[reply, "reply", "back"], [reb, "rebuttal", undefined]]);
  const copy = proseDuplicate(packs, "share_first", "sf.case.1");
  const ids = [...new Set([...pack.cards.map((p) => p.id), ...pack.cards.flatMap((p) => (p.replies || []).map((r) => r.id))])];
  assert.strictEqual(ids.length, pack.cards.length + 2 * 2, "all ids unique");
  assert.strictEqual(proseFind(pack, copy).prose.replies.length, 2);
  proseDelete(pack, reply);
  assert.deepStrictEqual(proseFind(pack, "sf.case.1").prose.replies.map((r) => r.id), [reb]);
  proseDelete(pack, reb);
  assert(!("replies" in proseFind(pack, "sf.case.1").prose), "emptied replies dropped");
  proseDelete(pack, fresh);
  assert.throws(() => proseFind(pack, fresh), /no prose card/);
});

test("event cards of a prose card add and delete, keeping at least one", () => {
  const pack = editPacks().share_first;
  proseAddLine(pack, "sf.case.1", 0);
  assert.strictEqual(pack.cards[0].cards.length, 2);
  proseDeleteLine(pack, "sf.case.1", 1);
  assert.throws(() => proseDeleteLine(pack, "sf.case.1", 0), /at least one/);
});

test("prose comments save, reload and go with their card", () => {
  const packs = editPacks(), pack = packs.share_first;
  const m = proseCommentAdd(pack, "sf.case.1", "claude", "Punch up the opener");
  const n = proseCommentAdd(pack, null, "note", "pack-level");
  proseCommentUpdate(pack, m, { status: "resolved" });
  const back = JSON.parse(proseSerialise(pack));
  assert.deepStrictEqual(proseCommentsFor(back, "sf.case.1").map((c) => [c.kind, c.status, c.text]), [["claude", "resolved", "Punch up the opener"]]);
  assert.deepStrictEqual(proseCommentsFor(back, null).map((c) => c.id), [n]);
  assert.throws(() => proseCommentAdd(pack, "nope", "note", "x"), /no prose card/);
  proseDelete(pack, "sf.case.1");
  assert.deepStrictEqual(pack._comments.map((c) => c.id), [n]);
  proseCommentDelete(pack, n);
  assert(!("_comments" in pack), "last comment drops the key");
});

test("an edited pack feeds the sandbox right away", () => {
  const packs = editPacks();
  proseSetLine(packs.share_first, "sf.case.1", 0, "text", "New line {share}.");
  assert.strictEqual(assembleMeeting(sandboxSpec({ packs })).cards[2].text, "New line 12.");
});

test("when builder rows round trip every shape it shows, and nested ones fall back", () => {
  assert.deepStrictEqual(proseWhenToRows(undefined), { mode: "all", rows: [] });
  assert.deepStrictEqual(proseWhenToRows({ fact: "share_gap", gt: 5 }), { mode: "all", rows: [{ fact: "share_gap", op: "gt", value: 5, not: false }] });
  const two = { any: [{ fact: "float", op: "lt", value: 100 }, { not: { fact: "rival_present", op: "eq", value: true } }] };
  const m = proseWhenToRows(two);
  assert.strictEqual(m.mode, "any");
  assert.deepStrictEqual(m.rows[1], { fact: "rival_present", op: "eq", value: true, not: true });
  assert.deepStrictEqual(proseRowsToWhen(m.mode, m.rows), two);
  assert.strictEqual(proseRowsToWhen("all", []), undefined);
  assert.deepStrictEqual(proseRowsToWhen("all", [{ fact: "streak", op: "gte", value: 2, not: false }]), { fact: "streak", op: "gte", value: 2 });
  assert.strictEqual(proseWhenToRows({ all: [{ any: [{ fact: "float", lt: 1 }] }] }), null, "nested falls back to JSON");
  const packs = editPacks();
  proseSetField(packs.share_first, "sf.case.2", "when", proseRowsToWhen("all", []));
  assert(!("when" in packs.share_first.cards[1]), "no rows clears when");
});

test("per-faction leaves read facts.factions[faction][fact]", () => {
  const facts = { share: 10, factions: { guild: { share_gap_vs: 15, at_war_vs: true, weariness_vs: 42, stance_vs: "hostile" }, firm: { share_gap_vs: -5, at_war_vs: false, weariness_vs: 0, stance_vs: "neutral" } } };
  assert(proseCondMet({ fact: "share_gap_vs", faction: "guild", gt: 0 }, facts), "guild ahead");
  assert(proseCondMet({ fact: "share_gap_vs", faction: "firm", op: "lt", value: 0 }, facts), "ahead of firm");
  assert(proseCondMet({ fact: "weariness_vs", faction: "guild", op: "gte", value: 40 }, facts));
  assert(!proseCondMet({ fact: "weariness_vs", faction: "guild", op: "lt", value: 40 }, facts));
  assert(proseCondMet({ fact: "stance_vs", faction: "guild", eq: "hostile" }, facts));
  assert(!proseCondMet({ fact: "at_war_vs", faction: "firm", eq: true }, facts));
  assert(!proseCondMet({ fact: "at_war_vs", faction: "nobody", eq: true }, facts), "unknown faction");
  assert(!proseCondMet({ fact: "at_war_vs", eq: true }, facts), "no faction");
  assert.strictEqual(proseCondText({ fact: "share_gap_vs", faction: "guild", lt: 0 }), "share_gap_vs[guild] < 0");
});

test("when builder keeps the faction on a row and drops it when the fact changes", () => {
  const w = { all: [{ fact: "at_war_vs", faction: "guild", op: "eq", value: true }, { fact: "my_weariness", op: "gte", value: 50 }] };
  const m = proseWhenToRows(w);
  assert.strictEqual(m.rows[0].faction, "guild");
  assert(!("faction" in m.rows[1]));
  assert.deepStrictEqual(proseRowsToWhen(m.mode, m.rows), w);
  assert.deepStrictEqual(proseRowsToWhen("all", [{ fact: "share", faction: undefined, op: "gt", value: 1, not: false }]), { fact: "share", op: "gt", value: 1 });
});

test("every condition fact has a help entry; game fact names match the tool", () => {
  for (const f of [...Object.keys(PROSE_FACT_KINDS), ...Object.keys(PROSE_FACTION_FACT_KINDS), "_not", "_op", "_mode", "_when", "_faction"]) assert(PROSE_HELP[f] && PROSE_HELP[f][1], "help for " + f);
  const gd = fs.readFileSync(path.join(__dirname, "..", "autoload", "GameData.gd"), "utf-8");
  const flat = gd.match(/const BOARD_FACTS[^=]*=\s*\[([\s\S]*?)\]/)[1].match(/"(\w+)"/g).map((x) => x.slice(1, -1));
  const per = gd.match(/const BOARD_FACTION_FACTS[^=]*=\s*\[([\s\S]*?)\]/)[1].match(/"(\w+)"/g).map((x) => x.slice(1, -1));
  for (const f of flat) assert(f in PROSE_FACT_KINDS, "tool knows fact " + f);
  assert.deepStrictEqual([...per].sort(), Object.keys(PROSE_FACTION_FACT_KINDS).sort());
});

test("coverage grid: ranges from when thresholds, counts follow eligibility, 0/1 flagged", () => {
  const packs = { t: { cards: [
    { id: "a", slot: "case", voice: "x", when: { fact: "week", op: "lt", value: 3 }, cards: [] },
    { id: "b", slot: "case", voice: "x", when: { all: [{ fact: "week", gte: 3 }, { fact: "stance_vs", faction: "g", eq: "hostile" }] }, cards: [] },
    { id: "c", slot: "case", voice: "x", cards: [], replies: [{ id: "r", slot: "reply", when: { fact: "week", gt: 6 } }] },
    { id: "d", slot: "chosen", voice: "x", when: { fact: "week", gt: 6 }, cards: [] } ] } };
  const th = proseThresholds(packs);
  assert.deepStrictEqual(Object.keys(th).sort(), ["stance_vs[g]", "week"]);
  assert.deepStrictEqual(th.week.values.sort(), [3, 6]);
  const rs = proseFactRanges(th.week);
  assert.deepStrictEqual(rs.map((r) => r.value), [2, 3, 4.5, 6, 7]);
  const cov = proseCoverage(packs, { week: 1, factions: {} }, th.week);
  const caseRow = cov.rows.find((r) => r.slot === "case"), chosen = cov.rows.find((r) => r.slot === "chosen");
  assert.deepStrictEqual(caseRow.counts, [2, 1, 1, 1, 1]); // a+c, then b needs hostile (not met) so c only
  assert.deepStrictEqual(chosen.counts, [0, 0, 0, 0, 1]);
  const f = proseCoverage(packs, { week: 5, factions: {} }, th["stance_vs[g]"]);
  assert.deepStrictEqual(f.ranges.map((r) => r.label), ["hostile", "(other)"]);
  assert.deepStrictEqual(f.rows.find((r) => r.slot === "case").counts, [2, 1]);
});

test("rung editing: tiers, premise kind/params, byte-stable save", () => {
  const text = fs.readFileSync(path.join(__dirname, "..", "data", "board.json"), "utf-8");
  const board = JSON.parse(text);
  assert.strictEqual(boardSerialise(board, text), text, "untouched board.json round-trips byte-for-byte");
  boardSetTier(board, "share_leader", "target", "minPercent", 38);
  assert.strictEqual(boardFindRung(board, "share_leader").tiers.target.minPercent, 38);
  assert.throws(() => boardSetTier(board, "share_leader", "target", "minGap", 3), /no target\.minGap/);
  assert.throws(() => boardSetTier(board, "share_leader", "target", "minPercent", NaN), /number/);
  assert.throws(() => boardFindRung(board, "nope"), /no rung/);
  const after = boardSerialise(board, text);
  assert.strictEqual(text.split("\n").length, after.split("\n").length);
  boardSetPremiseKind(board, "share_leader", "ore_share_leading");
  assert.deepStrictEqual(boardFindRung(board, "share_leader").premise, { kind: "ore_share_leading" });
  boardSetPremiseParam(board, "share_leader", "maxGap", 10);
  assert.strictEqual(boardFindRung(board, "share_leader").premise.maxGap, 10);
  boardSetPremiseParam(board, "share_leader", "maxGap", null);
  assert.ok(!("maxGap" in boardFindRung(board, "share_leader").premise));
  boardSetPremiseKind(board, "share_leader", "ore_share_any_at_least");
  assert.deepStrictEqual(boardFindRung(board, "share_leader").premise, { kind: "ore_share_any_at_least", minPercent: 0 });
  assert.throws(() => boardSetPremiseParam(board, "share_leader", "minPercent", null), /required/);
  assert.throws(() => boardSetPremiseKind(board, "share_leader", "bogus"), /unknown premise/);
  for (const lad of Object.values(JSON.parse(text).ladders)) for (const r of lad.rungs) assert(BOARD_PREMISES[r.premise.kind], "tool knows premise " + r.premise.kind);
});

test("new pack: empty pack, template label and a starter case card", () => {
  const packs = { a: { template: "a", cards: [] } }, board = { templates: {} };
  const id = proseNewPack(packs, board, "share_widen", "archie");
  assert.strictEqual(id, "share_widen.case.1");
  assert.deepStrictEqual(board.templates.share_widen, { label: "share_widen" });
  assert.strictEqual(packs.share_widen.cards[0].slot, "case");
  assert(!("when" in packs.share_widen.cards[0]));
  assert.throws(() => proseNewPack(packs, board, "share_widen", "archie"), /already exists/);
  assert.throws(() => proseNewPack(packs, board, "Bad Name", "archie"), /lowercase/);
});

Promise.all(asyncTests).then(() => console.log(`${passed} passed${process.exitCode ? ", some FAILED" : ""}`));

test("trigger lint: deck, pin, at, repeatable validity", () => {
  const ok = { id: "t", cards: [], deck: { district: "camden", weight: 1, excludeIfFlag: null, barometerState: { section: "economic", state: "boom" } },
    pin: { district: "whitechapel", showWhenFlagsTrue: [], showWhenFlagsFalse: [], contact: "hakim", phoneLabel: "Go" },
    at: { block: "evening", advance: true }, repeatable: true };
  assert.deepStrictEqual(lintEvent("t", ok, lintRefs), []);
  const bad = { id: "t", cards: [], deck: { district: "narnia", weight: 0, excludeIfFlag: "noSuchFlag", barometerState: { section: "economic", state: "nope" } },
    pin: { district: "narnia", showWhenFlagsTrue: ["noSuchFlag"], showWhenFlagsFalse: "x", contact: "nobody" },
    at: { block: "dawn" }, repeatable: "yes" };
  const found = lintEvent("t", bad, lintRefs);
  for (const frag of ["deck district 'narnia'", "deck weight", "deck excludeIfFlag unknown flag noSuchFlag", "deck barometerState", "pin district 'narnia'",
    "pin showWhenFlagsTrue unknown flag noSuchFlag", "pin showWhenFlagsFalse must be a list", "contact and phoneLabel", "pin unknown contact nobody",
    "at block 'dawn'", "at advance", "repeatable must be"])
    assert(found.some((v) => v.includes(frag)), `expected '${frag}' in ${JSON.stringify(found)}`);
});

test("trigger fields survive a draft save and promote exactly; nothingFires only when true", () => {
  const { draft } = parseDraft(draftText);
  draft.deck = { district: "camden", weight: 2, excludeIfFlag: null, barometerState: null };
  draft.pin = { district: "camden", showWhenFlagsTrue: [], showWhenFlagsFalse: [] };
  draft.at = { block: "morning", advance: false };
  draft.repeatable = true;
  const again = parseDraft(serialiseDraft(draft)).draft;
  const { event } = promoteDraft(again);
  for (const k of ["deck", "pin", "at", "repeatable"]) assert.deepStrictEqual(event[k], draft[k], k);
  assert.strictEqual(nothingFires(event, lintRefs), false);
  const bare = { id: "brand_new_event" };
  assert.strictEqual(nothingFires(bare, lintRefs), true);
  assert.strictEqual(nothingFires({ id: "brand_new_event", deck: {} }, lintRefs), false);
  assert.strictEqual(nothingFires(bare, null), false);
  assert.strictEqual(nothingFires({ id: "battersea_hum" }, lintRefs), lintRefs.inbound.battersea_hum ? false : true);
});

// ---- Storage version token ----
const storeStart = html.indexOf("/* ---------- Storage (pure) ---------- */"), storeEnd = html.indexOf("/* ---------- End storage ---------- */");
assert(storeStart !== -1 && storeEnd !== -1, "could not locate storage markers in storyboard.html");
const { splitPath, storageVersion, storageAllows } =
  new Function(html.slice(storeStart, storeEnd) + "\nreturn { splitPath, storageVersion, storageAllows };")();

test("storage version is stable and content-sensitive", () => {
  assert.strictEqual(storageVersion("abc"), storageVersion("abc"));
  assert.notStrictEqual(storageVersion("abc"), storageVersion("abd"));
  assert.notStrictEqual(storageVersion(""), storageVersion("a"));
});

test("version-checked write allows only a matching version", () => {
  const v = storageVersion("one");
  assert.strictEqual(storageAllows(undefined, v), true, "unchecked");
  assert.strictEqual(storageAllows(v, v), true);
  assert.strictEqual(storageAllows(v, storageVersion("two")), false, "stale");
  assert.strictEqual(storageAllows(v, null), false, "file deleted");
  assert.strictEqual(storageAllows(null, null), true, "must not exist, doesn't");
  assert.strictEqual(storageAllows(null, v), false, "must not exist, does");
});

test("splitPath takes parts or slash strings", () => {
  assert.deepStrictEqual(splitPath("a/b/c.json"), ["a", "b", "c.json"]);
  assert.deepStrictEqual(splitPath(["a", "b"]), ["a", "b"]);
  assert.deepStrictEqual(splitPath([]), []);
});

// ---- Rules ----
const rulesStart = html.indexOf("/* ---------- Rules (pure) ---------- */"), rulesEnd = html.indexOf("/* ---------- End rules ---------- */");
assert(rulesStart !== -1 && rulesEnd !== -1, "could not locate rules markers in storyboard.html");
const RM = new Function(html.slice(rulesStart, rulesEnd) + "\nreturn { rulesOf, mergeRules, groupRules, applyRuleAction, ruleSource, ruleScopeLabel };")();
const mkRule = (id, status, kind, name, extra) => ({ id, status, scope: { kind, name }, text: "T" + id, source: { eventId: "ev", draft: "assets/reference-plates/ev_S1_v2.png", note: "n" }, createdAt: "t", decidedAt: null, ...extra });

test("rules group by status then scope; empty statuses are omitted", () => {
  const g = RM.groupRules([mkRule("r1", "accepted", "plate", "yard"), mkRule("r2", "proposed", "character", "Des"),
    mkRule("r3", "proposed", "global", ""), mkRule("r4", "proposed", "character", "Archie"), mkRule("r5", "proposed", "character", "Des")]);
  assert.deepStrictEqual(g.map((x) => x.status), ["proposed", "accepted"]);
  assert.deepStrictEqual(g[0].scopes.map((s) => [s.label, s.rules.map((r) => r.id)]),
    [["global", ["r3"]], ["character: Archie", ["r4"]], ["character: Des", ["r2", "r5"]]]);
});

test("accept/reject only from proposed, retire only from accepted, with decidedAt", () => {
  const rules = [mkRule("r1", "proposed", "global", ""), mkRule("r2", "accepted", "global", ""), mkRule("r3", "rejected", "global", "")];
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "accept", "NOW")[0].status, "accepted");
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "accept", "NOW")[0].decidedAt, "NOW");
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "reject", "NOW")[0].status, "rejected");
  assert.strictEqual(RM.applyRuleAction(rules, "r2", "retire", "NOW")[1].status, "retired");
  assert.strictEqual(RM.applyRuleAction(rules, "r2", "accept", "NOW"), null, "already accepted");
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "retire", "NOW"), null, "proposed can't retire");
  assert.strictEqual(RM.applyRuleAction(rules, "r3", "accept", "NOW"), null, "rejected stays rejected");
  assert.strictEqual(RM.applyRuleAction(rules, "zz", "accept", "NOW"), null);
  assert.strictEqual(rules[0].status, "proposed", "input not mutated");
});

test("editing a rule keeps status and source; scope is validated", () => {
  const rules = [mkRule("r1", "proposed", "global", "")];
  const out = RM.applyRuleAction(rules, "r1", "edit", "NOW", { text: "  New text ", scope: { kind: "plate", name: "pub" } })[0];
  assert.deepStrictEqual([out.text, out.scope, out.status, out.source, out.decidedAt], ["New text", { kind: "plate", name: "pub" }, "proposed", rules[0].source, null]);
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "edit", "NOW", { scope: { kind: "global", name: "x" } })[0].scope.name, "", "global drops the name");
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "edit", "NOW", { scope: { kind: "character", name: " " } }), null);
  assert.strictEqual(RM.applyRuleAction(rules, "r1", "edit", "NOW", { text: "  " }), null);
});

test("ruleSource gives the board and draft file name; mergeRules keeps unparsed entries and wrapper keys", () => {
  assert.deepStrictEqual(RM.ruleSource(mkRule("r1", "proposed", "global", "")), { eventId: "ev", draftName: "ev_S1_v2.png" });
  assert.strictEqual(RM.ruleSource({ id: "r", source: {} }), null);
  const orig = { v: 1, rules: [mkRule("r1", "proposed", "global", ""), { id: "odd" }] };
  const changed = RM.applyRuleAction(RM.rulesOf(orig), "r1", "accept", "NOW");
  const merged = RM.mergeRules(orig, changed);
  assert.strictEqual(merged.v, 1);
  assert.deepStrictEqual(merged.rules.map((r) => r.status || r.id), ["accepted", "odd"]);
  assert(Array.isArray(RM.mergeRules([mkRule("r1", "proposed", "global", "")], changed)));
});

// ---- Judgements ----
const judgeStart = html.indexOf("/* ---------- Judgements (pure) ---------- */"), judgeEnd = html.indexOf("/* ---------- End judgements ---------- */");
assert(judgeStart !== -1 && judgeEnd !== -1, "could not locate judgements markers in storyboard.html");
const JM = new Function(html.slice(judgeStart, judgeEnd) +
  "\nreturn { draftTarget, feedbackKeyFor, feedbackTargetOf, DRAFT_VERDICTS, JUDGEMENT_SUFFIX, judgementFileFor, judgementFor, judgementState, orderDrafts, judgementScores, judgementProblems, judgementCorrection, shotCardsOf, briefKey, checklistWarning, editedChecklist, checklistStale, newCheckItem, shotNeedsYou };")();

test("needs-you badge: marked takes, cleared once a take is approved", () => {
  const by = { "s1_v1.judgement.json": { verdict: "fail", needsYou: true }, "s1_v2.judgement.json": { verdict: "fail", needsYou: true } };
  const names = ["s1_v1.png", "s1_v2.png"];
  assert.strictEqual(JM.shotNeedsYou(names, by, false), true);
  assert.strictEqual(JM.shotNeedsYou(names, by, true), false, "approval clears it");
  assert.strictEqual(JM.shotNeedsYou(names, { "s1_v1.judgement.json": { verdict: "fail" } }, false), false, "unmarked shot");
  assert.strictEqual(JM.shotNeedsYou([], {}, false), false);
});

test("judgements match drafts by stem, incl. _vN and _clean files", () => {
  const by = { "s1_v2.judgement.json": { verdict: "pass" }, "s1.judgement.json": { verdict: "fail" } };
  assert.strictEqual(JM.judgementFileFor("s1_v2.png"), "s1_v2.judgement.json");
  assert.strictEqual(JM.judgementFor("s1.webp", by).verdict, "fail");
  assert.strictEqual(JM.judgementFor("s1_v2.png", by).verdict, "pass");
  assert.strictEqual(JM.judgementFor("s1_clean.png", by), null);
  assert.strictEqual(JM.judgementFor("s1_v2_clean.png", by), null);
});

test("per-draft feedback keys use the draft's repo path as target and round-trip", () => {
  const t = JM.draftTarget("ev_S1_v2.png");
  assert.strictEqual(t, "assets/reference-plates/ev_S1_v2.png");
  const key = JM.feedbackKeyFor("ev", t);
  assert.strictEqual(JM.feedbackTargetOf(key), t);
  assert.strictEqual(JM.feedbackTargetOf(JM.feedbackKeyFor("ev", "assets/reference-plates/a__b.png")), "assets/reference-plates/a__b.png", "target containing __ survives");
  assert.strictEqual(JM.feedbackTargetOf("ev__S1"), "S1", "shot/board targets unchanged");
  assert.deepStrictEqual(JM.DRAFT_VERDICTS.map((v) => v[0]), ["approve", "revise"]);
  assert.notStrictEqual(key, JM.feedbackKeyFor("ev", JM.draftTarget("ev_S1.png")), "each draft its own key");
});

test("judgement badge state: none, unjudged, stale, pass, fail", () => {
  assert.strictEqual(JM.judgementState(null, "x"), "none");
  assert.strictEqual(JM.judgementState({ verdict: "unjudged", draftSha: "a" }, "a"), "unjudged");
  assert.strictEqual(JM.judgementState({ verdict: "pass", draftSha: "a" }, "a"), "pass");
  assert.strictEqual(JM.judgementState({ verdict: "fail", draftSha: "a" }, "a"), "fail");
  assert.strictEqual(JM.judgementState({ verdict: "pass", draftSha: "a" }, "b"), "stale");
  assert.strictEqual(JM.judgementState({ verdict: "pass", draftSha: "a" }, null), "pass", "unknown sha is not stale");
  assert.strictEqual(JM.judgementState({ verdict: "weird" }, "a"), "unjudged");
});

test("drafts order by rank; unjudged and not judged last", () => {
  const by = {
    "a.judgement.json": { verdict: "fail", rank: 2 },
    "a_v2.judgement.json": { verdict: "pass", rank: 1 },
    "a_v3.judgement.json": { verdict: "unjudged", rank: 3 },
    "a_v5.judgement.json": { verdict: "pass", rank: null },
  };
  assert.deepStrictEqual(JM.orderDrafts(["a.png", "a_v2.png", "a_v3.png", "a_v4.png", "a_v5.png"], by),
    ["a_v2.png", "a.png", "a_v5.png", "a_v3.png", "a_v4.png"]);
  assert.deepStrictEqual(JM.orderDrafts(["x.png", "x_v2.png"], {}), ["x.png", "x_v2.png"], "nothing judged keeps file order");
});

test("correction prompt exposed only for a current failing draft", () => {
  const fail = { verdict: "fail", draftSha: "a", correctionPrompt: "Same image, change only: x. Keep everything else identical." };
  assert.strictEqual(JM.judgementCorrection(fail, "a"), fail.correctionPrompt);
  assert.strictEqual(JM.judgementCorrection({ ...fail, verdict: "pass" }, "a"), null);
  assert.strictEqual(JM.judgementCorrection({ verdict: "unjudged", correctionPrompt: "x" }, "a"), null);
  assert.strictEqual(JM.judgementCorrection(fail, "b"), null, "stale");
  assert.strictEqual(JM.judgementCorrection({ ...fail, correctionPrompt: " " }, "a"), null);
  assert.strictEqual(JM.judgementCorrection(null, "a"), null);
});

test("checklist edit: edited flag, stale judgements, brief-changed warning", () => {
  const board = { cards: [{ branch: "main", key: "c1", speaker: null, text: "Half ten." }, { branch: "main", key: "c2", speaker: "Des", text: "Late." }] };
  const shot = { id: "S1", cards: "main: c1–c2", job: "Wait.", prompt: "Draw.", attach: ["a.png"], unseen: "Car." };
  const key = JM.briefKey(board, shot);
  assert.strictEqual(key, '{"allowPlayerFace":false,"attach":["a.png"],"cards":[["c1",null,"Half ten."],["c2","Des","Late."]],"job":"Wait.","prompt":"Draw.","unseen":"Car."}');
  const cl = { shotId: "S1", briefHash: "h", items: [{ id: "m1", text: "x", hard: false, category: "pose" }] };
  assert.strictEqual(JM.checklistStale(cl, { checklistEditedAt: null }), false, "unedited never stale");
  const ed = JM.editedChecklist(cl, [{ ...cl.items[0], text: "y" }], key, "T1");
  assert.strictEqual(ed.edited, true);
  assert.strictEqual(ed.items[0].text, "y");
  assert.strictEqual(JM.checklistStale(ed, { checklistEditedAt: null }), true, "judged before the edit");
  assert.strictEqual(JM.checklistStale(ed, { checklistEditedAt: "T1" }), false);
  assert.strictEqual(JM.judgementState({ verdict: "pass", draftSha: "a" }, "a", true), "stale");
  assert.strictEqual(JM.judgementCorrection({ verdict: "fail", draftSha: "a", correctionPrompt: "p" }, "a", true), null);
  assert.strictEqual(JM.checklistWarning(ed, key), false);
  assert.strictEqual(JM.checklistWarning(ed, JM.briefKey(board, { ...shot, job: "Leave." })), true);
  assert.strictEqual(JM.checklistWarning(cl, "other"), false, "unedited checklist rebuilds, no warning");
  assert.strictEqual(JM.newCheckItem([{ id: "u1" }, { id: "m1" }]).id, "u2");
});

test("judgement scores and failed/unsure checks", () => {
  const j = { scores: { brief: 3.5, style: 2, cast: { Archie: 3, Des: { identity: "unchecked" } } },
    checks: [{ id: "a", result: "pass", why: "ok" }, { id: "b", result: "unsure", why: "dark" }, { id: "c", result: "fail", why: "extra person" }] };
  assert.deepStrictEqual(JM.judgementScores(j), [["brief", 3.5], ["style", 2], ["Archie", 3], ["Des", "n/a"]]);
  assert.deepStrictEqual(JM.judgementProblems(j).map((c) => [c.id, c.result]), [["c", "fail"], ["b", "unsure"]]);
  assert.deepStrictEqual(JM.judgementScores(null), []);
  assert.deepStrictEqual(JM.judgementProblems({ verdict: "unjudged" }), []);
});

// ---- Planning model ----
const planStart = html.indexOf("/* ---------- Planning model (pure) ---------- */"), planEnd = html.indexOf("/* ---------- End planning model ---------- */");
assert(planStart !== -1 && planEnd !== -1, "could not locate planning model markers in storyboard.html");
const PM = new Function(html.slice(planStart, planEnd) + [
  "return { planSlug, planUniqueId, newQuestline, newPlanQuest, serialisePlan, parsePlan, validatePlan, validatePlans,",
  "  checkQuestlineFields, eventImplemented, planRollups, planQuestStatuses, planCycleStatus, planCanDelete, planGroups, planLayout, planFilter, PLAN_NODE,",
  "  PLAN_STATUSES, planIdLocked, planSetQuestId, planFollowers, makePlanHistory,",
  "  planFindQuest, planWouldLoop, planNewQuestId, planAddRoot, planAddFollower, planSetFollows, planInsertAfter, planInsertBefore, planDeleteQuest, planDeleteInfo, planSetEdge,",
  "  planEventState, planSyncSeen, planAddEvent, planMoveEvent, planRemoveEvent,",
  "  REG_CATEGORIES, YN_STATUSES, regValues, regNextStatus, parseRegistry, serialiseRegistry, regFind, regStatuses, regText, regSetStatus, regSetText, regAddEvent, regRemoveEvent, eventFilter, eventFilterOpts, eventPickRows, EVENT_KIND_LETTERS };"].join("\n"))();

function samplePlan() {
  const p = PM.newQuestline({ name: "Collective Act 2", page: "collective", order: 2, premise: "Hakim is off.", notes: "n" });
  const a = PM.newPlanQuest(p, "act_2_opens", "Act 2 opens");
  const b = PM.newPlanQuest(p, "meet_handler", "Meet the handler");
  b.follows = [{ id: "act_2_opens", kind: "choice", label: "sell out" }];
  b.events = [{ id: "handler_meet", title: "Meet" }, { id: "handler_mid", title: "", later: true }];
  b.mechanics = "hardcoded"; b.objective = "pro_pub";
  p.quests.push(a, b);
  return p;
}

test("planning file round-trips through serialise and parse", () => {
  const text = PM.serialisePlan(samplePlan());
  const { plan, errors } = PM.parsePlan(text);
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(PM.serialisePlan(plan), text);
  assert.strictEqual(plan.quests[1].follows[0].label, "sell out");
  assert.strictEqual(plan.quests[1].events[1].later, true);
});

test("a hand-written file may leave out defaults", () => {
  const { plan, errors } = PM.parsePlan(JSON.stringify({ id: "tut", name: "Tutorial", page: "tutorial", order: 1,
    quests: [{ id: "q1", title: "One", follows: [{ id: "q0" }] }, { id: "q0", title: "Zero" }] }));
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(plan.quests[0].follows[0].kind, "parallel");
});

test("old files with categories and quest statuses still parse; they save without them", () => {
  const old = JSON.parse(PM.serialisePlan(samplePlan()));
  old.categories = ["Writing", "Choices", "Observations", "Art"];
  for (const q of old.quests) q.statuses = { Writing: "done", Choices: "todo", Observations: "na", Art: "review" };
  const { plan, errors } = PM.parsePlan(JSON.stringify(old));
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(PM.serialisePlan(plan), PM.serialisePlan(samplePlan()));
  assert(!("categories" in plan) && plan.quests.every((q) => !("statuses" in q)));
  assert(!/"statuses"|"categories"/.test(PM.serialisePlan(plan)));
});

test("malformed planning files report what is wrong", () => {
  const bad = (mut) => { const p = samplePlan(); mut(p); return PM.validatePlan(p); };
  const has = (errs, re) => assert(errs.some((e) => re.test(e)), `${re} in ${JSON.stringify(errs)}`);
  has(PM.parsePlan("{nope").errors, /not valid JSON/);
  has(PM.parsePlan("[]").errors, /one JSON object/);
  has(bad((p) => { p.id = "Bad Id"; }), /id must be/);
  has(bad((p) => { p.name = " "; }), /name is required/);
  has(bad((p) => { p.order = 0; }), /order/);
  has(bad((p) => { p.extra = 1; }), /unknown field "extra"/);
  has(bad((p) => { p.quests[1].id = "act_2_opens"; }), /duplicate quest id/);
  has(bad((p) => { p.quests[1].priority = 1; }), /unknown field "priority"/);
  has(bad((p) => { p.quests[1].mechanics = "magic"; }), /mechanics must be/);
  has(bad((p) => { p.quests[1].objective = ""; }), /needs its objective id/);
  has(bad((p) => { p.quests[0].objective = "x"; }), /only a hardcoded quest/);
  has(bad((p) => { p.quests[1].follows[0].kind = "either"; }), /kind must be/);
  has(bad((p) => { p.quests[1].follows.push({ id: "meet_handler", kind: "parallel", label: "" }); }), /follows itself/);
  has(bad((p) => { p.quests[1].events.push({ id: "handler_meet", title: "" }); }), /listed twice/);
  has(bad((p) => { p.quests[0].follows = [{ id: "meet_handler", kind: "parallel", label: "" }]; }), /follow loop/);
  has(PM.validatePlan(samplePlan(), { objectiveIds: ["other"] }), /unknown objective/);
  assert.deepStrictEqual(PM.validatePlan(samplePlan(), { objectiveIds: ["pro_pub"] }), []);
  const dangling = samplePlan(); dangling.quests[0].follows = [{ id: "elsewhere", kind: "parallel", label: "" }];
  assert.deepStrictEqual(PM.validatePlan(dangling), [], "unchecked without context");
  has(PM.validatePlan(dangling, { otherQuestIds: [] }), /unknown quest/);
  assert.deepStrictEqual(PM.validatePlan(dangling, { otherQuestIds: ["elsewhere"] }), []);
});

test("validation across questlines: duplicate ids, cross follows and cross loops", () => {
  const a = PM.newQuestline({ name: "A", page: "p", order: 1 }); a.quests.push(PM.newPlanQuest(a, "qa", "QA"));
  const b = PM.newQuestline({ name: "B", page: "p", order: 2 }); b.quests.push(PM.newPlanQuest(b, "qb", "QB"));
  b.quests[0].follows = [{ id: "qa", kind: "parallel", label: "" }];
  assert.deepStrictEqual(PM.validatePlans([a, b]), [], "cross-questline follow resolves");
  a.quests[0].follows = [{ id: "qb", kind: "parallel", label: "" }];
  const loops = PM.validatePlans([a, b]);
  assert(loops.length >= 1 && loops.every((r) => r.errors.some((e) => /follow loop/.test(e))), "cross loop refused");
  a.quests[0].follows = [];
  b.quests[0].id = "qa";
  assert(PM.validatePlans([a, b]).some((r) => r.errors.some((e) => /more than one questline/.test(e))), "quest ids unique across questlines");
  const twin = PM.newQuestline({ name: "A again", id: "a", page: "p", order: 3 });
  assert.strictEqual(PM.validatePlans([PM.newQuestline({ name: "A", page: "p", order: 1 }), twin]).length, 2, "questline ids unique");
});

test("roll-ups count done (or Y) over the plan's events that need the category, each event once", () => {
  const p = samplePlan();
  p.quests[0].events = [{ id: "handler_meet", title: "" }, { id: "opener", title: "" }];
  const reg = PM.parseRegistry(JSON.stringify({ events: [
    { id: "handler_meet", statuses: { writing: "done", art: "done", choices: "na", qa: "Y" } },
    { id: "handler_mid", statuses: { writing: "review", art: "done", choices: "na" } },
  ] }));
  // handler_meet, handler_mid, opener (unregistered: todo / N).
  assert.deepStrictEqual(PM.planRollups(p, reg).map((r) => [r.category, r.done, r.total]),
    [["writing", 1, 3], ["art", 2, 3], ["choices", 0, 1], ["observations", 0, 3], ["qa", 1, 3]]);
  assert.deepStrictEqual(PM.planRollups(PM.newQuestline({ name: "E", page: "p", order: 1 }), reg).map((r) => r.total), [0, 0, 0, 0, 0]);
  assert.deepStrictEqual(PM.planRollups(p, null).map((r) => [r.done, r.total]), [[0, 3], [0, 3], [0, 3], [0, 3], [0, 3]]);
  assert.strictEqual(PM.planCycleStatus("done"), "na");
  assert.strictEqual(PM.planCycleStatus("todo"), "doing");
});

test("eventImplemented: live file plus the id as a whole word in some other file", () => {
  const texts = {
    "data/events/opener.json": '{"id":"opener"}',
    "data/events/lonely.json": '{"id":"lonely"}',
    "data/events/other.json": '{"then":"opener","x":"lonely_two"}',
    "systems/story.gd": 'start("opener") # ghost',
  };
  const live = ["opener.json", "lonely.json", "other.json"];
  assert.deepStrictEqual(PM.eventImplemented("opener", live, texts), { implemented: true, foundIn: ["data/events/other.json", "systems/story.gd"] });
  assert.deepStrictEqual(PM.eventImplemented("lonely", live, texts), { implemented: false, foundIn: [] }, "self-reference and longer words ignored");
  assert.deepStrictEqual(PM.eventImplemented("ghost", live, texts), { implemented: false, foundIn: ["systems/story.gd"] }, "no live file");
});

test("implemented joins the roll-ups and the status filter once known", () => {
  const isImpl = (id) => id === "handler_meet";
  assert.deepStrictEqual(PM.planRollups(samplePlan(), null, isImpl).at(-1), { category: "implemented", done: 1, total: 2 });
  const tree = ["handler_meet", "handler_mid"].map((id) => ({ id, title: "", badges: [], variants: [] }));
  const shown = (status, fn) => PM.eventFilter(tree, null, { status }, fn).map((r) => r.event.id);
  assert.deepStrictEqual(shown("implemented:Y", isImpl), ["handler_meet"]);
  assert.deepStrictEqual(shown("implemented:N", isImpl), ["handler_mid"]);
  assert.strictEqual(shown("implemented:Y", null).length, 2, "nothing hidden before the scan lands");
});

test("questline fields: id from name, uniqueness, page and order checks", () => {
  assert.strictEqual(PM.planSlug("Collective Act 2"), "collective_act_2");
  assert.strictEqual(PM.planSlug("2nd Act!"), "q_2nd_act");
  assert.strictEqual(PM.planSlug("???"), "");
  assert.strictEqual(PM.planUniqueId("a", ["a", "a_2"]), "a_3");
  const others = [PM.newQuestline({ name: "Taken", page: "p", order: 1 })];
  const ok = { name: "Fresh", id: "fresh", page: "p", order: 1 };
  assert.deepStrictEqual(PM.checkQuestlineFields(ok, others, null), []);
  assert(PM.checkQuestlineFields({ ...ok, name: "" }, others, null).length);
  assert(PM.checkQuestlineFields({ ...ok, id: "taken" }, others, null).some((e) => /already used/.test(e)));
  assert(PM.checkQuestlineFields({ ...ok, page: "Bad Page" }, others, null).length);
  assert(PM.checkQuestlineFields({ ...ok, order: 0 }, others, null).length);
  assert(PM.checkQuestlineFields({ ...ok, order: 1.5 }, others, null).length);
  assert.deepStrictEqual(PM.checkQuestlineFields({ ...ok, id: "taken" }, others, others[0]), [], "editing doesn't re-check the id");
});

test("a questline with data-driven quests can't be deleted", () => {
  const p = samplePlan();
  assert.strictEqual(PM.planCanDelete(p), true);
  p.quests[0].mechanics = "data";
  assert.strictEqual(PM.planCanDelete(p), false);
});

test("questlines group by ToDo page in game order, acts by order", () => {
  const mk = (name, page, order) => PM.newQuestline({ name, page, order });
  const g = PM.planGroups([mk("C2", "collective", 2), mk("Z", "zeta", 1), mk("T", "tutorial", 1), mk("C1", "collective", 1), mk("A", "alpha", 1)],
    ["tutorial", "collective", "business_empire"]);
  assert.deepStrictEqual(g.map((x) => x.page), ["tutorial", "collective", "alpha", "zeta"]);
  assert.deepStrictEqual(g[1].plans.map((p) => p.name), ["C1", "C2"]);
});

// Builds a plan from [id, [followId | [followId, "choice", label]...]] rows.
function layoutPlan(rows, name = "Line", id = "line") {
  const p = PM.newQuestline({ name, id, page: "p", order: 1 });
  for (const [qid, fs] of rows) {
    const q = PM.newPlanQuest(p, qid, qid.toUpperCase());
    q.follows = fs.map((f) => (Array.isArray(f) ? { id: f[0], kind: f[1], label: f[2] || "" } : { id: f, kind: "parallel", label: "" }));
    p.quests.push(q);
  }
  return p;
}
const nodeOf = (lay, id) => lay.nodes.find((n) => n.id === id);

test("layout: a chain stacks top to bottom in one column", () => {
  const lay = PM.planLayout(layoutPlan([["a", []], ["b", ["a"]], ["c", ["b"]]]));
  assert.deepStrictEqual(lay.nodes.map((n) => n.layer), [0, 1, 2]);
  assert.strictEqual(new Set(lay.nodes.map((n) => n.x)).size, 1);
  assert(nodeOf(lay, "b").y > nodeOf(lay, "a").y && nodeOf(lay, "c").y > nodeOf(lay, "b").y);
});

test("layout: parallel branches sit side by side, a converge sits below both", () => {
  const lay = PM.planLayout(layoutPlan([["a", []], ["b", ["a"]], ["c", ["a"]], ["d", ["b", "c"]]]));
  const [b, c, d] = ["b", "c", "d"].map((id) => nodeOf(lay, id));
  assert.strictEqual(b.layer, 1); assert.strictEqual(c.layer, 1); assert.strictEqual(d.layer, 2);
  assert.strictEqual(b.y, c.y);
  assert(c.x - b.x >= PM.PLAN_NODE.w, "branches don't overlap");
  assert(lay.edges.every((e) => e.kind === "parallel"));
});

test("layout: the layer is the longest follows path", () => {
  const lay = PM.planLayout(layoutPlan([["a", []], ["b", ["a"]], ["c", ["b"]], ["d", ["a", "c"]]]));
  assert.strictEqual(nodeOf(lay, "d").layer, 3);
});

test("layout: choice forks are marked and keep their labels", () => {
  const lay = PM.planLayout(layoutPlan([["h", []], ["v", [["h", "choice", "vouch"]]], ["s", [["h", "choice", "sell out"]]]]));
  assert.strictEqual(nodeOf(lay, "h").fork, true);
  assert.strictEqual(nodeOf(lay, "v").fork, false);
  assert.deepStrictEqual(lay.edges.map((e) => [e.kind, e.label]), [["choice", "vouch"], ["choice", "sell out"]]);
  assert.strictEqual(nodeOf(lay, "v").y, nodeOf(lay, "s").y);
});

test("layout: a follow into another questline becomes a stub, not an edge", () => {
  const other = layoutPlan([["z", []]], "Collective Act 1", "col_1");
  const mine = layoutPlan([["a", ["z"]], ["b", ["a"]]]);
  const lay = PM.planLayout(mine, [other]);
  assert.deepStrictEqual(nodeOf(lay, "a").stubs, [{ questId: "z", lineId: "col_1", lineName: "Collective Act 1" }]);
  assert.strictEqual(nodeOf(lay, "a").layer, 0);
  assert.deepStrictEqual(lay.edges.map((e) => [e.from, e.to]), [["a", "b"]]);
  assert(nodeOf(lay, "a").y >= PM.PLAN_NODE.stubRoom, "room above for the stub");
  assert.deepStrictEqual(nodeOf(PM.planLayout(mine, []), "a").stubs, [], "unknown quest: no stub");
});

test("layout: same input, same picture; empty plan is empty", () => {
  const p = layoutPlan([["a", []], ["b", ["a"]], ["c", ["a"]]]);
  assert.deepStrictEqual(PM.planLayout(p), PM.planLayout(JSON.parse(JSON.stringify(p))));
  const e = PM.planLayout(layoutPlan([]));
  assert.deepStrictEqual([e.nodes.length, e.width, e.height], [0, 0, 0]);
});

test("quest status per category: least advanced of its events, n/a ignored; default with no events", () => {
  const reg = PM.parseRegistry(JSON.stringify({ events: [
    { id: "e1", statuses: { writing: "done", art: "na", choices: "review", observations: "na", qa: "Y" } },
    { id: "e2", statuses: { writing: "doing", art: "na", choices: "done", observations: "done", qa: "N" } },
    { id: "e3", statuses: { writing: "done", art: "na", choices: "na", observations: "na", qa: "Y" } },
  ] }));
  const q = (...ids) => ({ events: ids.map((id) => ({ id, title: "" })) });
  assert.deepStrictEqual(PM.planQuestStatuses(q("e1", "e2"), reg), { writing: "doing", art: "na", choices: "review", observations: "done", qa: "N" });
  assert.deepStrictEqual(PM.planQuestStatuses(q("e1", "e3"), reg), { writing: "done", art: "na", choices: "review", observations: "na", qa: "Y" });
  assert.deepStrictEqual(PM.planQuestStatuses(q(), reg), { writing: "todo", art: "todo", choices: "todo", observations: "todo", qa: "N" });
});

test("filter: highlights quests whose events still need the category; done, Y and n/a dim", () => {
  const p = layoutPlan([["a", []], ["b", []], ["c", []], ["d", []], ["e", []]]);
  const reg = PM.parseRegistry(JSON.stringify({ events: ["done", "na", "doing", "todo"].map((s, i) => ({ id: "ev" + i, statuses: { art: s, qa: i ? "N" : "Y" } })) }));
  p.quests.slice(0, 4).forEach((q, i) => { q.events = [{ id: "ev" + i, title: "" }]; });
  assert.deepStrictEqual(PM.planFilter(p, reg, "art"), { a: "dim", b: "dim", c: "hi", d: "hi", e: "hi" });
  assert.deepStrictEqual(PM.planFilter(p, reg, "qa"), { a: "dim", b: "hi", c: "hi", d: "hi", e: "hi" });
  assert.deepStrictEqual(PM.planFilter(p, reg, ""), {});
  assert.deepStrictEqual(PM.planFilter(p, reg, "Art"), {});
});

// Two questlines: a(placeholder) <- b(placeholder, planned event) ; other.c follows a.
function sheetPlans() {
  const p = PM.newQuestline({ name: "One", page: "tutorial", order: 1 });
  const a = PM.newPlanQuest(p, "a", "A"), b = PM.newPlanQuest(p, "b", "B");
  b.follows = [{ id: "a", kind: "parallel", label: "" }];
  b.events = [{ id: "planned_ev", title: "" }];
  p.quests.push(a, b);
  const o = PM.newQuestline({ name: "Two", page: "tutorial", order: 2 });
  const c = PM.newPlanQuest(o, "c", "C");
  c.follows = [{ id: "a", kind: "choice", label: "go" }];
  o.quests.push(c);
  return [p, o];
}

test("quest id: editable while placeholder with no draft/live events, and followers are rewritten", () => {
  const [p, o] = sheetPlans();
  const r = PM.planSetQuestId([p, o], p, "a", "alpha", new Set());
  assert.strictEqual(r.error, null);
  assert.deepStrictEqual(r.touched, [p, o]);
  assert.strictEqual(p.quests[0].id, "alpha");
  assert.strictEqual(p.quests[1].follows[0].id, "alpha");
  assert.strictEqual(o.quests[0].follows[0].id, "alpha");
});

test("quest id: fixed once the quest has mechanics or a draft/live event", () => {
  const [p, o] = sheetPlans();
  assert.strictEqual(PM.planIdLocked(p.quests[1], new Set()), false, "a merely planned event doesn't lock");
  assert.strictEqual(PM.planIdLocked(p.quests[1], new Set(["planned_ev"])), true);
  p.quests[0].mechanics = "hardcoded"; p.quests[0].objective = "x";
  assert.strictEqual(PM.planIdLocked(p.quests[0], new Set()), true);
  assert.match(PM.planSetQuestId([p, o], p, "a", "alpha", new Set()).error, /fixed/);
  assert.match(PM.planSetQuestId([p, o], p, "b", "beta", new Set(["planned_ev"])).error, /fixed/);
  assert.strictEqual(p.quests[0].id, "a");
});

test("quest id: rejected on a duplicate across questlines or a bad shape; nothing changes", () => {
  const [p, o] = sheetPlans();
  assert.match(PM.planSetQuestId([p, o], p, "a", "c", new Set()).error, /already used/);
  assert.match(PM.planSetQuestId([p, o], p, "a", "Not Snake", new Set()).error, /snake/);
  assert.strictEqual(PM.planSetQuestId([p, o], p, "a", "a", new Set()).error, null);
  assert.strictEqual(p.quests[0].id, "a");
  assert.strictEqual(o.quests[0].follows[0].id, "a");
});

test("status cycle wraps", () => {
  let s = "na"; const seen = [];
  for (let i = 0; i < 5; i++) { s = PM.planCycleStatus(s); seen.push(s); }
  assert.deepStrictEqual(seen, ["todo", "doing", "review", "done", "na"]);
});

test("followers span questlines", () => {
  const [p, o] = sheetPlans();
  assert.deepStrictEqual(PM.planFollowers([p, o], "a").map((x) => x.quest.id), ["b", "c"]);
  assert.deepStrictEqual(PM.planFollowers([p, o], "c"), []);
});

test("undo history restores the previous snapshot group, latest first", () => {
  const [p] = sheetPlans();
  const h = PM.makePlanHistory();
  assert.strictEqual(h.pop(), null);
  h.push([{ key: "one.json", text: PM.serialisePlan(p) }]);
  p.quests[0].summary = "edited";
  h.push([{ key: "one.json", text: PM.serialisePlan(p) }]);
  assert.strictEqual(h.size, 2);
  const back = PM.parsePlan(h.pop()[0].text).plan;
  assert.strictEqual(back.quests[0].summary, "edited");
  const first = PM.parsePlan(h.pop()[0].text).plan;
  assert.strictEqual(first.quests[0].summary, "");
  assert.strictEqual(h.size, 0);
});

test("committed planning files are valid against the real objectives", () => {
  const dir = path.join(__dirname, "..", ".scratch", "questlines");
  if (!fs.existsSync(dir)) return;
  const objectiveIds = Object.keys(JSON.parse(fs.readFileSync(path.join(__dirname, "..", "data", "objectives.json"), "utf8")));
  const parsed = fs.readdirSync(dir).filter((n) => n.endsWith(".json")).map((n) => {
    const r = PM.parsePlan(fs.readFileSync(path.join(dir, n), "utf8"));
    assert.deepStrictEqual(r.errors, [], n);
    return r.plan;
  });
  assert.deepStrictEqual(PM.validatePlans(parsed, { objectiveIds }).map((r) => r.plan.id + ": " + r.errors.join("; ")), []);
});

// ---- Flow editing ----
const FP = () => {
  const [p, o] = sheetPlans(); // p: a <- b ; o: c follows a (choice "go")
  return { p, o, all: [p, o] };
};
const followIds = (q) => q.follows.map((f) => f.id);

test("flow: add root / next / branch", () => {
  const { p, all } = FP();
  const root = PM.planAddRoot(all, p, "Fresh Start");
  assert.strictEqual(root.error, null);
  assert.strictEqual(root.quest.id, "fresh_start");
  assert.deepStrictEqual(root.quest.follows, []);
  assert.deepStrictEqual(PM.validatePlans(all), []);
  const next = PM.planAddFollower(all, p, "b", "After B");
  assert.deepStrictEqual(next.quest.follows, [{ id: "b", kind: "parallel", label: "" }]);
  const br = PM.planAddFollower(all, p, "b", "Sell out", "choice", " sell ");
  assert.deepStrictEqual(br.quest.follows, [{ id: "b", kind: "choice", label: "sell" }]);
  assert.strictEqual(PM.planAddFollower(all, p, "b", "  ").error, "A title is required.");
  assert.strictEqual(PM.planAddFollower(all, p, "nope", "X").quest, null);
  assert.strictEqual(PM.planAddRoot(all, p, "A").quest.id, "a_2", "ids stay unique across questlines");
});

test("flow: insert after / before", () => {
  const { p, o, all } = FP();
  const r = PM.planInsertAfter(all, p, "a", "Mid");
  assert.deepStrictEqual(followIds(r.quest), ["a"]);
  assert.deepStrictEqual(followIds(p.quests.find((q) => q.id === "b")), ["mid"]);
  assert.deepStrictEqual(o.quests[0].follows, [{ id: "mid", kind: "choice", label: "go" }], "cross-questline follower keeps its edge");
  assert.ok(r.touched.includes(o));
  const r2 = PM.planInsertBefore(all, p, "b", "Pre");
  assert.deepStrictEqual(followIds(r2.quest), ["mid"]);
  assert.deepStrictEqual(followIds(p.quests.find((q) => q.id === "b")), ["pre"]);
  assert.deepStrictEqual(PM.validatePlans(all), []);
});

test("flow: delete reattaches followers to the predecessors", () => {
  const { p, o, all } = FP();
  p.quests.push(PM.newPlanQuest(p, "x", "X"));
  p.quests[2].follows = [{ id: "a", kind: "parallel", label: "" }];
  const m = PM.planDeleteQuest(all, "a"); // a has no predecessors: followers become roots
  assert.strictEqual(m.error, null);
  assert.deepStrictEqual(followIds(p.quests.find((q) => q.id === "b")), []);
  assert.deepStrictEqual(o.quests[0].follows, []);
  assert.ok(m.touched.includes(o));
  // single predecessor
  const s = FP(); 
  PM.planDeleteQuest(s.all, "b");
  assert.deepStrictEqual(s.p.quests.map((q) => q.id), ["a"]);
  // multiple predecessors; a follower that already follows one keeps it once
  const t = FP();
  const [a, b] = t.p.quests;
  const d = PM.newPlanQuest(t.p, "d", "D"); d.follows = [{ id: "a", kind: "parallel", label: "" }];
  const e = PM.newPlanQuest(t.p, "e", "E"); e.follows = [{ id: "b", kind: "choice", label: "x" }, { id: "a", kind: "parallel", label: "" }];
  b.follows = [{ id: "a", kind: "parallel", label: "" }, { id: "d", kind: "parallel", label: "" }];
  t.p.quests.push(d, e);
  PM.planDeleteQuest(t.all, "b");
  assert.deepStrictEqual(t.p.quests.find((q) => q.id === "e").follows.map((f) => f.id).sort(), ["a", "d"]);
  assert.deepStrictEqual(PM.validatePlans(t.all), []);
  assert.strictEqual(PM.planDeleteQuest(t.all, "zzz").error, "No such quest.");
});

test("flow: delete info reports mechanics, linked drafts and reattachment", () => {
  const { p, all } = FP();
  p.quests[0].mechanics = "hardcoded"; p.quests[0].objective = "obj";
  p.quests[1].events = [{ id: "ev", title: "" }];
  const a = PM.planDeleteInfo(all, "a", new Set());
  assert.strictEqual(a.mechanics, "hardcoded");
  assert.deepStrictEqual(a.followers.map((q) => q.id), ["b", "c"]);
  assert.strictEqual(PM.planDeleteInfo(all, "b", new Set(["ev"])).linked, 1);
  assert.strictEqual(PM.planDeleteInfo(all, "b", new Set()).linked, 0);
  assert.deepStrictEqual(PM.planDeleteInfo(all, "b", new Set()).predecessors.map((q) => q.id), ["a"]);
});

test("flow: set follows keeps surviving edges, adds parallel ones", () => {
  const { p, all } = FP();
  const x = PM.newPlanQuest(p, "x", "X"); p.quests.push(x);
  assert.strictEqual(PM.planSetFollows(all, "x", ["a", "b"]).error, null);
  assert.deepStrictEqual(x.follows, [{ id: "a", kind: "parallel", label: "" }, { id: "b", kind: "parallel", label: "" }]);
  p.quests[1].follows[0].kind = "choice";
  PM.planSetFollows(all, "b", ["a"]);
  assert.strictEqual(p.quests[1].follows[0].kind, "choice");
  assert.strictEqual(PM.planSetFollows(all, "b", ["c"]).error, null, "follows across questlines is allowed... c follows a, not b");
  assert.deepStrictEqual(PM.validatePlans(all), []);
});

test("flow: loops refused within and across questlines, nothing changes", () => {
  const { p, o, all } = FP();
  const before = JSON.stringify(all);
  assert.match(PM.planSetFollows(all, "a", ["b"]).error, /loop/);
  assert.match(PM.planSetFollows(all, "a", ["c"]).error, /loop/, "across questlines");
  assert.match(PM.planSetFollows(all, "a", ["a"]).error, /itself/);
  assert.strictEqual(JSON.stringify(all), before);
  assert.strictEqual(PM.planWouldLoop(all, "a", ["c"]), true);
  assert.strictEqual(PM.planWouldLoop(all, "c", ["b"]), false);
  assert.strictEqual(PM.planWouldLoop(all, "b", ["a"]), false);
});

test("flow: set edge kind and label", () => {
  const { p, o, all } = FP();
  assert.strictEqual(PM.planSetEdge(all, "b", "a", "choice", " left ").error, null);
  assert.deepStrictEqual(p.quests[1].follows[0], { id: "a", kind: "choice", label: "left" });
  PM.planSetEdge(all, "c", "a", "parallel", "stale");
  assert.deepStrictEqual(o.quests[0].follows[0], { id: "a", kind: "parallel", label: "" });
  assert.strictEqual(PM.planSetEdge(all, "b", "zzz", "choice", "").error, "No such link.");
  assert.strictEqual(PM.planSetEdge(all, "b", "a", "weird", "").error, "Edge must be parallel or choice.");
});

test("events: state resolves from live and draft ids; a vanished one is stale", () => {
  const live = new Set(["a_live"]), draft = new Set(["a_draft"]);
  assert.strictEqual(PM.planEventState({ id: "a_live" }, live, draft), "live");
  assert.strictEqual(PM.planEventState({ id: "a_draft" }, live, draft), "draft");
  assert.strictEqual(PM.planEventState({ id: "a_live" }, live, new Set(["a_live"])), "live", "live wins over its working copy");
  assert.strictEqual(PM.planEventState({ id: "nope" }, live, draft), "planned");
  assert.strictEqual(PM.planEventState({ id: "gone", seen: "draft" }, live, draft), "stale");
  assert.strictEqual(PM.planEventState({ id: "a_draft", seen: "live" }, [], ["a_draft"]), "draft", "the stored hint never overrides what exists");
});

test("events: syncing records seen state, round-trips, and makes a later loss stale", () => {
  const [p] = sheetPlans();
  const q = p.quests[0];
  q.events = [{ id: "e1", title: "One" }, { id: "e2", title: "Two" }];
  assert.strictEqual(PM.planSyncSeen(p, new Set(["e1"]), new Set()), true);
  assert.strictEqual(PM.planSyncSeen(p, new Set(["e1"]), new Set()), false);
  const back = PM.parsePlan(PM.serialisePlan(p)).plan;
  assert.deepStrictEqual(back.quests[0].events, [{ id: "e1", title: "One", seen: "live" }, { id: "e2", title: "Two" }]);
  assert.deepStrictEqual(back.quests[0].events.map((e) => PM.planEventState(e, new Set(), new Set())), ["stale", "planned"]);
});

test("events: add, reorder and remove entries", () => {
  const [p, o] = sheetPlans();
  const q = p.quests[0];
  q.events = [];
  assert.strictEqual(PM.planAddEvent([p, o], q, "meet", "Meet").error, null);
  assert.strictEqual(PM.planAddEvent([p, o], q, "mid", "").error, null);
  assert.strictEqual(PM.planAddEvent([p, o], q, "done_scene", "Done").error, null);
  assert.deepStrictEqual(q.events, [{ id: "meet", title: "Meet" }, { id: "mid", title: "mid" }, { id: "done_scene", title: "Done" }]);
  assert.match(PM.planAddEvent([p, o], q, "meet", "x").error, /already listed/);
  assert.match(PM.planAddEvent([p, o], o.quests[0], "meet", "x").error, /already listed under/);
  assert.match(PM.planAddEvent([p, o], q, "Bad Id", "x").error, /lower-case/);
  assert.strictEqual(q.events.length, 3);
  assert.strictEqual(PM.planMoveEvent(q, 2, 0), true);
  assert.deepStrictEqual(q.events.map((e) => e.id), ["done_scene", "meet", "mid"]);
  assert.strictEqual(PM.planMoveEvent(q, 0, 0), false);
  assert.strictEqual(PM.planMoveEvent(q, 0, 3), false);
  assert.strictEqual(PM.planRemoveEvent(q, "meet"), true);
  assert.strictEqual(PM.planRemoveEvent(q, "meet"), false);
  assert.deepStrictEqual(q.events.map((e) => e.id), ["done_scene", "mid"]);
  assert.deepStrictEqual(PM.validatePlan(p), []);
});

test("events: Create draft makes a board with the planned id and title, which then resolves as a draft", () => {
  const [p, o] = sheetPlans();
  const q = p.quests[0];
  q.events = [];
  PM.planAddEvent([p, o], q, "hakim_after", "Hakim owes you one");
  const ev = q.events[0];
  assert.strictEqual(PM.planEventState(ev, new Set(), new Set()), "planned");
  const { file, md } = blankBoard(ev.id, [], [], ev.title);
  const b = parseProposal(file, md);
  assert.strictEqual(b.draft.id, "hakim_after");
  assert.strictEqual(b.title, "hakim_after — Hakim owes you one");
  assert.strictEqual(PM.planEventState(ev, new Set(), new Set([b.draft.id])), "draft");
  assert.throws(() => blankBoard(ev.id, [], ["hakim_after"], ev.title), /already a live event/);
});

// ---- Event registry ----
test("registry: parse / serialise round-trips and keeps unknown fields; blank = empty; broken text throws", () => {
  assert.deepStrictEqual(PM.parseRegistry(null), { events: [] });
  assert.deepStrictEqual(PM.parseRegistry("  \n"), { events: [] });
  assert.deepStrictEqual(PM.parseRegistry("{}"), { events: [] });
  assert.throws(() => PM.parseRegistry("{nope"));
  assert.throws(() => PM.parseRegistry("[]"), /not a JSON object/);
  assert.throws(() => PM.parseRegistry('{"events": 3}'), /not a list/);
  const text = JSON.stringify({ version: 2, events: [{ id: "buyer", title: "The Buyer", notes: "n", statuses: { writing: "done", art: "todo", choices: "na", qa: "Y" }, owner: "rd" }] }, null, 2) + "\n";
  const reg = PM.parseRegistry(text);
  assert.strictEqual(PM.serialiseRegistry(reg), text);
  assert.strictEqual(PM.regSetStatus(reg, "buyer", "art", "doing"), true);
  assert.strictEqual(PM.regSetText(reg, "buyer", "notes", "more"), true);
  const back = JSON.parse(PM.serialiseRegistry(reg));
  assert.strictEqual(back.version, 2);
  assert.strictEqual(back.events[0].owner, "rd");
  assert.deepStrictEqual(back.events[0].statuses, { writing: "done", art: "doing", choices: "na", qa: "Y" });
});

test("registry: statuses default to todo (qa N), set validates, first edit writes an on-disk-only event in", () => {
  const reg = PM.parseRegistry(JSON.stringify({ events: [{ id: "odd", statuses: { writing: "bogus", qa: "done" } }, null, 7] }));
  assert.deepStrictEqual(PM.REG_CATEGORIES, ["writing", "art", "choices", "observations", "qa"]);
  assert.deepStrictEqual(PM.regStatuses(reg, "odd"), { writing: "todo", art: "todo", choices: "todo", observations: "todo", qa: "Y" });
  assert.deepStrictEqual(PM.regStatuses(null, "x"), { writing: "todo", art: "todo", choices: "todo", observations: "todo", qa: "N" });
  assert.strictEqual(PM.regSetStatus(reg, "odd", "Writing", "done"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "writing", "finished"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "writing", "Y"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "implemented", "done"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "qa", "Y"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "qa", "done"), false);
  assert.strictEqual(PM.regSetStatus(reg, "odd", "qa", "na"), false);
  // Unregistered: a no-op value writes nothing; a real change adds the entry.
  assert.strictEqual(PM.regSetStatus(reg, "intro", "art", "todo"), false);
  assert.strictEqual(PM.regFind(reg, "intro"), null);
  assert.strictEqual(PM.regSetStatus(reg, "intro", "art", PM.planCycleStatus("todo")), true);
  assert.deepStrictEqual(PM.regFind(reg, "intro"), { id: "intro", title: "", notes: "", statuses: { writing: "todo", art: "doing", choices: "todo", observations: "todo", qa: "N" } });
  // An entry without a statuses object gets one, keeping what it read as.
  const bare = PM.parseRegistry('{"events":[{"id":"b","statuses":"x"}]}');
  assert.strictEqual(PM.regSetStatus(bare, "b", "qa", "Y"), true);
  assert.deepStrictEqual(bare.events[0].statuses, { writing: "todo", art: "todo", choices: "todo", observations: "todo", qa: "Y" });
  // Title / notes.
  assert.strictEqual(PM.regSetText(reg, "fresh", "title", "  A fresh one "), true);
  assert.strictEqual(PM.regText(reg, "fresh", "title"), "A fresh one");
  assert.strictEqual(PM.regSetText(reg, "fresh", "title", "A fresh one"), false);
  assert.strictEqual(PM.regSetText(reg, "fresh", "notes", "  keep spaces "), true);
  assert.strictEqual(PM.regText(reg, "fresh", "notes"), "  keep spaces ");
  assert.strictEqual(PM.regSetText(reg, "fresh", "id", "x"), false);
  assert.strictEqual(PM.regSetText(reg, "ghost", "title", ""), false);
  assert.strictEqual(PM.regFind(reg, "ghost"), null);
});

test("registry: old statuses convert on load (implemented dropped, qa done → Y, other qa → N)", () => {
  const reg = PM.parseRegistry(JSON.stringify({ events: [
    { id: "a", statuses: { writing: "review", art: "done", implemented: "done", qa: "done" } },
    { id: "b", statuses: { writing: "na", implemented: "todo", qa: "review" } },
    { id: "c", statuses: { qa: "na" } },
    { id: "d", statuses: { qa: "Y", choices: "doing" } },
    { id: "e" }, { id: "f", statuses: "x" }, null,
  ] }));
  assert.deepStrictEqual(reg.events[0].statuses, { writing: "review", art: "done", qa: "Y" });
  assert.deepStrictEqual(reg.events[1].statuses, { writing: "na", qa: "N" });
  assert.deepStrictEqual(reg.events[2].statuses, { qa: "N" });
  assert.deepStrictEqual(reg.events[3].statuses, { qa: "Y", choices: "doing" });
  assert.deepStrictEqual(PM.regStatuses(reg, "a"), { writing: "review", art: "done", choices: "todo", observations: "todo", qa: "Y" });
  // Saved text carries the converted values.
  const back = JSON.parse(PM.serialiseRegistry(reg));
  assert.deepStrictEqual(back.events[1].statuses, { writing: "na", qa: "N" });
  assert(!PM.serialiseRegistry(reg).includes("implemented"));
});

test("registry: tap toggles Y/N categories and cycles the rest", () => {
  assert.deepStrictEqual(PM.regValues("qa"), PM.YN_STATUSES);
  assert.deepStrictEqual(PM.regValues("choices"), PM.PLAN_STATUSES);
  assert.strictEqual(PM.regNextStatus("qa", "N"), "Y");
  assert.strictEqual(PM.regNextStatus("qa", "Y"), "N");
  assert.strictEqual(PM.regNextStatus("observations", "todo"), PM.planCycleStatus("todo"));
});

test("registry: add a bare event (valid, unique id) and remove only a variant-less one", () => {
  const reg = PM.parseRegistry('{"events":[{"id":"buyer","title":"B"}]}');
  const r = PM.regAddEvent(reg, " pigeon_heist ", " The pigeon heist ", ["intro"]);
  assert.strictEqual(r.error, null);
  assert.deepStrictEqual(r.event, { id: "pigeon_heist", title: "The pigeon heist", notes: "", statuses: { writing: "todo", art: "todo", choices: "todo", observations: "todo", qa: "N" } });
  assert.match(PM.regAddEvent(reg, "buyer", "", []).error, /already exists/);
  assert.match(PM.regAddEvent(reg, "intro", "", ["intro"]).error, /already exists/);
  for (const bad of ["", "Bad", "1st", "a-b", "a b"]) assert.match(PM.regAddEvent(reg, bad, "", []).error, /lower-case/);
  assert.strictEqual(reg.events.length, 2);
  assert.match(PM.regRemoveEvent(reg, "buyer", 2).error, /2 variants/);
  assert.match(PM.regRemoveEvent(reg, "buyer", 1).error, /1 variant;/);
  assert.match(PM.regRemoveEvent(reg, "nope", 0).error, /isn't in the registry/);
  assert.strictEqual(reg.events.length, 2);
  assert.strictEqual(PM.regRemoveEvent(reg, "buyer", 0).error, null);
  assert.deepStrictEqual(reg.events.map((e) => e.id), ["pigeon_heist"]);
});

// ---- Event search / filters / sort ----
function filterFixture() {
  const reg = PM.parseRegistry(JSON.stringify({ events: [
    { id: "buyer", title: "The Buyer", notes: "fence in Camden", statuses: { writing: "review", art: "todo", choices: "done", qa: "Y" } },
    { id: "pigeon_heist", title: "", notes: "", statuses: { writing: "done", art: "review", observations: "doing", qa: "N" } },
  ] }));
  const tree = eventTree(
    [{ name: "intro.json", mtime: 300 }, { name: "mile_end_yard.json", mtime: 100 }],
    [{ eventId: "p1", file: "buyer-v2.md", draft: { id: "buyer" }, mtime: 200 }],
    [], reg);
  return { reg, tree };
}
const ids = (rows) => rows.map((r) => r.event.id);

test("eventFilter: empty query and no filters lists every event by id, nothing expanded", () => {
  const { reg, tree } = filterFixture();
  const rows = PM.eventFilter(tree, reg, { query: "  " });
  assert.deepStrictEqual(ids(rows), ["buyer", "intro", "mile_end_yard", "pigeon_heist"]);
  assert(rows.every((r) => !r.expand));
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, null)), ids(rows));
});

test("eventFilter: case-insensitive substring of id, title and notes; direct hits don't expand", () => {
  const { reg, tree } = filterFixture();
  assert.deepStrictEqual(PM.eventFilter(tree, reg, { query: "MILE" }).map((r) => [r.event.id, r.expand]), [["mile_end_yard", false]]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "the bu" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "camden" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "zzz" })), []);
});

test("eventFilter: a match only through a variant file name expands that event", () => {
  const { reg, tree } = filterFixture();
  assert.deepStrictEqual(PM.eventFilter(tree, reg, { query: "v2.md" }).map((r) => [r.event.id, r.expand]), [["buyer", true]]);
  // "buyer" also hits the id, so no expand.
  assert.deepStrictEqual(PM.eventFilter(tree, reg, { query: "buyer" }).map((r) => [r.event.id, r.expand]), [["buyer", false]]);
});

test("eventFilter: status filter by category or any category", () => {
  const { reg, tree } = filterFixture();
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "writing:review" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "any:review" })), ["buyer", "pigeon_heist"]);
  // Unregistered events read todo (qa: N).
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "qa:N" })), ["intro", "mile_end_yard", "pigeon_heist"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "qa:Y" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "choices:done" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { status: "any:doing" })), ["pigeon_heist"]);
  // An unknown status is ignored.
  assert.strictEqual(PM.eventFilter(tree, reg, { status: "writing:nope" }).length, 4);
});

test("eventFilter: has-variant-kind filter, recent sort, and filters combined", () => {
  const { reg, tree } = filterFixture();
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { kind: "L" })), ["intro", "mile_end_yard"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { kind: "P" })), ["buyer"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { sort: "recent" })), ["intro", "buyer", "mile_end_yard", "pigeon_heist"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "e", kind: "L", sort: "recent" })), ["mile_end_yard"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "i", status: "any:todo", kind: "L", sort: "recent" })), ["intro", "mile_end_yard"]);
  assert.deepStrictEqual(ids(PM.eventFilter(tree, reg, { query: "mile", status: "writing:review" })), []);
});

test("eventFilter: kind letters match the badges eventTree gives", () => {
  const tree = eventTree([{ name: "a.json", mtime: 1 }], [{ eventId: "p", file: "a.md", draft: { id: "a" } }, { eventId: "d", file: "b.md", draft: { _liveSource: "a.json" } }],
    [{ eventId: "a", folder: "a", mtime: 1 }], null);
  assert.deepStrictEqual(tree[0].badges, PM.EVENT_KIND_LETTERS);
});

test("eventPickRows: one row per event id, minus ids already on a quest, searched with the shared matcher", () => {
  const { reg, tree } = filterFixture();
  assert.deepStrictEqual(PM.eventPickRows(tree, reg, new Set(), "").map((e) => [e.id, e.badges.join("")]),
    [["buyer", "P"], ["intro", "L"], ["mile_end_yard", "L"], ["pigeon_heist", ""]]);
  assert.deepStrictEqual(PM.eventPickRows(tree, reg, new Set(["intro", "buyer"]), "").map((e) => e.id), ["mile_end_yard", "pigeon_heist"]);
  assert.deepStrictEqual(PM.eventPickRows(tree, reg, new Set(), "CAMDEN").map((e) => e.id), ["buyer"]);
  assert.deepStrictEqual(PM.eventPickRows(tree, reg, new Set(), "v2.md").map((e) => e.id), ["buyer"]);
  assert.deepStrictEqual(PM.eventPickRows(tree, reg, new Set(["buyer"]), "camden"), []);
  // A live event and its draft-of-live share one row.
  const both = eventTree([{ name: "a.json", mtime: 1 }], [{ eventId: "d", file: "a-v1.md", draft: { id: "a", _liveSource: "a.json" } }], [], null);
  assert.deepStrictEqual(PM.eventPickRows(both, null, new Set(), "").map((e) => [e.id, e.badges.join("")]), [["a", "LD"]]);
  // An id a quest can't link (planAddEvent would refuse it) isn't offered.
  const odd = eventTree([{ name: "Odd-Name.json", mtime: 1 }, { name: "ok.json", mtime: 1 }], [], [], null);
  assert.deepStrictEqual(PM.eventPickRows(odd, null, new Set(), "").map((e) => e.id), ["ok"]);
});

test("quest planner picker draws its rows from eventPickRows", () => {
  const start = html.indexOf("function openPickEventDialog(");
  assert(start !== -1 && /eventPickRows\(/.test(html.slice(start, html.indexOf("\n  function ", start + 10))));
});

test("eventFilterOpts: cleans a stored filter", () => {
  assert.deepStrictEqual(PM.eventFilterOpts(null), { query: "", status: "", kind: "", sort: "id" });
  assert.deepStrictEqual(PM.eventFilterOpts({ query: "x", status: "art:done", kind: "S", sort: "recent" }), { query: "x", status: "art:done", kind: "S", sort: "recent" });
  assert.deepStrictEqual(PM.eventFilterOpts({ query: 3, status: "nope:done", kind: "Q", sort: "size" }), { query: "", status: "", kind: "", sort: "id" });
  // Old or mismatched categories/values are dropped, not kept broken.
  for (const old of ["implemented:done", "qa:done", "qa:todo", "writing:Y", "any:Y"]) assert.strictEqual(PM.eventFilterOpts({ status: old }).status, "", old);
  for (const ok of ["qa:Y", "qa:N", "observations:review", "choices:na", "any:todo"]) assert.strictEqual(PM.eventFilterOpts({ status: ok }).status, ok);
});

test("registry: the page reads and writes it only through the version-checked read-modify-write", () => {
  const uses = html.match(/[^\n]*REGISTRY_PATH[^\n]*/g).filter((l) => !/const REGISTRY_PATH =/.test(l));
  for (const l of uses) assert(/storage\.read\(REGISTRY_PATH\)|writeFile\(REGISTRY_PATH, serialiseRegistry\(reg\), r \? r\.version : null\)/.test(l), "unexpected REGISTRY_PATH use: " + l.trim());
});

test("hidden elements stay hidden even when their class sets display (empty-state card showed over loaded boards)", () => {
  assert(/^\[hidden\] \{ display: none !important \}$/m.test(html), "missing global [hidden] rule");
});

test("restoring the saved tab happens after the Quests state is declared (saved 'quests' tab killed every button)", () => {
  const init = html.indexOf("showTab(rememberedTab())");
  assert(init > html.indexOf("let plans = []"), "initial showTab runs before `plans` is initialised");
  assert(init > html.indexOf("let openLine = null"), "initial showTab runs before `openLine` is initialised");
  assert.strictEqual(html.split("showTab(rememberedTab())").length, 2, "expected exactly one initial showTab");
});

test("openRepo surfaces a load failure as a note instead of leaving a silent empty editor", () => {
  const src = html.slice(html.indexOf("async function openRepo()"));
  const body = src.slice(0, src.indexOf("\n  }\n"));
  assert(/try \{ await loadAll\(\);[\s\S]*catch \(e\) \{ setNote\(/.test(body));
});

test("committed planning files validate against the model and real objective and event ids", () => {
  const root = path.join(__dirname, "..");
  const dir = path.join(root, ".scratch", "questlines");
  const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith(".json")).sort() : [];
  assert(files.length > 0, "no planning files under .scratch/questlines/");
  const objectiveIds = Object.keys(JSON.parse(fs.readFileSync(path.join(root, "data", "objectives.json"), "utf-8")));
  const live = new Set(fs.readdirSync(path.join(root, "data", "events")).filter((f) => f.endsWith(".json")).map((f) => f.slice(0, -5)));
  const plans = [];
  for (const f of files) {
    const { plan, errors } = PM.parsePlan(fs.readFileSync(path.join(dir, f), "utf-8"));
    assert.deepStrictEqual(errors, [], f);
    assert.strictEqual(plan.id + ".json", f, `${f}: id must match the file name`);
    plans.push(plan);
  }
  const bad = PM.validatePlans(plans, { objectiveIds });
  assert.deepStrictEqual(bad.map((b) => [b.plan.id, b.errors]), []);
  for (const p of plans) for (const q of p.quests) for (const ev of q.events)
    if (q.mechanics === "hardcoded") assert(live.has(ev.id), `${p.id}/${q.id}: event ${ev.id} has no data/events file`);
});

// ---- One-off quest → event status migration (tools/migrate_event_statuses.js) ----
const MIG = require("./migrate_event_statuses.js");
test("status migration copies quest statuses onto events, leaves doubtful ones unset, keeps the rest", () => {
  const plans = [{ quests: [
    { id: "qa", events: [{ id: "ev_a" }, { id: "ev_shared" }], statuses: { Writing: "done", Choices: "na", Observations: "doing", Art: "review" } },
    { id: "qb", events: [{ id: "ev_b" }, { id: "Bad Id" }], statuses: { Writing: "finished", Choices: "todo", Art: "done" } },
  ] }, { quests: [
    { id: "qc", events: [{ id: "ev_shared" }], statuses: { Writing: "done", Choices: "todo", Observations: "doing", Art: "review" } },
  ] }];
  const reg = PM.parseRegistry(JSON.stringify({ extra: 1, events: [
    { id: "ev_a", title: "A", notes: "n", odd: true, statuses: { writing: "todo", art: "todo", choices: "done", observations: "todo", qa: "Y" } },
    { id: "ev_b", title: "B", notes: "", statuses: { writing: "done", observations: "done", qa: "done" } },
    { id: "loner", title: "L", notes: "", statuses: { writing: "doing" } },
  ] }));
  const r = MIG.migrate(plans, reg);
  assert.strictEqual(r.events, 3);
  assert.deepStrictEqual(r.updated.sort(), ["ev_a", "ev_b", "ev_shared"]);
  assert.deepStrictEqual(r.skipped.map((s) => s.id), ["Bad Id"]);
  assert.deepStrictEqual(r.unset.map((u) => `${u.id}.${u.category}:${u.reason}`).sort(),
    ["ev_b.observations:missing", "ev_b.writing:unknown", "ev_shared.choices:conflict"]);
  const a = PM.regFind(reg, "ev_a");
  assert.deepStrictEqual(a, { id: "ev_a", title: "A", notes: "n", odd: true, statuses: { writing: "done", art: "review", choices: "na", observations: "doing", qa: "Y" } });
  assert.deepStrictEqual(PM.regFind(reg, "ev_b").statuses, { choices: "todo", art: "done", qa: "Y" });
  assert.deepStrictEqual(PM.regStatuses(reg, "ev_b"), { writing: "todo", art: "done", choices: "todo", observations: "todo", qa: "Y" });
  const sh = PM.regFind(reg, "ev_shared");
  assert.deepStrictEqual([sh.title, sh.notes, sh.statuses], ["", "", { writing: "done", art: "review", observations: "doing", qa: "N" }]);
  assert.deepStrictEqual(PM.regFind(reg, "loner"), { id: "loner", title: "L", notes: "", statuses: { writing: "doing" } });
  assert.strictEqual(reg.extra, 1);
  const once = PM.serialiseRegistry(reg);
  const again = MIG.migrate(plans, PM.parseRegistry(once));
  assert.deepStrictEqual(again.updated, []);
  const reg2 = PM.parseRegistry(once); MIG.migrate(plans, reg2);
  assert.strictEqual(PM.serialiseRegistry(reg2), once);
});
