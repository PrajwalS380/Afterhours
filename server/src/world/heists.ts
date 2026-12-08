// Heist targets: a seeded generator and a solvability checker (DR-056, ₹0 code per D-203). Decision D-185.
// Pure part (no Nakama, no clock, no Math.random): heistGenerate(templateId, seed, mode, security) → layout | null
//   A layout is a room graph variant, locked doors and keycards, guard patrols with timings, cameras with on/off
//   cycles, a disguise locker, a vault type, police arrival time and 1–3 twists. It is exported as plain JSON for
//   match servers (heist_layout).
// heistCheck(layout) proves three ways in (all must exist, AC2):
//   quiet: in and out with the loot, never seen (guards by time step, cameras unless the security room was visited),
//          using keycards for locked doors;
//   smart: the same, but the path must pick up the disguise (guards and cameras ignore a disguised player outside
//          restricted rooms) — an inside person (twist) opens the staff door;
//   loud:  breach doors and crack the vault before the police arrive + the vault's defence time.
// A seed whose layout fails is discarded: the next sub-seed is tried (max 50); twists are part of the proof.
// Server part: per World, each template is a target with a seed, a security level (+1 per robbery, max 5) and a
// 3-day cooldown (AC6). heist_result pays DIRTY money into the crew bank (split by its rule), capped, min 3 humans
// (2 in a duo heist).

interface HeistTemplate {
  id: string;
  name: MysText;
  rooms: string[];
  edges: number[][];                 // doors [a, b]
  removable: number[][];             // layout variants: one of these may be walled off (if the graph stays connected)
  extra: number[][];                 // layout variants: one of these may be opened
  entries: number[];
  vault: number;
  security: number;                  // the CCTV / guard office: visiting it turns cameras off for the quiet path
  lockers: number[];                 // where a disguise can be found
  restricted: number[];              // disguises don't work here
  payout: number;                    // dirty money for a clean job at security 0
}

const HEIST_VAULTS: { [id: string]: { crack: number; defend: number } } = {
  combination: { crack: 4, defend: 6 }, time_lock: { crack: 8, defend: 10 }, biometric: { crack: 5, defend: 5 }, drill_safe: { crack: 6, defend: 7 },
};
const HEIST_TWISTS: { id: string; needs: (h: any) => boolean }[] = [
  { id: "extra_patrol", needs: function (h) { return h.mode !== "duo" && h.guards.length < 4; } },
  { id: "camera_upgrade", needs: function (h) { return h.cameras.length >= 1; } },
  { id: "sealed_exit", needs: function (h) { return h.entries.length >= 2; } },
  { id: "inside_person", needs: function (h) { return h.staffDoor !== null; } },
  { id: "power_flicker", needs: function (h) { return h.cameras.length >= 1; } },
  { id: "reinforced_vault", needs: function (h) { return h.vault.type !== "time_lock"; } },
];
const HEIST_BREACH = 2;
const HEIST_MAX_SUBSEEDS = 50;

