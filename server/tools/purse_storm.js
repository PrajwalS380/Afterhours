// Many phones of few people at the same moment against a REAL Nakama (S-24, LB-1): half of all answers are thrown away and the
// wish is sent again. Afterwards purse, wallet and Nakama's own ledger must agree, and no order may be there twice.
//   node server/tools/purse_storm.js http://127.0.0.1:7350 [people] [rounds]
const [url, people, rounds] = [process.argv[2] || "http://127.0.0.1:7350", Number(process.argv[3] || 6), Number(process.argv[4] || 25)];
const KEY = "ahdev-5ed1e343e57ece3c622e1c7f";        // in every APK, not secret
const assert = require("assert");
const took = [];
async function rpc(token, id, body) {
  const t = performance.now();
  const r = await fetch(url + "/v2/rpc/" + id, { method: "POST", headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" }, body: JSON.stringify(JSON.stringify(body)) });
  const j = await r.json();
  took.push(performance.now() - t);
  return r.status === 200 ? { ok: true, data: JSON.parse(j.payload) } : { ok: false, code: r.status, why: j.message };
}
async function person(i) {
  const device = "storm-" + Date.now() + "-" + i + "-" + Math.random().toString(36).slice(2);
  const s = await (await fetch(url + "/v2/account/authenticate/device?create=true", { method: "POST", headers: { Authorization: "Basic " + Buffer.from(KEY + ":").toString("base64"), "Content-Type": "application/json" }, body: JSON.stringify({ id: device }) })).json();
  const gate = (await rpc(s.token, "account_status", {})).data;
  for (const r of [await rpc(s.token, "age_confirm", { dob: "1995-05-05" }), await rpc(s.token, "consent_set", { ...gate.versions, analytics: false, marketing: false })]) { assert(r.ok, "18+ and consent: " + JSON.stringify(r)); }
  const hex = () => Array.from({ length: 32 }, () => "0123456789abcdef"[Math.floor(Math.random() * 16)]).join("");
  const purse = { id: hex(), kauri: 1000, moti: 100, mohar: 3000, owned: ["kestrel/cloudburst"], stones: ["tester", "tester_mohar"] };
  const phones = [hex(), hex(), hex()];
  const joins = await Promise.all(phones.map((p) => rpc(s.token, "kv_purse_take", { phone: p, purse: purse })));
  assert.strictEqual(joins.filter((j) => j.ok && j.data.took).length, 1, "taken over once, though three phones asked at once: " + JSON.stringify(joins).slice(0, 300));
  const ship = (await rpc(s.token, "kv_purse_get", { phone: phones[0] })).data.wreck;
  assert(ship.mode === "drawn" && ship.holds.length === 10, "a ship lies there: " + JSON.stringify(ship));
  let busy = 0;
  await Promise.all(phones.map(async (phone) => {
    for (let nr = 1; nr <= rounds; nr++) {
      const o = nr % 4 === 2 ? { nr, do: "wreck", ship: ship.id, hatch: nr === rounds - rounds % 4 - 2 ? -1 : Math.floor(Math.random() * 10) } : nr % 3 ? { nr, do: "chest", kind: ["bronze", "gold"][nr % 2] } : { nr, do: "night", night: { level: 1, seconds: 100, beaten: nr % 5, ended: Date.now() / 1000 } };
      for (let tries = 0; tries < 12; tries++) {
        const twice = await Promise.all([rpc(s.token, "kv_purse_tell", { phone, orders: [o] }), rpc(s.token, "kv_purse_tell", { phone, orders: [o] })]);      // sent twice at once
        const good = twice.filter((r) => r.ok).map((r) => r.data.answers[nr]);
        busy += 2 - good.length;
        if (good.length === 2) { assert.deepStrictEqual(good[0], good[1], "two different answers to one order"); }
        if (good.length > 0 && Math.random() < 0.5) { break; }                     // else: "the answer was lost"
      }
    }
  }));
  const end = (await rpc(s.token, "kv_purse_get", { phone: phones[0] })).data;
  const bare = end.wreck.holds.filter((x) => x !== "");                // a chest may have brought a thing of the ship: that hatch costs nothing
  assert(new Set(bare).size === bare.length, "never twice the same");
  assert((3000 - end.mohar) % ship.price === 0 && 3000 - end.mohar <= bare.length * ship.price && 3000 - end.mohar <= 1490, "paid " + (3000 - end.mohar) + " for " + bare.length);
  assert(new Set(end.owned).size === end.owned.length, "nothing is owned twice");
  return { token: s.token, end, busy, phones };
}
(async () => {
  const t = Date.now();
  const all = await Promise.all(Array.from({ length: people }, (_, i) => person(i)));
  const ids = all.map((a) => JSON.parse(Buffer.from(a.token.split(".")[1], "base64").toString()).uid);
  took.sort((a, b) => a - b);
  console.log("STORM " + JSON.stringify({ people, calls: took.length, seconds: (Date.now() - t) / 1000, ms_half: Math.round(took[took.length >> 1]), ms_99: Math.round(took[Math.floor(took.length * 0.99)]), busy: all.reduce((n, a) => n + a.busy, 0) }));
  all.forEach((a, i) => console.log("PERSON " + ids[i] + " " + JSON.stringify({ kauri: a.end.kauri, moti: a.end.moti, mohar: a.end.mohar, owned: a.end.owned.length, hatches: a.end.wreck.holds.filter((x) => x !== "").length, opened: Object.values(a.end.opened).reduce((x, y) => x + y, 0) })));
})().catch((e) => { console.error("STORM FAILED", e); process.exit(1); });
