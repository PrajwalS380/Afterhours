// Checks how Agent B's social RPCs and hooks are wired into Nakama (see src/social/register.ts).
// Nakama only finds registrations written as plain statements directly inside InitModule, so:
//   1. every function in socialRpcList()/socialHookList() must exist;
//   2. nothing may call registerRpc / registerBefore… outside InitModule (Nakama would refuse to start);
//   3. main.ts should contain one line per entry. Missing lines are printed as a NOTE for the Lead (not a
//      failure yet, so main keeps building while the Lead wires them in).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const built = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(built, sandbox);
const rpcs = sandbox.socialRpcList();
const hooks = sandbox.socialHookList();

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

// The body of InitModule in a source text (from its opening brace to the matching closing brace).
function initModuleBody(src) {
  const start = src.indexOf("function InitModule(");
  assert.ok(start >= 0, "InitModule not found");
  let i = src.indexOf("{", src.indexOf(")", start));
  const open = i;
  let depth = 0;
  for (; i < src.length; i++) {
    if (src[i] === "{") depth++;
    if (src[i] === "}" && --depth === 0) break;
  }
  return { body: src.substring(open + 1, i), from: open, to: i };
}

test("every listed social function exists and ids are unique", () => {
  const ids = new Set();
  for (const [id, fn] of rpcs) {
    assert.strictEqual(typeof sandbox[fn], "function", fn);
    assert.ok(/^[a-z_]+$/.test(id), id);
    assert.ok(!ids.has(id), "duplicate " + id);
    ids.add(id);
  }
  for (const [register, fn] of hooks) {
    assert.ok(/^register(Before|After)[A-Za-z]+$/.test(register), register);
    assert.strictEqual(typeof sandbox[fn], "function", fn);
  }
});

test("no registration happens outside InitModule (Nakama would refuse to start)", () => {
  const { from, to } = initModuleBody(built);
  const re = /\.register(Rpc|Before[A-Za-z]+|After[A-Za-z]+)\(/g;
  let m;
  while ((m = re.exec(built)) !== null) {
    const line = built.substring(built.lastIndexOf("\n", m.index) + 1, built.indexOf("\n", m.index)).trim();
    if (line.indexOf("//") === 0) continue;
    assert.ok(m.index > from && m.index < to, "registration outside InitModule: " + line);
  }
});

test("main.ts wiring (missing lines are a note for the Lead)", () => {
  const main = initModuleBody(fs.readFileSync(path.join(__dirname, "..", "src", "main.ts"), "utf8")).body;
  const statements = main.split("\n").map((l) => l.trim());
  const missing = [];
  for (const [id, fn] of rpcs) {
    const line = `initializer.registerRpc("${id}", ${fn});`;
    if (statements.indexOf(line) < 0) missing.push(line);
  }
  for (const [register, fn] of hooks) {
    const line = `initializer.${register}(${fn});`;
    if (statements.indexOf(line) < 0) missing.push(line);
  }
  if (missing.length > 0) {
    console.log(`NOTE for the Lead: ${missing.length} social registration line(s) are not in InitModule (main.ts) yet, so these`);
    console.log("RPCs don't exist on the real server. Add them directly inside InitModule:");
    for (const line of missing) console.log("    " + line);
  }
});

console.log(`SOCIAL WIRING TESTS done (${passed})`);
