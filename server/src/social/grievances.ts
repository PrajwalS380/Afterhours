// Grievance tracking (Agent B task B-23, SAF-012, Indian IT Rules 2021). Decision D-133. Timelines: verify with counsel.
//
// Players:
//   grievance_submit {category, text, about_user?, about_ref?} → {ref, category, status, created_at, ack_at, due_at}
//   grievance_list                                              → {grievances: [{ref, category, status, created_at,
//                                                                  ack_at, due_at, reply, closed_at}]}
// Admins (the grievance officer; AH_ADMIN_IDS or the admin list, B-10/D-127):
//   mod_grievances_list {status?: "open" | "closed"}           → {grievances: [... + by, text, about_user, about_ref,
//                                                                  overdue]}  open ones: earliest deadline first
//   mod_grievance_update {ref, status: "in_review" | "resolved" | "rejected", reply?, note?} → {ok}
//
// Rules (D-133, recommended defaults):
//   • Every complaint gets a reference number (AHG-<year>-<6 digits>) and is acknowledged at once (automatic
//     acknowledgement with the reference = within 24 hours).
//   • Deadlines by category: 24 hours for intimate images shared without consent, impersonation and child safety;
//     72 hours for other unlawful content; 15 days for everything else (account actions, privacy/data, payments,
//     other). Overdue complaints are flagged for admins.
//   • Signing in is enough: a restricted or gated account can still complain. 5 complaints a day per player.
//   • The text is kept as written (it's a legal record) and only the player and admins can read it. Every admin
//     change goes to the audit log (B-11). The player gets a "grievance_update" notification with the status only.
//   • Deleting an account keeps the complaint record (the law may require it) but removes the link to the player.

const GRIEVANCES = "grievances";
const GRIEVANCE_HOUR = 60 * 60 * 1000;
const GRIEVANCE_DUE: { [category: string]: number } = {
  intimate_imagery: 24 * GRIEVANCE_HOUR,      // IT Rules 3(2)(b)
  impersonation: 24 * GRIEVANCE_HOUR,         // IT Rules 3(2)(b)
  child_safety: 24 * GRIEVANCE_HOUR,
  unlawful_content: 72 * GRIEVANCE_HOUR,      // IT Rules 3(1)(b) content, 2022 amendment
  account_action: 15 * 24 * GRIEVANCE_HOUR,   // a moderation decision about my account
  privacy_data: 15 * 24 * GRIEVANCE_HOUR,     // DPDP Act rights: access, correction, erasure, consent
  payments: 15 * 24 * GRIEVANCE_HOUR,
  other: 15 * 24 * GRIEVANCE_HOUR,
};
const GRIEVANCE_STATUSES = ["in_review", "resolved", "rejected"];
const GRIEVANCE_PER_DAY = 5;
const GRIEVANCE_OPEN_MAX = 5000;

function socGrievanceRead(nk: nkruntime.Nakama, ref: string): { [key: string]: any } | null {
  if (!/^AHG-\d{4}-\d{6}$/.test(ref)) {
    return null;
  }
  const found = nk.storageRead([{ collection: GRIEVANCES, key: ref, userId: SYSTEM_USER }]);
  return found.length > 0 ? socPlain(found[0].value) : null;
}

function socGrievanceView(g: { [key: string]: any }): { [key: string]: any } {
  return { ref: g.ref, category: g.category, status: g.status, created_at: g.created_at, ack_at: g.ack_at, due_at: g.due_at,
    reply: g.reply || "", closed_at: Number(g.closed_at || 0) };
}

function rpcGrievanceSubmit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);                   // signing in is enough (no account gate, no ban check)
  const req = parseJson(payload);
  const category = String(req.category || "");
  if (GRIEVANCE_DUE[category] === undefined) {
    throw socError("Pick what your complaint is about.", 3);
  }
  const text = String(req.text || "").replace(/^\s+|\s+$/g, "");
  if (text.length < 10 || text.length > 2000) {
    throw socError("Describe the problem in 10 to 2,000 characters.", 3);
  }
  const about = socUserIdFrom(req, "about_user");
  const aboutRef = String(req.about_ref || "").substring(0, 64).replace(/[^A-Za-z0-9_\-]/g, "");
  socRateLimit(nk, me, "grievance", GRIEVANCE_PER_DAY, SOC_DAY_MS, "You've sent 5 complaints today. We'll answer those first.");
  const now = socNow();
  const year = new Date(now).getUTCFullYear();
  let ref = "";
  socUpdate(nk, [{ collection: GRIEVANCES, userId: SYSTEM_USER, key: "counter", edit: function (v) {
    const n = v.year === year ? Number(v.n || 0) + 1 : 1;
    v.year = year;
    v.n = n;
    ref = "AHG-" + year + "-" + ("000000" + n).slice(-6);
  } }]);
  const g = { ref: ref, by: me, category: category, text: text, about_user: about, about_ref: aboutRef, status: "acknowledged",
    created_at: now, ack_at: now, due_at: now + GRIEVANCE_DUE[category], history: [{ at: now, status: "acknowledged", by: "system" }] };
  nk.storageWrite([{ collection: GRIEVANCES, key: ref, userId: SYSTEM_USER, value: g, version: "*", permissionRead: 0, permissionWrite: 0 }]);
  socUpdate(nk, [
    { userId: me, key: "grievances", edit: function (v) { v.refs = (socIsArray(v.refs) ? v.refs : []).concat([ref]).slice(-200); } },
    { collection: GRIEVANCES, userId: SYSTEM_USER, key: "open", edit: function (v) {
      v.items = socItems(v).concat([{ ref: ref, due_at: g.due_at }]).slice(-GRIEVANCE_OPEN_MAX);
    } },
  ]);
  logger.info("grievance %s received (%s)", ref, category);   // no player id or text in logs
  return JSON.stringify(socGrievanceView(g));
}