function heistTemplates(): HeistTemplate[] {
  const t = function (en: string, hi: string, hinglish: string): MysText { return { en: en, hi: hi, hinglish: hinglish }; };
  return [
    { id: "bank_vault", name: t("Harbour Mercantile Bank", "हार्बर मर्केंटाइल बैंक", "Harbour Mercantile Bank"),
      rooms: ["street_door", "lobby", "teller_hall", "manager_office", "staff_room", "security_room", "corridor", "antechamber", "vault", "roof_hatch", "server_room"],
      edges: [[0, 1], [1, 2], [2, 6], [6, 3], [6, 4], [6, 5], [6, 7], [7, 8], [9, 10], [10, 6], [2, 3]], removable: [[2, 3], [2, 6]], extra: [[4, 7], [1, 5], [3, 10]],
      entries: [0, 9], vault: 8, security: 5, lockers: [4], restricted: [5, 7, 8], payout: 12000 },
    { id: "syndicate_warehouse", name: t("Syndicate Warehouse 9", "सिंडिकेट गोदाम 9", "Syndicate Godown 9"),
      rooms: ["loading_dock", "yard", "office", "storage_a", "storage_b", "guard_hut", "locker_room", "cold_room", "strong_room", "side_gate"],
      edges: [[0, 1], [1, 2], [1, 3], [3, 4], [4, 7], [7, 8], [1, 5], [5, 6], [6, 4], [9, 3], [2, 6]], removable: [[2, 6], [1, 3]], extra: [[2, 5], [0, 3], [6, 7]],
      entries: [0, 9], vault: 8, security: 5, lockers: [6], restricted: [5, 7, 8], payout: 9000 },
    { id: "jewellery_exchange", name: t("Kalapur Jewellery Exchange", "कालापुर ज्वेलरी एक्सचेंज", "Kalapur Jewellery Exchange"),
      rooms: ["front", "showroom", "gem_lab", "back_office", "cloakroom", "cctv_room", "corridor", "strong_gate", "vault", "service_lift"],
      edges: [[0, 1], [1, 2], [1, 6], [6, 3], [6, 4], [6, 5], [6, 7], [7, 8], [9, 6], [2, 3]], removable: [[2, 3], [1, 2]], extra: [[3, 7], [4, 5], [2, 9]],
      entries: [0, 9], vault: 8, security: 5, lockers: [4], restricted: [5, 7, 8], payout: 11000 },
    { id: "cargo_ship", name: t("The Salt Monsoon (cargo ship)", "सॉल्ट मॉनसून (मालवाहक जहाज़)", "Salt Monsoon (cargo jahaaz)"),
      rooms: ["gangway", "deck", "bridge", "crew_quarters", "galley", "cargo_hold", "engine_room", "captain_cabin", "ship_safe", "lifeboat"],
      edges: [[0, 1], [1, 2], [1, 3], [1, 4], [4, 5], [5, 6], [3, 7], [7, 8], [2, 7], [9, 1], [6, 3]], removable: [[2, 7], [6, 3]], extra: [[5, 7], [9, 4], [2, 3]],
      entries: [0, 9], vault: 8, security: 2, lockers: [3], restricted: [2, 7, 8], payout: 10000 },
    { id: "museum", name: t("Old Port Maritime Museum", "पुराना बंदरगाह समुद्री संग्रहालय", "Old Port Maritime Museum"),
      rooms: ["main_hall", "gallery_east", "gallery_west", "archive", "staff_room", "control_room", "restoration_lab", "exhibit_gate", "vault", "skylight"],
      edges: [[0, 1], [0, 2], [1, 3], [2, 4], [4, 5], [3, 6], [6, 7], [7, 8], [9, 6], [2, 6], [1, 5]], removable: [[2, 6], [1, 5]], extra: [[3, 7], [4, 6], [0, 5]],
      entries: [0, 9], vault: 8, security: 5, lockers: [4], restricted: [5, 7, 8], payout: 10000 },
  ];
}

function heistTemplateById(id: string): HeistTemplate | null {
  return heistTemplates().filter(function (t) { return t.id === id; })[0] || null;
}

function heistNeighbours(n: number, edges: number[][]): number[][] {
  const adj: number[][] = [];
  for (let i = 0; i < n; i++) { adj.push([]); }
  edges.forEach(function (e) { adj[e[0]].push(e[1]); adj[e[1]].push(e[0]); });
  return adj;
}

function heistConnected(n: number, edges: number[][]): boolean {
  const adj = heistNeighbours(n, edges);
  const seen = [0];
  for (let i = 0; i < seen.length; i++) {
    adj[seen[i]].forEach(function (x) { if (seen.indexOf(x) < 0) { seen.push(x); } });
  }
  return seen.length === n;
}

function heistDoorKey(a: number, b: number): string {
  return Math.min(a, b) + "-" + Math.max(a, b);
}

// Where guard g is at time t: its route, with waits, repeats.
function heistGuardAt(g: any, t: number): number {
  return g.steps[t % g.steps.length];
}

function heistCameraOn(c: any, t: number): boolean {
  if (c.always) { return true; }
  return (t % (c.on + c.off)) < c.on;
}

function heistGcd(a: number, b: number): number { return b === 0 ? a : heistGcd(b, a % b); }

function heistPeriod(h: any): number {
  let l = 1;
  h.guards.forEach(function (g: any) { l = l / heistGcd(l, g.steps.length) * g.steps.length; });
  h.cameras.forEach(function (c: any) { if (!c.always) { l = l / heistGcd(l, c.on + c.off) * (c.on + c.off); } });
  return l;
}

