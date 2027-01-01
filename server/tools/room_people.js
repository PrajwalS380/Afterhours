// For tools/ci/kv_room_real.sh: three friends of a real Nakama and their room (LB-5).
//   node room_people.js before <url> <file> <sql command>   make a room, the host's line breaks for 32 s, a code from a year ago, start
//   node room_people.js during <url> <file> <sql command>   the clock of the room is put ten minutes on while they play
//   node room_people.js after <url> <file>                  everybody is back in the same room, and it starts once more
// <sql command>: a program that takes SQL as its last argument, e.g. "docker exec pg psql -U nakama -d nakama -Atc"
const fs = require("fs");
const assert = require("assert");
const { execFileSync } = require("child_process");
const KEY = "ahdev-5ed1e343e57ece3c622e1c7f";        // in every APK, not secret
const [what, url, file, sql] = process.argv.slice(2);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const say = (words) => console.log("ROOM PEOPLE " + words);
const db = (q) => execFileSync(sql.split(" ")[0], sql.split(" ").slice(1).concat([q]), { encoding: "utf8" }).trim();
async function rpc(token, id, body) {
  const r = await fetch(url + "/v2/rpc/" + id, { method: "POST", headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" }, body: JSON.stringify(JSON.stringify(body || {})) });
  const j = await r.json();
  if (r.status !== 200) throw new Error(id + ": " + j.message);
  return JSON.parse(j.payload);
}
async function person(i) {
  const id = "room-" + Date.now() + "-" + i + "-" + Math.random().toString(36).slice(2);
  const s = await (await fetch(url + "/v2/account/authenticate/device?create=true", { method: "POST", headers: { Authorization: "Basic " + Buffer.from(KEY + ":").toString("base64"), "Content-Type": "application/json" }, body: JSON.stringify({ id }) })).json();
  const gate = await rpc(s.token, "account_status");
  await rpc(s.token, "age_confirm", { dob: "1995-05-05" });
  await rpc(s.token, "consent_set", { ...gate.versions, analytics: false, marketing: false });
  return s.token;
}
const room = async (t) => (await rpc(t, "room_get")).room;
// A JSON time in the room's row, moved back by so much.
const back = (id, ms) => db(`UPDATE storage SET value = regexp_replace(regexp_replace(value::text, '"seen": ?[0-9]+', '"seen": ${Date.now() - ms}', 'g'), '"joined": ?[0-9]+', '"joined": ${Date.now() - ms}', 'g')::jsonb WHERE collection = 'rooms' AND key = 'r_${id}'`);

async function before() {
  const [a, b, c, d] = await Promise.all([0, 1, 2, 3].map(person));
  const old = (await rpc(d, "room_create")).room;
  back(old.id, 365 * 86400000);
  await assert.rejects(rpc(c, "room_join", { code: old.code }), /No room with that code/);
  assert.strictEqual(db(`SELECT count(*) FROM storage WHERE collection = 'rooms' AND key IN ('r_${old.id}', 'c_${old.code}')`), "0");
  assert.strictEqual(await room(d), null);
  say("ok   a code from a year ago opens nothing, and its room is cleared away");
  const made = (await rpc(a, "room_create")).room;
  await rpc(a, "room_set", { mode: process.env.MODE || "kv_deathmatch" });
  await rpc(a, "room_set", { rules: { length: 0.5 }, dress: { who: "meera", wear: ["oilskin"] } });
  await Promise.all([b, c].map((t) => rpc(t, "room_join", { code: made.code })));
  assert.strictEqual((await room(c)).members[0].dress.who, "meera");
  let led = [];
  for (let s = 0; s <= 34; s += 2) {            // the host is in a tunnel, the other two go on asking
    const [x, y] = await Promise.all([b, c].map(room));
    led.push([x, y].map((r) => r.mine));
    await wait(2000);
  }
  const first = led.findIndex((l) => l[0] || l[1]) * 2;
  assert.ok(first >= 28 && first <= 34, "after 30 s, it was " + first);
  assert.deepStrictEqual(led[led.length - 1], [true, false], "who has been there longest, and only them");
  say("ok   the host's line broke: after " + first + " s the one who was there longest leads");
  assert.strictEqual((await room(a)).mine, true);
  assert.strictEqual((await room(b)).mine, false);
  say("ok   the host is back and leads again");
  let way = null;
  for (let t = 0; !way; t++) {
    try { way = (await rpc(a, "room_start")).room.match; } catch (e) { if (t > 60) throw e; await wait(500); for (const x of [b, c]) await room(x); }
  }
  const again = (await rpc(a, "room_start")).room.match;
  assert.strictEqual(again.token, way.token, "tapped twice");
  const ways = [way].concat((await Promise.all([b, c].map(room))).map((r) => r.match));
  assert.ok(ways.every((w) => w.token === way.token));
  fs.writeFileSync(file, JSON.stringify({ id: made.id, code: made.code, people: [a, b, c].map((token, i) => ({ token, way: ways[i] })) }));
  say("ok   started, tapped twice, one game server");
}

async function during() {
  const f = JSON.parse(fs.readFileSync(file));
  back(f.id, 600000);
  const r = await room(f.people[2].token);
  assert.ok(r && r.match && r.match.token === f.people[2].way.token);
  assert.strictEqual(r.mine, false);
  say("ok   ten minutes into the match: the room lives, and who closed the game finds the way back in");
}

async function after() {
  const f = JSON.parse(fs.readFileSync(file));
  const at = await Promise.all(f.people.map((p) => room(p.token)));
  assert.ok(at.every((r) => r && r.id === f.id && r.code === f.code && r.members.length === 3 && r.match === null));
  assert.deepStrictEqual((await Promise.all(f.people.map((p) => room(p.token)))).map((r) => r.mine), [true, false, false]);
  say("ok   after the table all three are in the same room, with the same code and the same host");
  let m = null;
  for (let t = 0; !m; t++) {
    try { m = (await rpc(f.people[0].token, "room_start")).room.match; } catch (e) { if (t > 120) throw e; await wait(500); for (const p of f.people) await room(p.token); }
  }
  assert.notStrictEqual(m.token, f.people[0].way.token);
  say("ok   once more: a fresh match");
}
({ before, during, after })[what]().catch((e) => { console.error("ROOM PEOPLE failed: " + e.message); process.exit(1); });
