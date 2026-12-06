// One-off: copies each quest's Writing, Choices, Observations and Art statuses (.scratch/questlines/*.json) onto
// every event listed under that quest in the event registry (.scratch/events/registry.json), overwriting what the
// registry held for those four categories. A doubtful status is left unset (it reads todo):
//   missing    - the quest file has no value for the category
//   unknown    - the value isn't one of PLAN_STATUSES
//   conflict   - the event sits on several quests that disagree
// Events with an invalid id are skipped. Registry-only events, QA, title, notes and unknown fields are untouched.
// Run with: node tools/migrate_event_statuses.js            (writes the registry, prints a report)
//           node tools/migrate_event_statuses.js --dry-run  (report only)
//
// Reuses the planning model / registry functions straight out of tools/storyboard.html.

const fs = require("fs");
const path = require("path");

const html = fs.readFileSync(path.join(__dirname, "storyboard.html"), "utf-8").replace(/\r\n/g, "\n");
const planStart = html.indexOf("/* ---------- Planning model (pure) ---------- */");
const planEnd = html.indexOf("/* ---------- End planning model ---------- */");
if (planStart === -1 || planEnd === -1) throw new Error("could not locate planning model markers in storyboard.html");
const PM = new Function(html.slice(planStart, planEnd) +
  "\nreturn { PLAN_STATUSES, PLAN_ID_RE, parseRegistry, serialiseRegistry, regFind, regEnsure };")();

// Quest-file category names -> registry category.
const CATEGORY_MAP = Object.fromEntries(["Writing", "Choices", "Observations", "Art"].map((c) => [c, c.toLowerCase()]));

// The status a quest (from a raw, unnormalised planning file) gives `cat`, as {value}, or {reason} when doubtful.
function questStatus(quest, cat) {
  const s = quest && quest.statuses && typeof quest.statuses === "object" ? quest.statuses[cat] : undefined;
  if (s === undefined) return { reason: "missing" };
  if (!PM.PLAN_STATUSES.includes(s)) return { reason: "unknown" };
  return { value: s };
}

// plans: raw planning file objects; reg: a parsed registry (mutated in place).
// -> {events: n quest events, updated: [ids changed], unset: [{id, category, reason}], skipped: [{id, reason}]}
function migrate(plans, reg) {
  const wanted = new Map(); // event id -> {regCat: {value} | {reason}}
  const skipped = [];
  for (const plan of plans) for (const quest of (plan && Array.isArray(plan.quests) ? plan.quests : [])) {
    for (const ev of (quest && Array.isArray(quest.events) ? quest.events : [])) {
      const id = ev && ev.id;
      if (typeof id !== "string" || !PM.PLAN_ID_RE.test(id)) { skipped.push({ id: String(id), reason: `invalid event id on quest ${quest.id}` }); continue; }
      // A second quest on the same event: an earlier doubtful reason wins, then this quest's, then disagreement → conflict.
      const cur = wanted.get(id);
      const next = {};
      for (const [qc, rc] of Object.entries(CATEGORY_MAP)) {
        const s = questStatus(quest, qc);
        if (!cur) next[rc] = s;
        else if (cur[rc].reason || s.reason) next[rc] = cur[rc].reason ? cur[rc] : s;
        else next[rc] = cur[rc].value === s.value ? s : { reason: "conflict" };
      }
      wanted.set(id, next);
    }
  }
  const updated = [], unset = [];
  for (const [id, cats] of wanted) {
    const before = JSON.stringify(PM.regFind(reg, id));
    const e = PM.regEnsure(reg, id);
    if (!e.statuses || typeof e.statuses !== "object" || Array.isArray(e.statuses)) e.statuses = {};
    for (const [rc, s] of Object.entries(cats)) {
      if (s.reason) { delete e.statuses[rc]; unset.push({ id, category: rc, reason: s.reason }); }
      else e.statuses[rc] = s.value;
    }
    if (JSON.stringify(e) !== before) updated.push(id);
  }
  return { events: wanted.size, updated, unset, skipped };
}

function main() {
  const root = path.join(__dirname, "..");
  const qdir = path.join(root, ".scratch", "questlines");
  const regPath = path.join(root, ".scratch", "events", "registry.json");
  const plans = fs.readdirSync(qdir).filter((f) => f.endsWith(".json")).sort()
    .map((f) => JSON.parse(fs.readFileSync(path.join(qdir, f), "utf-8")));
  const reg = PM.parseRegistry(fs.existsSync(regPath) ? fs.readFileSync(regPath, "utf-8") : "");
  const r = migrate(plans, reg);
  const dry = process.argv.includes("--dry-run");
  if (!dry) { fs.mkdirSync(path.dirname(regPath), { recursive: true }); fs.writeFileSync(regPath, PM.serialiseRegistry(reg)); }
  console.log(`${dry ? "[dry run] " : ""}quest events: ${r.events}, updated: ${r.updated.length}, statuses left unset: ${r.unset.length}, events skipped: ${r.skipped.length}`);
  for (const u of r.unset) console.log(`  unset ${u.id}.${u.category}: ${u.reason}`);
  for (const s of r.skipped) console.log(`  skipped ${s.id}: ${s.reason}`);
}

if (require.main === module) main();
module.exports = { migrate };
