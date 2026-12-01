// Server check-in vs. find_match race (found by Agent B): a check-in that read the record before find_match gave
// the server a new match token must not write the old record back over it. Storage here checks versions like Nakama.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
const noop = () => {};
sandbox.InitModule({ env: {}, node: "t" }, { info: noop, warn: noop, error: noop }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: noop, registerBeforeUpdateAccount: noop,
  registerBeforeDeleteAccount: noop, registerBeforeWriteStorageObjects: noop, registerBeforeDeleteStorageObjects: noop,
  registerBeforeAddFriends: noop, registerBeforeCreateGroup: noop, registerBeforeJoinGroup: noop,
  registerBeforeAddGroupUsers: noop, registerRtBefore: noop, registerBeforeAuthenticateGoogle: noop,
});

const store = {};
let ver = 0;
let interleave = null;          // runs once, right after the next read of a game server record
const key = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
const nk = {
  storageRead: (keys) => {
    const out = keys.filter((k) => store[key(k)]).map((k) => ({ collection: k.collection, key: k.key, userId: k.userId,
      version: store[key(k)].version, value: JSON.parse(JSON.stringify(store[key(k)].value)) }));
    if (interleave && keys.some((k) => k.collection === "game_servers")) { const f = interleave; interleave = null; f(); }
    return out;
  },
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store[key(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    for (const o of objs) store[key(o)] = { version: String(++ver), value: JSON.parse(JSON.stringify(o.value)) };
    return [];
  },
  storageList: (_u, collection) => ({ objects: Object.keys(store).filter((k) => k.startsWith(collection + "/"))
    .map((k) => ({ version: store[k].version, value: JSON.parse(JSON.stringify(store[k].value)) })) }),
};
const server = { env: {}, node: "t" };
const hb = (state) => JSON.parse(rpc.server_heartbeat(server, { info: noop, warn: noop }, nk,
  JSON.stringify({ id: "gs-1", host: "h", port: 7777, state: state, players: 0 })));

hb("idle");
// find_match hands out a token between the check-in's read and its write.
interleave = () => {
  const k = "game_servers/00000000-0000-0000-0000-000000000000/gs-1";
  const s = store[k].value;
  s.token = "fresh-token"; s.seed = 7; s.assigned = Date.now(); s.humansExpected = 2; s.reserved = 2;
  store[k] = { version: String(++ver), value: s };
};
const reply = hb("idle");
assert.strictEqual(reply.token, "fresh-token", "the check-in keeps the token find_match just gave out");
assert.strictEqual(store["game_servers/00000000-0000-0000-0000-000000000000/gs-1"].value.token, "fresh-token");
console.log("ok    a check-in never overwrites a match token handed out at the same moment");
console.log("HEARTBEAT RACE TESTS done (1)");