// Quiet / smart path search: breadth-first over (room, time mod period, keys, cameras off, loot, disguise, disguise
// used), with numeric state keys and parent links. Returns the room path or null. `smart`: the loot must be taken
// while wearing the disguise.
function heistSneak(h: any, smart: boolean): number[] | null {
  const n = h.rooms.length;
  const adj = heistNeighbours(n, h.edges);
  const L = heistPeriod(h);
  const restricted = h.restricted;
  const inside = smart && h.twists.indexOf("inside_person") >= 0;
  // Precompute who is where at each time step (one period).
  const guardAt: number[][] = [];
  const camAt: boolean[][] = [];
  for (let t = 0; t < L; t++) {
    guardAt.push(h.guards.map(function (g: any) { return heistGuardAt(g, t); }));
    const cams: boolean[] = [];
    for (let r = 0; r < n; r++) { cams.push(false); }
    h.cameras.forEach(function (c: any) { if (heistCameraOn(c, t)) { cams[c.room] = true; } });
    camAt.push(cams);
  }
  const seenBy = function (room: number, prev: number, t: number, cam: number, dis: number): boolean {
    if (dis && restricted.indexOf(room) < 0) { return false; }          // a disguise works outside restricted rooms
    const now = guardAt[t % L];
    const before = guardAt[(t - 1 + L) % L];
    for (let i = 0; i < now.length; i++) {
      if (now[i] === room || (prev !== room && now[i] === prev && before[i] === room)) { return true; }   // incl. passing in a doorway
    }
    return !cam && camAt[t % L][room];
  };
  // state = ((((((room * L + tm) * 4 + keys) * 2 + cam) * 2 + loot) * 2 + dis) * 2 + used)
  const enc = function (r: number, tm: number, keys: number, cam: number, loot: number, dis: number, used: number) {
    return ((((((r * L + tm) * 4 + keys) * 2 + cam) * 2 + loot) * 2 + dis) * 2 + used);
  };
  const seen: { [k: number]: boolean } = {};
  const qr: number[] = []; const qt: number[] = []; const qk: number[] = []; const qc: number[] = []; const ql: number[] = [];
  const qd: number[] = []; const qu: number[] = []; const parent: number[] = [];
  const push = function (r: number, t: number, k: number, c: number, l: number, d: number, u: number, p: number) {
    const e = enc(r, t % L, k, c, l, d, u);
    if (seen[e]) { return; }
    seen[e] = true;
    qr.push(r); qt.push(t); qk.push(k); qc.push(c); ql.push(l); qd.push(d); qu.push(u); parent.push(p);
  };
  h.entries.forEach(function (e: number) {
    if (h.sealed.indexOf(e) < 0 && !seenBy(e, e, 0, 0, 0)) { push(e, 0, 0, 0, 0, 0, 0, -1); }
  });
  for (let qi = 0; qi < qr.length && qi < 300000; qi++) {
    const r = qr[qi];
    if (ql[qi] && h.entries.indexOf(r) >= 0 && h.sealed.indexOf(r) < 0 && parent[qi] >= 0 && (!smart || qu[qi])) {
      const path: number[] = [];
      for (let x = qi; x >= 0; x = parent[x]) { path.unshift(qr[x]); }
      return path;
    }
    const moves = [r].concat(adj[r]);
    for (let m = 0; m < moves.length; m++) {
      const to = moves[m];
      let keys = qk[qi];
      if (to !== r) {
        const door = heistDoorKey(r, to);
        if (door === h.vaultDoor && !(keys & 2)) { continue; }                          // the vault keycard
        if (door === h.staffDoor && !(keys & 1) && !inside) { continue; }
        if (h.sealed.indexOf(to) >= 0) { continue; }
      }
      const t = qt[qi] + 1;
      if (h.keycards.staff === to) { keys |= 1; }
      if (h.keycards.vault === to) { keys |= 2; }
      const cam = qc[qi] || (to === h.securityRoom && !h.camerasLocked) ? 1 : 0;
      const dis = qd[qi] || (smart && h.disguise === to) ? 1 : 0;
      const loot = ql[qi] || to === h.vault.room ? 1 : 0;
      const used = qu[qi] || (to === h.vault.room && dis) ? 1 : 0;
      if (seenBy(to, r, t, cam, dis)) { continue; }
      push(to, t, keys, cam, loot, dis, used, qi);
    }
  }
  return null;
}

// Loud path: shortest breach route (locked doors cost HEIST_BREACH steps) to the vault, then the crack.
function heistLoud(h: any): { time: number; limit: number } {
  const n = h.rooms.length;
  const adj = heistNeighbours(n, h.edges);
  const dist: number[] = [];
  for (let i = 0; i < n; i++) { dist.push(1e9); }
  const open = h.entries.filter(function (e: number) { return h.sealed.indexOf(e) < 0; });
  open.forEach(function (e: number) { dist[e] = 0; });
  const done: boolean[] = dist.map(function () { return false; });
  for (let k = 0; k < n; k++) {
    let u = -1;
    for (let i = 0; i < n; i++) { if (!done[i] && (u < 0 || dist[i] < dist[u])) { u = i; } }
    if (u < 0 || dist[u] >= 1e9) { break; }
    done[u] = true;
    adj[u].forEach(function (v) {
      const door = heistDoorKey(u, v);
      const cost = 1 + (door === h.staffDoor ? HEIST_BREACH : 0) + (door === h.vaultDoor ? h.vault.crack : 0);
      if (dist[u] + cost < dist[v]) { dist[v] = dist[u] + cost; }
    });
  }
  return { time: dist[h.vault.room], limit: h.police + h.vault.defend };
}

