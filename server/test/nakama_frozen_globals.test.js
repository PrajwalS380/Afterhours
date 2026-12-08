// Nakama freezes every object that exists when the module has loaded (its JS runtime reuses the loaded module for
// every call). Code that writes into a module-level object at call time works in plain Node but throws
// "object is not extensible" on the real server. That broke building every mystery case (found by the L-5 stack test).
// This test loads the module like the other tests, then freezes every top-level object the way Nakama does and runs
// the paths that build cases.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const src = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(src, sandbox);
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, new Proxy({}, { get: () => () => {} }));

// Every top-level `const`/`let`/`var` holding an object: frozen, deeply, like Nakama.
const names = Array.from(new Set(Array.from(src.matchAll(/^(?:const|let|var) ([A-Za-z_$][\w$]*)/gm), (m) => m[1])));
vm.runInContext(`(function () {
  "use strict";
  const seen = new Set();
  const deep = (o) => {
    if (o === null || (typeof o !== "object" && typeof o !== "function") || seen.has(o)) return;
    seen.add(o);
    for (const k of Object.getOwnPropertyNames(o)) {
      const d = Object.getOwnPropertyDescriptor(o, k);
      if (d && "value" in d) deep(d.value);
    }
    if (typeof o === "object") Object.freeze(o);
  };
  for (const n of ${JSON.stringify(names)}) {
    let v;
    try { v = eval(n); } catch (e) { continue; }
    if (v !== null && typeof v === "object") deep(v);
  }
})();`, sandbox);

let n = 0;
for (const templateId of ["pier4_breakin", "stopped_clock"]) {   // the Clue Hunt templates (matchmaking.ts)
  for (let seed = 1; seed <= 3; seed++) {
    const out = vm.runInContext(`(function () {
      const t = mysTemplateById(${JSON.stringify(templateId)});
      const built = mysBuildCase(${JSON.stringify(templateId)}, ${seed});
      return { ok: !!t && built.ok, safe: !!t && built.ok && mysTextSafe(t, built.case) };
    })()`, sandbox);
    assert.ok(out.ok, templateId + " builds");
    assert.ok(out.safe, templateId + " passes the text check with frozen module objects");
    n++;
  }
}
console.log(`ok - ${n} cases built after Nakama-style freezing of module objects`);
