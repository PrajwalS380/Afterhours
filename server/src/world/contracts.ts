// Night contracts (DR-051, Lead, D-1084): what the board shows and how a contract is started and paid.
// Agent B's night.ts offers 3 contracts per player per night (seeded, DR-050); this file adds:
//   night_contracts            → each contract also has {minutes (the most it takes), risk, lives}, plus crew_job_pay (AC1, AC3)
//   night_contract_start {world_id, contract_id} → {token, contract}   once per contract per night; a run is a short
//                                instanced mission on a game server (mode "contract"), which reports the result
//   night_contract_result {world_id, user, token, ok}  SERVERS ONLY (http key) → {ok, paid}   pays the contract (a
//                                capped economy source, "contract"), counts it for today's pay drop (6+ halves pay)
//                                and gives a Last Run cache key once per night (AC5)
// Contracts are all action (D-94): every kind is something to do, never "wait here" (AC9).

const CONTRACT_KINDS: { [kind: string]: { minutes: number; risk: string; lives: string[] } } = {
  delivery: { minutes: 5, risk: "medium", lives: ["crew_shooter"] },          // carry a package through rival turf
  escort: { minutes: 6, risk: "high", lives: ["crew_shooter", "police"] },   // keep a hacker alive while they work
  recon: { minutes: 5, risk: "low", lives: ["reporter", "police"] },          // photograph a deal, then get clear
  recover: { minutes: 5, risk: "medium", lives: ["police", "crew_shooter"] }, // take stolen goods back from a lockup
  stakeout: { minutes: 5, risk: "low", lives: ["reporter", "police"] },       // tail a courier without being seen
};
const CONTRACT_RUNS = "contract_runs";
const CONTRACT_CREW_JOB_FACTOR = 4;

function contractDecorate(c: any): any {
  const k = CONTRACT_KINDS[String(c.kind)] || CONTRACT_KINDS.delivery;
  return { id: c.id, kind: c.kind, district: c.district, pay: c.pay, minutes: k.minutes, risk: k.risk, lives: k.lives.slice() };
}

function contractCrewJobPay(list: any[]): number {
  return list.length > 0 ? Math.max.apply(null, list.map(function (c: any) { return Number(c.pay); })) * CONTRACT_CREW_JOB_FACTOR : 0;
}

function rpcNightContractStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const list = nightContractList(nk, me, worldId, w);
  const c = list.contracts.filter(function (x: any) { return x.id === String(req.contract_id || ""); })[0];
  if (!c) {
    throw socError("That contract isn't on your board tonight.", 5);
  }
  const token = nk.uuidv4();
  let problem = "";
  socUpdate(nk, [{ userId: me, key: CONTRACT_RUNS, edit: function (v) {
    problem = "";
    if (v.world !== worldId || Number(v.night) !== list.night) {
      v.world = worldId;
      v.night = list.night;
      v.runs = {};
      v.key_given = false;
    }
    const run = (v.runs || {})[c.id];
    if (run && run.status === "done") {
      problem = "You already finished that contract tonight.";
      return;
    }
    v.runs = v.runs || {};
    v.runs[c.id] = { token: token, status: "started", at: socNow(), pay: c.pay, kind: c.kind };
  } }]);
  if (problem !== "") {
    throw socError(problem, 9);
  }
  return JSON.stringify({ token: token, contract: contractDecorate(c) });
}

function rpcNightContractResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user");
  const token = String(req.token || "");
  if (!wldRecord(nk, worldId) || user === "" || token === "") {
    throw socError("Bad request.", 3);
  }
  let found: any = null;
  let giveKey = false;
  socUpdate(nk, [{ userId: user, key: CONTRACT_RUNS, edit: function (v) {
    found = null;
    giveKey = false;
    if (v.world !== worldId) {
      return;
    }
    for (const id in (v.runs || {})) {
      const r = v.runs[id];
      if (r.token === token && r.status === "started") {
        r.status = req.ok === true ? "done" : "failed";
        found = { id: id, pay: Number(r.pay || 0), kind: r.kind };
        if (req.ok === true && v.key_given !== true) {
          v.key_given = true;
          giveKey = true;
        }
      }
    }
  } }]);
  if (!found) {
    throw socError("No such contract run.", 5);   // unknown, already reported, or a different World
  }
  if (req.ok !== true) {
    return JSON.stringify({ ok: true, paid: 0 });
  }
  const now = socNow();
  const rules = wldEconRules(nk);
  let paid = 0;
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) {
    paid = wldEarnInEdit(v, rules, "contract", found.pay, now);
    balance = Number(v.money || 0);
    if (giveKey) {
      const gear: string[] = socIsArray(v.gear) ? v.gear : [];
      if (gear.indexOf("cache_key") < 0 && gear.length < CHAR_GEAR_MAX) {
        gear.push("cache_key");   // AC5: a key for tonight's Last Run caches
      }
      v.gear = gear;
    }
  });
  wldLedgerAdd(nk, user, worldId, [{ at: now, change: paid, balance: balance, source: "contract:" + found.id, reason: "contract" }]);
  wldEconDaily(nk, worldId, "in", "contract", paid, now);
  socUpdate(nk, [{ userId: user, key: "contracts_done", edit: function (v) {
    const day = socDay(now);
    if (v.day !== day) {
      v.day = day;
      v.count = {};
    }
    v.count = v.count || {};
    v.count[worldId] = Number(v.count[worldId] || 0) + 1;
  } }]);
  return JSON.stringify({ ok: true, paid: paid, key: giveKey });
}
