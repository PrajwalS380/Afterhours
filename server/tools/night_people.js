// For tools/ci/kv_night_paid.sh: people of a real Nakama who go into a shared night, and what their purses say afterwards.
//   node night_people.js go <url> <file> <how many>     signs them in, says hello for their purses, asks for an island
//   node night_people.js look <url> <file>              prints what the night brought, and fails if it isn't there once
const fs = require("fs");
const KEY = "ahdev-5ed1e343e57ece3c622e1c7f";        // in every APK, not secret
const [what, url, file, many] = process.argv.slice(2);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
async function rpc(token, id, body) {
  const r = await fetch(url + "/v2/rpc/" + id, { method: "POST", headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" }, body: JSON.stringify(JSON.stringify(body)) });
  const j = await r.json();
  if (r.status !== 200) throw new Error(id + ": " + j.message);
  return JSON.parse(j.payload);
}
async function go() {
  const out = [];
  for (let i = 0; i < Number(many); i++) {
    const id = "night-" + Date.now() + "-" + i + "-" + Math.random().toString(36).slice(2);
    const s = await (await fetch(url + "/v2/account/authenticate/device?create=true", { method: "POST", headers: { Authorization: "Basic " + Buffer.from(KEY + ":").toString("base64"), "Content-Type": "application/json" }, body: JSON.stringify({ id }) })).json();
    const gate = await rpc(s.token, "account_status", {});
    await rpc(s.token, "age_confirm", { dob: "1995-05-05" });
    await rpc(s.token, "consent_set", { ...gate.versions, analytics: false, marketing: false });
    const phone = "phone" + String(i).padStart(8, "0");
    const had = await rpc(s.token, "kv_purse_take", { phone });
    let way;
    for (let t = 0; ; t++) { try { way = await rpc(s.token, "kv_night_find", { mode: "survive" }); break; } catch (e) { if (t > 40) throw e; await wait(500); } }
    out.push({ token: s.token, phone, kauri: had.kauri, way });
  }
  fs.writeFileSync(file, JSON.stringify(out));
  console.log("PEOPLE " + out.length + " on port " + out.map((o) => o.way.port).join(","));
}
async function look() {
  let bad = 0;
  for (const p of JSON.parse(fs.readFileSync(file))) {
    const v = await rpc(p.token, "kv_purse_get", { phone: p.phone });
    const nights = v.tasks.filter((t) => t.id === "nights").map((t) => t.got)[0];
    const good = v.day_nights === 1 && v.last.kauri > 0 && v.kauri === p.kauri + v.last.kauri && v.story.tide_embers === Math.max(v.last.embers, 0);
    bad += good ? 0 : 1;
    console.log("PAID " + (good ? "ok" : "WRONG") + " " + JSON.stringify({ nights_today: v.day_nights, this_week: nights, last: v.last, level: v.story.level, ring: v.story.ring }));
  }
  process.exit(bad ? 1 : 0);
}
(what === "go" ? go() : look()).catch((e) => { console.error("PEOPLE failed: " + e.message); process.exit(1); });
