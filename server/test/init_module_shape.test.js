// Nakama 3.42 finds each registered function by reading InitModule's source: it looks only at statements
// directly in InitModule's body or directly inside a try block. A registration inside an if-block (or any
// other block) is not found and the server refuses to start ("function key could not be extracted").
// The unit-test fakes don't run that lookup, so this test checks the shape of the compiled module instead.
const fs = require("fs");
const path = require("path");
const assert = require("assert");

const code = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const lines = code.split("\n");
const start = lines.findIndex((l) => /^function InitModule\(/.test(l));
assert.ok(start >= 0, "InitModule not found in build/index.js");

const stack = [];   // the line that opened each enclosing brace
let checked = 0;
const bad = [];
for (let i = start; i < lines.length; i++) {
  const line = lines[i];
  const text = line.replace(/\/\/.*$/, "").replace(/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|`(?:[^`\\]|\\.)*`/g, '""');
  if (/^\s*initializer\.register\w*\(/.test(line)) {
    checked++;
    const opener = stack[stack.length - 1] || "";
    const ok = /^function InitModule\(/.test(opener) || /^\s*try\s*\{\s*$/.test(opener);
    if (!ok) { bad.push((i + 1) + ": " + line.trim().slice(0, 90) + "   (inside: " + opener.trim().slice(0, 60) + ")"); }
  }
  for (const ch of text) {
    if (ch === "{") { stack.push(line); }
    else if (ch === "}") { stack.pop(); }
  }
  if (i > start && stack.length === 0) { break; }   // end of InitModule
}

assert.ok(checked > 50, "expected many registrations in InitModule, found " + checked);
assert.deepStrictEqual(bad, [], "registrations Nakama cannot find (move them out of the block, or into a try):\n" + bad.join("\n"));
console.log("init module shape: " + checked + " registrations, all visible to Nakama");
