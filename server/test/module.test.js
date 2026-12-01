// Loads the compiled module the way Nakama does (one script, global functions) with fake Nakama objects.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const code = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(code, sandbox);

const logs = [];
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const registered = { rpc: {}, beforeDevice: null };
const initializer = {
  registerRpc: (id, fn) => { registered.rpc[id] = fn; },
  registerBeforeAuthenticateDevice: (fn) => { registered.beforeDevice = fn; },
};
const env = { AH_ALLOW_DEVICE_AUTH: "true", GAME_SERVER_PUBLIC_HOST: "dev.example", GAME_SERVER_PORT: "7777", GAME_SERVER_TOKEN: "t0k" };
const ctx = (extra) => Object.assign({ env: env, node: "test" }, extra || {});

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("InitModule is a global function", () => assert.strictEqual(typeof sandbox.InitModule, "function"));
sandbox.InitModule(ctx(), logger, {}, initializer);
test("registers healthcheck and dev_game_server", () => {
  assert.ok(registered.rpc.healthcheck && registered.rpc.dev_game_server && registered.beforeDevice);
});
test("healthcheck reports ok", () => {
  assert.strictEqual(JSON.parse(registered.rpc.healthcheck(ctx(), logger, {}, "")).ok, true);
});
test("dev_game_server requires sign-in", () => {
  assert.throws(() => registered.rpc.dev_game_server(ctx(), logger, {}, ""));
});
test("dev_game_server returns host/port/token", () => {
  const r = JSON.parse(registered.rpc.dev_game_server(ctx({ userId: "u1" }), logger, {}, ""));
  assert.deepStrictEqual(r, { host: "dev.example", port: 7777, token: "t0k" });
});
test("device sign-in allowed when AH_ALLOW_DEVICE_AUTH=true", () => {
  const data = { account: { id: "abc" } };
  assert.strictEqual(registered.beforeDevice(ctx(), logger, {}, data), data);
});
test("device sign-in rejected otherwise (D-27)", () => {
  assert.throws(() => registered.beforeDevice({ env: {}, node: "t" }, logger, {}, {}));
});
console.log(`MODULE TESTS: ${passed} passed`);