function heistCheck(h: any): { ok: boolean; failed: string; quiet: number; smart: number; loud: number } {
  const quiet = heistSneak(h, false);
  if (!quiet) { return { ok: false, failed: "quiet", quiet: 0, smart: 0, loud: 0 }; }
  const smart = heistSneak(h, true);
  if (!smart) { return { ok: false, failed: "smart", quiet: quiet.length, smart: 0, loud: 0 }; }
  const loud = heistLoud(h);
  if (!(loud.time <= loud.limit)) { return { ok: false, failed: "loud", quiet: quiet.length, smart: smart.length, loud: loud.time }; }
  return { ok: true, failed: "", quiet: quiet.length, smart: smart.length, loud: loud.time };
}

// One attempt for one sub-seed (no check).
function heistBuild(t: HeistTemplate, rng: () => number, mode: string, security: number): any {
  const n = t.rooms.length;
  let edges = t.edges.map(function (e) { return e.slice(); });
  const variant: { removed: number[] | null; added: number[] | null } = { removed: null, added: null };
  if (rng() < 0.6) {
    const r = t.removable[mysPick(rng, t.removable.length)];
    const rest = edges.filter(function (e) { return heistDoorKey(e[0], e[1]) !== heistDoorKey(r[0], r[1]); });
    if (heistConnected(n, rest)) { edges = rest; variant.removed = r; }
  }
  if (rng() < 0.6) {
    const a = t.extra[mysPick(rng, t.extra.length)];
    edges.push(a.slice());
    variant.added = a;
  }
  const vaultEdge = edges.filter(function (e) { return e[0] === t.vault || e[1] === t.vault; })[0];
  const inner = edges.filter(function (e) {
    return t.entries.indexOf(e[0]) < 0 && t.entries.indexOf(e[1]) < 0 && e[0] !== t.vault && e[1] !== t.vault;
  });
  const staff = rng() < 0.7 && inner.length > 0 ? inner[mysPick(rng, inner.length)] : null;
  const plain = function (except: number[]) {
    const out: number[] = [];
    for (let i = 0; i < n; i++) { if (i !== t.vault && t.entries.indexOf(i) < 0 && except.indexOf(i) < 0) { out.push(i); } }
    return out;
  };
  const rooms = plain([]);
  const duo = mode === "duo";
  const guardCount = Math.min(duo ? 2 : 4, 1 + mysPick(rng, 2) + Math.floor(security / 2));
  const guards: any[] = [];
  for (let g = 0; g < guardCount; g++) {
    // A patrol: a short walk through plain rooms and back, waiting 1–2 steps in each room.
    const adj = heistNeighbours(n, edges);
    let cur = rooms[mysPick(rng, rooms.length)];
    const walk = [cur];
    const len = 2 + mysPick(rng, 2);
    for (let i = 1; i < len; i++) {
      const next = adj[cur].filter(function (x) { return rooms.indexOf(x) >= 0 && walk.indexOf(x) < 0; });
      if (next.length === 0) { break; }
      cur = next[mysPick(rng, next.length)];
      walk.push(cur);
    }
    const loop = walk.concat(walk.slice(1, -1).reverse());
    const steps: number[] = [];
    loop.forEach(function (r) { const w = 1 + mysPick(rng, 2); for (let k = 0; k < w; k++) { steps.push(r); } });
    guards.push({ route: walk, steps: steps });
  }
  const camRooms = mysShuffle(rng, plain([t.security]));
  const camCount = Math.min(camRooms.length, (duo ? 1 : 1 + mysPick(rng, 2)) + (security >= 3 ? 1 : 0));
  const cameras = camRooms.slice(0, camCount).map(function (r) { return { room: r, on: 2 + mysPick(rng, 2), off: 1 + mysPick(rng, 2), always: false }; });
  const vt = Object.keys(HEIST_VAULTS)[mysPick(rng, Object.keys(HEIST_VAULTS).length)];
  const keyRooms = plain([]);
  const h: any = {
    template: t.id, mode: mode, security: security, rooms: t.rooms.slice(), edges: edges, variant: variant,
    entries: t.entries.slice(), sealed: [], securityRoom: t.security, camerasLocked: false, restricted: t.restricted.slice(),
    vault: { room: t.vault, type: vt, crack: HEIST_VAULTS[vt].crack * (duo ? 1.25 : 1), defend: HEIST_VAULTS[vt].defend },
    vaultDoor: heistDoorKey(vaultEdge[0], vaultEdge[1]), staffDoor: staff ? heistDoorKey(staff[0], staff[1]) : null,
    keycards: { vault: keyRooms[mysPick(rng, keyRooms.length)], staff: staff ? keyRooms[mysPick(rng, keyRooms.length)] : -1 },
    disguise: t.lockers[mysPick(rng, t.lockers.length)], guards: guards, cameras: cameras,
    police: Math.max(4, 14 - security + (duo ? 4 : 0)), twists: [],
  };
  // Twists (AC5): 1–3 from the catalogue whose prerequisites hold, applied to the layout before the proof.
  const want = 1 + mysPick(rng, 3);
  mysShuffle(rng, HEIST_TWISTS).forEach(function (tw) {
    if (h.twists.length >= want || !tw.needs(h)) { return; }
    h.twists.push(tw.id);
    if (tw.id === "extra_patrol") {
      const r = rooms[mysPick(rng, rooms.length)];
      h.guards.push({ route: [r], steps: [r, r, r, r] });
    } else if (tw.id === "camera_upgrade") {
      h.cameras[mysPick(rng, h.cameras.length)].always = true;
    } else if (tw.id === "sealed_exit") {
      h.sealed.push(h.entries[mysPick(rng, h.entries.length)]);
    } else if (tw.id === "power_flicker") {
      h.cameras.forEach(function (c: any) { c.off += 1; });
    } else if (tw.id === "reinforced_vault") {
      h.vault.crack += 3; h.vault.defend += 2;
    }
  });
  return h;
}

