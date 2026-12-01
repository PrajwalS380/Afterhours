// Runs every test/*.test.js file (new test files are picked up automatically).
const fs = require("fs");
const path = require("path");
const { execFileSync } = require("child_process");
const files = fs.readdirSync(__dirname).filter((f) => f.endsWith(".test.js")).sort();
for (const f of files) {
  console.log(`--- ${f}`);
  execFileSync(process.execPath, [path.join(__dirname, f)], { stdio: "inherit" });
}
console.log(`ALL SERVER TESTS PASSED (${files.length} files)`);
