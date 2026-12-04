// ECO-006 AC2 (D-1070): every store item has an Approved row in docs/ops/store-item-review.md, and no Rejected item
// is in the catalog. New items can't ship without the written review.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8") + "\nthis.__catalog = CATALOG; this.__pass = PASS_ITEMS;", sandbox);
const doc = fs.readFileSync(path.join(__dirname, "..", "..", "docs", "ops", "store-item-review.md"), "utf8");
const rows = {};
for (const line of doc.split("\n")) {
  const cells = line.split("|").map((c) => c.trim());
  if (cells.length >= 7 && /^[a-z0-9_]+$/.test(cells[1])) {
    rows[cells[1]] = cells[5];
  }
}
let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("every Night Pass item passed the written review too (PRG-005)", () => {
  for (const id in sandbox.__pass) {
    assert.strictEqual(rows[id], "Approved", id + " needs an Approved row in docs/ops/store-item-review.md");
  }
});

test("every catalog item passed the written review", () => {
  for (const item of sandbox.__catalog) {
    assert.strictEqual(rows[item.id], "Approved", item.id + " needs an Approved row in docs/ops/store-item-review.md");
  }
});

test("no rejected item is in the catalog", () => {
  const ids = sandbox.__catalog.map((i) => i.id);
  for (const id in rows) {
    if (rows[id] === "Rejected") {
      assert.ok(ids.indexOf(id) < 0, id + " was rejected but is in the catalog");
    }
  }
  assert.ok(Object.values(rows).some((r) => r === "Rejected"), "the log keeps rejected items (reviewed vs rejected)");
});

console.log("STORE REVIEW TESTS done (" + passed + ")");