// AC1: the same template, seed, mode and security always give the same layout (or null if no sub-seed passes).
function heistGenerate(templateId: string, seed: number, mode: string, security: number): any {
  const t = heistTemplateById(templateId);
  if (!t || (mode !== "crew" && mode !== "duo")) {
    return null;
  }
  for (let sub = 0; sub < HEIST_MAX_SUBSEEDS; sub++) {
    const rng = mysRng(mysHash("heist|" + t.id + "|" + (seed >>> 0) + "|" + mode + "|" + security + "|" + sub));
    const h = heistBuild(t, rng, mode, security);
    const c = heistCheck(h);
    if (c.ok) {
      h.seed = seed >>> 0;
      h.subSeed = sub;
      h.proof = { quiet: c.quiet, smart: c.smart, loud: c.loud };
      return h;
    }
  }
  return null;                                        // AC2: discarded
}

// ------------------------------------------------------------------ server part

const HEIST_COOLDOWN_MS = 3 * SOC_DAY_MS;
const HEIST_MAX_SECURITY = 5;

function heistState(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_heists", userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : { targets: {} };
  return v;
}

// Every template is a target in every World; the first seed comes from the World seed.
function heistTarget(nk: nkruntime.Nakama, worldId: string, id: string): { [key: string]: any } | null {
  const w = wldRecord(nk, worldId);
  if (!w || !heistTemplateById(id)) {
    return null;
  }
  const t = heistState(nk, worldId).targets[id];
  return t || { seed: mysHash(String(w.seed) + "|heist|" + id), security: 0, cooldownUntil: 0, robbed: 0 };
}

function rpcHeistTargets(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const lang = mysLang(socLang());
  const now = socNow();
  return JSON.stringify({ targets: heistTemplates().map(function (t) {
    const s = heistTarget(nk, worldId, t.id) || {};
    const h = heistGenerate(t.id, Number(s.seed), "crew", Number(s.security || 0));
    return { target: t.id, name: (t.name as any)[lang], security: Number(s.security || 0), ready: now >= Number(s.cooldownUntil || 0),
      cooldown_until: Number(s.cooldownUntil || 0), vault: h ? h.vault.type : "", entries: h ? h.entries.length : 0 };   // D-1092: no twists, sealed exits included
  }) });
}

function rpcHeistLayout(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);           // guard routes and keycards are for the match server, not players
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const s = heistTarget(nk, worldId, String(req.target || ""));
  const mode = req.mode === "duo" ? "duo" : "crew";
  if (!s) {
    throw socError("Bad request.", 3);
  }
  const h = heistGenerate(String(req.target), Number(s.seed), mode, Number(s.security || 0));
  if (!h) {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ layout: h });
}

function rpcHeistResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const players: string[] = (socIsArray(req.players) ? req.players : []).map(function (p: any) { return String(p); });
  const r = heistSettle(nk, String(req.world_id || ""), String(req.target || ""), socCrew(nk, String(req.crew_id || "")),
    String(req.ref || ""), req.mode === "duo" ? "duo" : "crew", players, req.success === true, String(req.path || ""));
  if (r.bad) {
    throw socError("Bad request.", 3);
  }
  delete r.bad;
  return JSON.stringify(r);
}

