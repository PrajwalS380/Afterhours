// A bad line between phones and a game server (LB-4): UDP goes through here, late, out of step and with holes.
//   node kv_bad_line.js <listen port> <server port> [delay ms one way] [jitter ms] [loss 0..1]
// Everything suffers, the handshake and the sure messages too.
const dgram = require("dgram");
const [listen, to, delay = 75, jitter = 30, loss = 0.03] = process.argv.slice(2).map(Number);
const front = dgram.createSocket("udp4");
const back = new Map();
let passed = 0, dropped = 0;
function late(send) {
  if (Math.random() < loss) { dropped++; return; }
  passed++;
  setTimeout(send, Math.max(0, delay + (Math.random() * 2 - 1) * jitter));
}
front.on("message", function (data, from) {
  const key = from.address + ":" + from.port;
  let s = back.get(key);
  if (!s) {
    s = dgram.createSocket("udp4");
    s.on("message", function (d) { late(function () { front.send(d, from.port, from.address); }); });
    s.on("error", function () {});
    back.set(key, s);
  }
  late(function () { s.send(data, to, "127.0.0.1"); });
});
front.bind(listen, "127.0.0.1", function () { console.log("BAD LINE " + listen + " -> " + to + ": " + delay + " ms +- " + jitter + ", " + loss * 100 + "% lost"); });
process.on("SIGTERM", function () { console.log("BAD LINE passed " + passed + ", lost " + dropped); process.exit(0); });
