// Text safety (SAF-004/005/006): runs the compiled module like Nakama does and checks real-world tricks,
// plus ordinary messages that must stay untouched (false positives annoy people and hide real talk).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const check = (text, filter, shield) => JSON.parse(JSON.stringify(sandbox.safetyCheck(text, { shieldContacts: shield !== false, filter: filter || "standard" })));
const HIDDEN = "[contact info hidden]";

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
function hides(text) { const r = check(text); assert.ok(r.contactHidden && r.text.indexOf(HIDDEN) >= 0, "should hide: " + text + " → " + r.text); }
function keeps(text) { const r = check(text); assert.strictEqual(r.text, text, "should keep: " + text + " → " + r.text); assert.ok(!r.contactHidden); }

// ---- SAF-005 contact shield
test("phone numbers in many disguises are hidden", () => {
  ["call me 9876543210", "+91 98765 43210", "98-765-432-10", "9 8 7 6 5 4 3 2 1 0", "(987) 654.3210",
    "nine eight seven six five four three two one zero", "nau aath saat chhe paanch chaar teen do",
    "my no is 98765 four three two one zero", "९८७६५४३२१०"].forEach(hides);
});
test("digit runs glued to letters are hidden", () => {
  ["call9876543210", "9876543210pls", "no.9876543210"].forEach(hides);
  keeps("gg 1v1 me");
});
test("emails, also written out, are hidden", () => {
  ["mail me at rahul.k@gmail.com", "rahul (at) gmail (dot) com", "priya at yahoo dot co dot in"].forEach(hides);
});
test("UPI ids and links are hidden", () => {
  ["pay to rahul99@okaxis", "send on 9876543210@ybl", "join t.me/xyzgroup", "see www.example.com/me", "wa.me/919876543210"].forEach(hides);
});
test("social handles are hidden when they look like handles", () => {
  ["my insta is rahul_99", "insta: priya.k", "snap id coolguy", "add me on telegram @abcd", "ig - night.owl", "dm @rahul_k"].forEach(hides);
});
test("ordinary messages stay exactly as written", () => {
  ["telegram is slow today", "good game, 2 kills and 1 revive", "meet at the docks at 3:45", "I scored 1250 points",
    "my insta account got hacked lol", "do you want to queue again?", "one more match?", "we were at 120 hp"].forEach(keeps);
});
test("shield can be off (Trust Level 5 and above)", () => {
  assert.strictEqual(check("9876543210", "standard", false).text, "9876543210");
});

// ---- SAF-006 scam signals
test("money and UPI requests are flagged", () => {
  assert.deepStrictEqual(check("bhai urgent hai, 500 rs bhej do gpay pe").scam.sort(), ["money", "upi"]);
  assert.ok(check("can you send me money for recharge please").scam.indexOf("money") >= 0);
  assert.ok(check("need a loan, will return tomorrow").scam.indexOf("loan") >= 0);
  assert.ok(check("join my investment plan, double your money in a week").scam.indexOf("crypto") >= 0);
  assert.ok(check("please send ₹2000 emergency").scam.indexOf("money") >= 0);
});
test("money talk without an ask is not a scam", () => {
  assert.deepStrictEqual(check("I lost so much money in that card game lol").scam, []);
  assert.deepStrictEqual(check("paytm is down again").scam, []);
});
test("scams are queued for review", () => assert.ok(check("send 500 rs on paytm plz").review.indexOf("scam") >= 0));

// ---- SAF-004 filter
test("slurs masked at standard, with tricks", () => {
  const r = check("you are a b1tch and a chutiyaaa", "standard");
  assert.ok(r.text.indexOf("b1tch") < 0 && r.text.indexOf("chutiyaaa") < 0, r.text);
  assert.ok(r.masked.indexOf("slur") >= 0);
});
test("1 read as l too", () => {
  const r = check("you s1ut", "standard");
  assert.ok(r.text.indexOf("s1ut") < 0, r.text);
});
test("spelled-out words are caught", () => {
  const r = check("f u c k off", "strict");
  assert.ok(r.text.indexOf("f u c k") < 0, r.text);
  assert.ok(r.masked.indexOf("profanity") >= 0);
});
test("profanity only masked at strict; off masks nothing", () => {
  assert.strictEqual(check("this is shit", "standard").text, "this is shit");
  assert.notStrictEqual(check("this is shit", "strict").text, "this is shit");
  assert.strictEqual(check("you bitch", "off").text, "you bitch");
});
test("threats and sexual harassment always go to review", () => {
  assert.ok(check("i will kill you", "off").review.indexOf("threat") >= 0);
  assert.ok(check("send nudes", "off").review.indexOf("sexual") >= 0);
});
test("underage hints go to review (SAF-013)", () => {
  assert.ok(check("lol im 16 actually", "off").review.indexOf("underage") >= 0);
});
test("clean words that contain bad ones are not touched", () => {
  ["skill shot", "class act", "assistant manager", "scunthorpe", "dickens novel"].forEach((t) => assert.strictEqual(check(t, "strict").text, t));
});
test("shooter talk is not a threat", () => {
  ["nice kill!", "2 kills, 1 death", "I'll shoot first", "kill feed is broken"].forEach((t) => {
    const r = check(t, "strict");
    assert.strictEqual(r.text, t);
    assert.deepStrictEqual(r.review, [], t);
  });
});
test("long input is capped", () => assert.ok(check("a".repeat(5000)).text.length <= 2000));

console.log(`SAFETY TESTS done (${passed})`);