// Settles one finished heist (from rpcHeistResult or the game server's signed match report, heistOnResult): the same
// report twice pays once; a success puts the target on its 3-day cooldown with security +1 and pays the crew bank
// dirty money (AC9: ≥ 3 humans with a character in the World, 2 in a duo heist).
function heistSettle(nk: nkruntime.Nakama, worldId: string, target: string, crew: { [key: string]: any } | null, ref: string,
    mode: string, rawPlayers: string[], success: boolean, path: string): { [key: string]: any } {
  const players: string[] = rawPlayers.filter(function (p: string, i: number, a: string[]) {
    return SOC_UUID.test(p) && a.indexOf(p) === i && wldChar(nk, p, worldId) !== null;
  });
  const t = heistTemplateById(target);
  const s = heistTarget(nk, worldId, target);
  if (!t || !s || !crew || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || ["quiet", "smart", "loud"].indexOf(path) < 0) {
    return { ok: false, paid: 0, bad: true };
  }
  if (players.length < (mode === "duo" ? 2 : 3)) {
    return { ok: false, paid: 0, bad: true, reason: "humans" };      // min 3 humans (2 in a duo heist)
  }
  const now = socNow();
  if ((heistState(nk, worldId).refs || []).indexOf(ref) >= 0) {
    return { ok: true, paid: 0, duplicate: true };   // the same report twice pays once
  }
  if (now < Number(s.cooldownUntil || 0)) {
    return { ok: false, reason: "cooldown" };
  }
  let fresh = false;
  let security = 0;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_heists", edit: function (v) {
    v.targets = v.targets || {};
    v.refs = socIsArray(v.refs) ? v.refs : [];
    fresh = v.refs.indexOf(ref) < 0;
    if (!fresh) { return; }
    v.refs = v.refs.concat([ref]).slice(-300);
    const cur = v.targets[target] || s;
    if (success) {
      // AC6: 3-day cooldown, security +1, a fresh seed for the next job.
      cur.security = Math.min(HEIST_MAX_SECURITY, Number(cur.security || 0) + 1);
      cur.cooldownUntil = now + HEIST_COOLDOWN_MS;
      cur.robbed = Number(cur.robbed || 0) + 1;
      cur.seed = mysHash(String(cur.seed) + "|next|" + cur.robbed);
    }
    v.targets[target] = cur;
    security = cur.security;
  } }]);
  if (!fresh || !success) {
    return { ok: true, paid: 0 };
  }
  // Payout: dirty money, scaled by the security level it was robbed at and the path, capped by the economy monitor
  // (remote config world_economy.heist_cap, DR-072 tunes it).
  const pathFactor: { [p: string]: number } = { quiet: 1.2, smart: 1.1, loud: 0.8 };
  const dialCap = econDials(nk, worldId).heist_cap;      // DR-072's dial first, then remote config
  const cap = dialCap !== undefined ? Number(dialCap) : socTuneNum(socTuneObj(socTuning(nk).world_economy).heist_cap, 20000, 0, 200000);
  const dirty = Math.min(cap, Math.round(t.payout * (1 + 0.15 * Math.max(0, security - 1)) * pathFactor[path] * (mode === "duo" ? 0.5 : 1)));
  bankDistribute(nk, worldId, crew, 0, dirty, {}, "heist", false);
  wldAppend(nk, worldId, [{ type: "heist_done", at: now, by: "heist", visibility: "public", actors: [crew.id],
    data: { crew: crew.id, target: target, path: path, players: players.slice(0, 20) } }]);
  try {
    rpcMysterySeasonRelease({ env: {}, node: "" } as any, { info: function () {}, warn: function () {}, error: function () {} } as any, nk,
      JSON.stringify({ world_id: worldId, source: "heist", ref: "heist:" + ref }));   // SYS-W13: heists release faction clues
  } catch (e) {
    // no season in this World
  }
  return { ok: true, paid: dirty, dirty: true };
}

// ---------------------------------------------------------------- the heist on a game server (DR-055, D-1091)

const HEIST_PLAY_TIMEOUT_MS = 30 * 60 * 1000;

function heistMatchInfo(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, gs: any): any {
  return { host: gs.host, port: gs.port, token: gs.token, cert: gs.cert || "", ticket: matchTicket(ctx, nk, me, String(gs.token)),
    mode: "heist" };
}

