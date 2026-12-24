// Runs every test/*.test.js file (new test files are picked up automatically), one for each processor at a time.
// Files that measure how fast something is run alone afterwards, so that nothing disturbs them.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFile } = require("child_process");

const files = fs.readdirSync(__dirname).filter((f) => f.endsWith(".test.js")).sort();
const measures = (f) => /hrtime|performance\.now|Date\.now\(\) -/.test(fs.readFileSync(path.join(__dirname, f), "utf8"));
const failed = [];
let done = 0;

function run(f) {
  return new Promise((resolve) => {
    execFile(process.execPath, [path.join(__dirname, f)], { maxBuffer: 256 * 1024 * 1024 }, (err, out, errors) => {
      console.log(`--- ${f}\n${out}${errors}`);
      done += 1;
      if (err) {
        failed.push(f);
        console.error(`FAILED ${f}: ${err.signal || "exit " + err.code}`);
      }
      resolve();
    });
  });
}

async function lane(queue) {
  while (queue.length) await run(queue.shift());
}

(async () => {
  const together = files.filter((f) => !measures(f));
  const lanes = Math.max(2, Math.min(os.cpus().length, 8));
  await Promise.all(Array.from({ length: lanes }, () => lane(together)));
  await lane(files.filter(measures));
  if (failed.length || done !== files.length || files.length === 0) {
    console.error(`SERVER TESTS FAILED: ${failed.join(", ") || "not all files ran"} (${done} of ${files.length} files ran)`);
    process.exit(1);
  }
  console.log(`ALL SERVER TESTS PASSED (${files.length} files)`);
})();
