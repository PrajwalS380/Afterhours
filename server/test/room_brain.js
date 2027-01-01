// The brain of one room for tools/ci/kv_room_net.sh: real server code, a pretend store. Three friends make a room, somebody
// starts it as soon as a game server checks in. Usage: node room_brain.js <port> <file for the tickets>. MODE, RULES, LEVEL.
const http = require("http");
const fs = require("fs");
const { sandbox, rpc, store, nk, logger, u, call } = require("./rooms_kv_desk.js");
const ENV = { GAME_SERVER_TOKEN: process.env.GAME_SERVER_TOKEN, MATCH_HUMANS: "2" };
const [port, out] = [Number(process.argv[2]), process.argv[3]];
const now = () => { sandbox.__now = Date.now(); };
now();
sandbox.roomGiveKey(nk, u(1), "master", "ci-1");
const code = call("room_create", u(1)).room.code;
call("room_use_key", u(1), { kind: "master", order: "order-0001" });
call("room_set", u(1), { mode: process.env.MODE, level: Number(process.env.LEVEL) });
if (process.env.TEAM_SIZE) call("room_set", u(1), { team_size: Number(process.env.TEAM_SIZE) });
call("room_set", u(1), { rules: JSON.parse(process.env.RULES) });
for (const i of [2, 3]) call("room_join", u(i), { code });
let begun = false;
const seen = {};
http.createServer((q, a) => {
  let body = "";
  q.on("data", (d) => { body += d; });
  q.on("end", () => {
    now();
    const name = q.url.split("?")[0].split("/").pop();
    seen[name] = (seen[name] || 0) + 1;
    try {
      if (!q.url.includes("http_key=" + process.env.NAKAMA_HTTP_KEY)) throw Error("wrong key");
      if (name === "test_voices") {            // what a moderator would find, for kv_voice_net.sh
        const of = (c) => Object.values(store).filter((o) => o.collection === c).map((o) => o.value);
        a.writeHead(200);
        a.end(JSON.stringify({ reports: of("reports"), parts: of("voice_evidence").sort((x, y) => x.part - y.part).map((v) => v.data),
          mutes: Object.values(store).filter((o) => o.collection === "safety" && o.key === "mutes").map((o) => [o.userId, o.value.ids]) }));
        return;
      }
      const say = () => rpc[name]({ env: ENV, node: "t" }, logger, nk, body);
      let r = say();
      if (name === "server_heartbeat" && !begun) {
        for (const i of [1, 2, 3]) call("room_get", u(i));
        call("room_start", u(1));
        begun = true;
        const mine = [1, 2, 3].map((i) => call("room_get", u(i)).room.match);
        fs.writeFileSync(out, JSON.stringify({ token: mine[0].token, tickets: [1, 2, 3].map((i) => sandbox.matchTicket({ env: ENV }, nk, u(i), mine[0].token)) }));
        r = say();
      }
      if (name === "server_heartbeat") {
        const s = JSON.parse(body).state;
        if (s !== seen.state) console.log("BRAIN server is", seen.state = s);
      }
      a.writeHead(200, { "Content-Type": "application/json" });
      a.end(r);
    } catch (e) {
      console.log("BRAIN no:", name, e.message);
      a.writeHead(400, { "Content-Type": "application/json" });
      a.end(JSON.stringify({ message: e.message }));
    }
  });
}).listen(port, "127.0.0.1");