// A crew member books (or joins) the crew's heist on a game server: every member who taps the same ready target gets
// the same server, so the crew plays together. Players never see the layout; the game server fetches it.
function rpcHeistPlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const target = String(req.target || "");
  const mode = req.mode === "duo" ? "duo" : "crew";
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const crew = socMyCrew(nk, me);
  if (!crew) {
    throw socError("Heists are crew jobs. Join a crew first.", 9);
  }
  const s = heistTarget(nk, worldId, target);
  if (!heistTemplateById(target) || !s) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  if (now < Number(s.cooldownUntil || 0)) {
    throw socError("This target is cooling down after a robbery.", 9);
  }
  const servers = mmServers(nk, now);
  const got = nk.storageRead([{ collection: MM, key: "hs_c_" + crew.id, userId: SYSTEM_USER }]);
  const mine = got.length > 0 ? socPlain(got[0].value) : {};
  if (mine.world === worldId && mine.target === target && now - Number(mine.at || 0) < HEIST_PLAY_TIMEOUT_MS) {
    for (const gs of servers) {
      if (gs.token === mine.token) {
        return JSON.stringify({ match: heistMatchInfo(ctx, nk, me, gs) });
      }
    }
  }
  for (const gs of servers) {
    if (!gs.token && gs.state === "idle") {
      gs.token = nk.uuidv4().replace(/-/g, "");
      gs.seed = Math.floor(Math.random() * 1000000) + 1;
      gs.assigned = now;
      gs.humansExpected = mode === "duo" ? 2 : 3;
      gs.reserved = gs.humansExpected;
      gs.mode = "heist";
      gs.lobby = "";
      gs.caseId = target;
      gs.room = false;
      gs.ranked = false;
      gs.bots = true;
      if (!writeServerIf(nk, gs, gs._v || "*")) {
        continue;
      }
      nk.storageWrite([
        { collection: MM, key: "hs_m_" + gs.token, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
          value: { crew: crew.id, world: worldId, target: target, mode: mode, at: now } },
        { collection: MM, key: "hs_c_" + crew.id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
          value: { token: gs.token, world: worldId, target: target, at: now } }]);
      return JSON.stringify({ match: heistMatchInfo(ctx, nk, me, gs) });
    }
  }
  return JSON.stringify({ queued: true });
}

