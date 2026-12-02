// "I feel unsafe" and help info (Agent B task B-36, 18+ safety). Decision D-146.
//
//   i_feel_unsafe {with?, context?: "chat" | "date" | "call" | "card", note?} → {ok, ended, blocked, reported, help}
//   help_info                                                                  → {help}
//
// One step, no questions asked: with `with` set, the server at once
//   1. ends any date and call with that person (and forgets their dates, like a block does),
//   2. blocks them (which also removes the connection, B-2),
//   3. files an URGENT report for moderators (category "unsafe"), and
//   4. returns help info.
// Without `with` it only returns help info. Help info is Indian helplines (emergency 112, women's helpline 181,
// cyber crime 1930 / cybercrime.gov.in), kept in remote config `help_lines` so it can be corrected without a release.
// The other person is never told (a block and a report are silent).

const HELP_DEFAULT: { [key: string]: string }[] = [
  { name: "Emergency (police, ambulance, fire)", number: "112" },
  { name: "Women's helpline", number: "181" },
  { name: "Cyber crime helpline", number: "1930", web: "https://cybercrime.gov.in" },
];

function socHelpLines(nk: nkruntime.Nakama): { [key: string]: string }[] {
  const raw = socTuning(nk).help_lines;
  if (!socIsArray(raw)) {
    return HELP_DEFAULT;
  }
  const out: { [key: string]: string }[] = [];
  for (let i = 0; i < raw.length && out.length < 10; i++) {
    const h = raw[i];
    const number = String(h && h.number || "").replace(/[^0-9+]/g, "");
    if (!h || number.length < 3 || number.length > 15 || String(h.name || "").length < 2) {
      continue;
    }
    const line: { [key: string]: string } = { name: String(h.name).substring(0, 60), number: number };
    if (/^https:\/\/[a-z0-9.\-\/]+$/i.test(String(h.web || ""))) {
      line.web = String(h.web);
    }
    out.push(line);
  }
  return out.length > 0 ? out : HELP_DEFAULT;
}

function rpcHelpInfo(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  return JSON.stringify({ help: socHelpLines(nk) });
}

function rpcIFeelUnsafe(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);                      // no account gate, no ban check: this must always work
  const req = parseJson(payload);
  const other = socUserIdFrom(req, "with");
  const out: { [key: string]: any } = { ok: true, ended: false, blocked: false, reported: false, help: socHelpLines(nk) };
  if (other === "" || other === me) {
    return JSON.stringify(out);
  }
  const context = ["chat", "date", "call", "card"].indexOf(String(req.context)) >= 0 ? String(req.context) : "other";
  const now = socNow();
  // 1. End any date and call with them.
  try {
    // The live date room (B-35) lives inside the date, so forgetting the date ends it.
    socCallEndBetween(nk, me, other);             // B-34: a live call ends at once
    socDatesForget(nk, me, other);
    out.ended = true;
  } catch (e) {
    // keep going: blocking and reporting matter more
  }
  // 2. Block (also mutes, removes the connection and waiting requests, like block_player).
  editList(nk, me, "blocks", other, true);
  editList(nk, me, "mutes", other, true);
  socOnBlock(nk, me, other);
  out.blocked = true;
  // 3. An urgent report for moderators (one per person per hour, so a panicked double tap doesn't file twice).
  const recent = socRead(nk, me, "unsafe_reports");
  const last = Number((recent.at || {})[other] || 0);
  if (now - last > 60 * 60 * 1000) {
    const id = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: id, reporter: me, target: other, category: "unsafe", priority: "urgent", matchId: "",
      note: ("I feel unsafe (from " + context + ") " + String(req.note || "")).substring(0, 500), createdAt: now, status: "open",
    } }]);
    socUpdate(nk, [{ userId: me, key: "unsafe_reports", edit: function (v) {
      v.at = v.at && typeof v.at === "object" ? v.at : {};
      v.at[other] = now;
    } }]);
    logger.warn("URGENT report %s (unsafe) — review within the fast-path time limit", id);
  }
  out.reported = true;
  return JSON.stringify(out);
}