function rpcGrievanceList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  const refs: string[] = (socRead(nk, me, "grievances").refs || []).slice(-50);
  const found = refs.length > 0 ? nk.storageRead(refs.map(function (r) { return { collection: GRIEVANCES, key: r, userId: SYSTEM_USER }; })) : [];
  const list = found.map(function (o) { return socPlain(o.value); }).filter(function (g: any) { return g.by === me; })
    .sort(function (a: any, b: any) { return Number(b.created_at) - Number(a.created_at); });
  return JSON.stringify({ grievances: list.map(socGrievanceView) });
}

function rpcModGrievancesList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const want = String(parseJson(payload).status || "open");
  const now = socNow();
  const f = nk.storageRead([{ collection: GRIEVANCES, key: want === "closed" ? "closed" : "open", userId: SYSTEM_USER }]);
  const index = f.length > 0 ? socItems(socPlain(f[0].value)) : [];
  const refs = index.slice(-200).map(function (it: any) { return String(it.ref); });
  const found = refs.length > 0 ? nk.storageRead(refs.map(function (r) { return { collection: GRIEVANCES, key: r, userId: SYSTEM_USER }; })) : [];
  const list = found.map(function (o) {
    const g = socPlain(o.value);
    const out = socGrievanceView(g);
    out.by = g.by;
    out.text = g.text;
    out.about_user = g.about_user || "";
    out.about_ref = g.about_ref || "";
    out.overdue = g.closed_at ? false : now > Number(g.due_at);
    return out;
  });
  list.sort(function (a: any, b: any) {
    return want === "closed" ? Number(b.closed_at) - Number(a.closed_at) : Number(a.due_at) - Number(b.due_at);
  });
  return JSON.stringify({ grievances: list, overdue: list.filter(function (g: any) { return g.overdue; }).length });
}

function rpcModGrievanceUpdate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const ref = String(req.ref || "");
  const status = String(req.status || "");
  if (GRIEVANCE_STATUSES.indexOf(status) < 0) {
    throw socError("Status must be in_review, resolved or rejected.", 3);
  }
  const reply = String(req.reply || "").substring(0, 2000);
  const note = String(req.note || "").substring(0, 2000);
  if ((status === "resolved" || status === "rejected") && reply.replace(/\s/g, "") === "") {
    throw socError("Write a reply to the player when closing a complaint.", 3);
  }
  const g = socGrievanceRead(nk, ref);
  if (!g) {
    throw socError("No such complaint.", 5);
  }
  if (g.closed_at) {
    throw socError("This complaint is already closed.", 3);
  }
  const now = socNow();
  const closing = status === "resolved" || status === "rejected";
  socUpdate(nk, [{ collection: GRIEVANCES, userId: SYSTEM_USER, key: ref, edit: function (v) {
    v.status = status;
    if (reply !== "") {
      v.reply = reply;
    }
    if (closing) {
      v.closed_at = now;
    }
    v.history = (socIsArray(v.history) ? v.history : []).concat([{ at: now, status: status, by: admin, note: note }]).slice(-50);
  } }]);
  if (closing) {
    socUpdate(nk, [
      { collection: GRIEVANCES, userId: SYSTEM_USER, key: "open", edit: function (v) {
        v.items = socItems(v).filter(function (it: any) { return it.ref !== ref; });
      } },
      { collection: GRIEVANCES, userId: SYSTEM_USER, key: "closed", edit: function (v) {
        v.items = socItems(v).concat([{ ref: ref, closed_at: now }]).slice(-GRIEVANCE_OPEN_MAX);
      } },
    ]);
  }
  socAudit(nk, admin, "grievance_" + status, { ref: ref, late: now > Number(g.due_at) });
  if (g.by && g.by !== "deleted") {
    socNotify(nk, String(g.by), "grievance_update", "", { ref: ref, status: status });
  }
  return JSON.stringify({ ok: true });
}

// Account deletion (B-5): keep the complaint record (it may be legally required) but remove the link to the player.
function socGrievancesForget(nk: nkruntime.Nakama, userId: string): void {
  const refs: string[] = socRead(nk, userId, "grievances").refs || [];
  for (let i = 0; i < refs.length; i++) {
    socEditIfExistsIn(nk, GRIEVANCES, SYSTEM_USER, String(refs[i]), function (v) {
      if (v.by === userId) {
        v.by = "deleted";
      }
    });
  }
}