// The booking behind a game server's token: {crew, world, target, mode}, or null.
function heistBooking(nk: nkruntime.Nakama, token: string): any {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return null;
  }
  const got = nk.storageRead([{ collection: MM, key: "hs_m_" + token, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

// Servers only: the booked heist's full layout (guards, keycards, twists) for the game server that runs it.
function rpcHeistServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const b = heistBooking(nk, String(parseJson(payload).token || ""));
  if (!b) {
    throw socError("No such heist.", 5);
  }
  const s = heistTarget(nk, String(b.world), String(b.target));
  const h = s ? heistGenerate(String(b.target), Number(s.seed), String(b.mode), Number(s.security || 0)) : null;
  if (!h) {
    throw socError("Bad request.", 3);
  }
  const scout = heistScoutIntel(nk, String(b.world), String(b.crew), String(b.target), h);   // D-1092: plan, alert, intel
  return JSON.stringify({ layout: h, target: String(b.target), mode: String(b.mode), world: String(b.world), plan: scout.plan,
    alert: scout.alert, intel: scout.intel, hackers: heistHackerRanks(nk, String(b.world), String(b.crew)) });
}

// The game server's signed match_result for a heist settles it (the phones never report their own result).
function heistOnResult(nk: nkruntime.Nakama, req: { [key: string]: any }): void {
  if (String(req.mode || "") !== "heist") {
    return;
  }
  const token = String(req.token || "");
  const b = heistBooking(nk, token);
  if (!b) {
    return;
  }
  nk.storageDelete([{ collection: MM, key: "hs_m_" + token, userId: SYSTEM_USER }, { collection: MM, key: "hs_c_" + String(b.crew), userId: SYSTEM_USER }]);
  const crew = socCrew(nk, String(b.crew));
  if (!crew) {
    return;
  }
  const players = (socIsArray(req.players) ? req.players : []).map(function (p: any) { return p && p.user_id ? String(p.user_id) : ""; })
    .filter(function (u: string) { return u !== "" && socCrewHas(crew, u); });   // only the crew's own humans count
  const hr = req.heist && typeof req.heist === "object" ? req.heist : {};
  heistCrimeScene(nk, String(b.world), String(b.target), String(b.crew), "hs-" + token.substring(0, 40), players,
    socIsArray(req.events) ? req.events : [], Number(req.duration_s || 0));
  heistSettle(nk, String(b.world), String(b.target), crew, "hs-" + token.substring(0, 40), String(b.mode), players, hr.success === true,
    String(hr.path || ""));
  heistHackXp(nk, String(b.world), "hs-" + token.substring(0, 40), players, socIsArray(req.events) ? req.events : []);
}

// DR-057 AC6 (D-1103): the crew members' hacker ranks, for the game server's rank gate on harder panels and the
// gear the rank unlocks. Only ranks (1-5), by user id; members without a character are left out (they count as 1).
function heistHackerRanks(nk: nkruntime.Nakama, worldId: string, crewId: string): { [user: string]: number } {
  const crew = socCrew(nk, crewId);
  const out: { [user: string]: number } = {};
  const life = lifeOf(lifeCatalogue(nk), "hacker");
  if (!crew || !life) {
    return out;
  }
  (crew.members || []).slice(0, 12).forEach(function (m: any) {
    const ch = m && m.id ? wldChar(nk, String(m.id), worldId) : null;
    if (ch) {
      out[String(m.id)] = Number(lifeRank(life, Number(((ch.lives || {}).xp || {}).hacker || 0)).rank);
    }
  });
  return out;
}

// DR-057 (D-1102): every door panel a crew member hacked earns them the hacker life's "hack" XP, whether or not the
// job paid (the skill was real). At most 4 per report; once per report and panel (a retried report pays nothing new);
// the life's daily cap applies. Only the crew's verified humans.
function heistHackXp(nk: nkruntime.Nakama, worldId: string, ref: string, players: string[], events: any[]): void {
  const now = socNow();
  events.filter(function (e: any) {
    return e && e.type === "heist_hack" && players.indexOf(String(e.by)) >= 0;
  }).slice(0, 4).forEach(function (e: any, i: number) {
    if (wldChar(nk, String(e.by), worldId)) {
      socCharEdit(nk, String(e.by), worldId, function (v) {
        lifeXpInEdit(v, lifeCatalogue(nk), "hacker", "hack", 1, "hack:" + ref + ":" + i, now);
      });
    }
  });
}


// ------------------------------------------------------------------ evidence (DR-055 AC8, D-1093)

// What a crew leaves behind becomes a crime scene for the police (DR-059): one item per event the game server saw
// (casings where someone fired, prints on forced doors, camera clips, dropped gear), each naming the crew member it
// points to. Only the crew's verified humans; at most 40 items. Detectives bag them with evidence_collect (servers
// only); quality is what the item is worth when bagged at once (it decays from the crime's time, DR-059 AC2).
const HEIST_EVIDENCE_QUALITY: { [kind: string]: number } = { casing: 70, print: 80, camera: 90, dropped_item: 60 };
const HEIST_CRIMES_KEEP = 200;

function heistCrimeScene(nk: nkruntime.Nakama, worldId: string, target: string, crewId: string, ref: string, players: string[],
    events: any[], durationS: number): void {
  const now = socNow();
  const start = now - Math.max(0, Math.min(7200, durationS)) * 1000;
  const items = events.filter(function (e: any) {
    return e && e.type === "heist_evidence" && HEIST_EVIDENCE_QUALITY[String(e.kind)] !== undefined && players.indexOf(String(e.by)) >= 0;
  }).slice(0, 40).map(function (e: any, i: number) {
    return { id: "h" + (i + 1), type: String(e.kind), suspect: String(e.by), quality: HEIST_EVIDENCE_QUALITY[String(e.kind)],
      at: Math.min(now, start + Number(e.at || 0) * 1000), room: Number(e.room) };
  });
  if (items.length === 0) {
    return;                                            // "Smooth": nothing for the police
  }
  const scene = { ref: ref, crime: "heist", target: target, crew: crewId, at: start, items: items, bagged: [] };
  const key = worldId + "_crimes";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: key, edit: function (v) {
    v.refs = (v.refs || []).filter(function (r: string) { return r !== ref; }).concat([ref]).slice(-HEIST_CRIMES_KEEP);
  } }]);
  nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_crime_" + ref, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: scene }]);
}

// The World's recent crime scenes (servers and tests; players never read them): newest last.
function heistCrimeScenes(nk: nkruntime.Nakama, worldId: string): any[] {
  const idx = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_crimes", userId: SYSTEM_USER }]);
  const refs: string[] = idx.length > 0 ? (socPlain(idx[0].value).refs || []) : [];
  if (refs.length === 0) {
    return [];
  }
  return nk.storageRead(refs.map(function (r) { return { collection: WORLD_STATE, key: worldId + "_crime_" + r, userId: SYSTEM_USER }; }))
    .map(function (o: any) { return socPlain(o.value); });
}
