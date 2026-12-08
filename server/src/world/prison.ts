// Life inside Kalapur Central (DR-061 part 2, Lead, D-1118): the city's record of a prison stay. The phone plays the
// prison (DR-061 part 1); everything that pays or lasts is decided here, with server clocks.
//   prison_state {world_id}                → {in_jail, remaining_s, minutes, work_off_left_min, tokens, respect, skills,
//                                             contacts, carrying, lessons_left_week, safe_cell}
//   prison_job_start {world_id, kind}      → {job_id}        one job at a time (a new one replaces the old)
//   prison_job_finish {world_id, job_id}   → {minutes_off, remaining_s, tokens, respect, contacts}
//                                             only between 60 s and 190 s after the start (AC3, server clock), once
//   prison_lesson_start {world_id, lesson} → {lesson_id}
//   prison_lesson_finish {world_id, lesson_id} → {skill, skills, lessons_left_week}   40 s or more after the start;
//                                             at most PRISON_LESSONS_WEEK a week (AC5, anti-farming); the skill is kept
//                                             on the character (`skills`, with its source)
//   prison_buy {world_id, item}            → {tokens, carrying}   prison tokens only (AC6); nothing here takes money
//   prison_caught {world_id, reason?}      → {remaining_s, carrying}   solitary: +2 minutes (never past the 60-minute
//                                             cap of the whole sentence); reason "contraband" (default) also takes the
//                                             contraband, "fight" (swinging outside the yard ring) doesn't
//   prison_yard {world_id, won}            → {respect, tokens, contacts}   respect from yard wins counts at most
//                                             PRISON_YARD_WINS_DAY a day; losses always count
//   prison_safe_cell {world_id, note?}     → {ok}   AC8: a moderated request (a report row, category "safe_cell");
//                                             the stay is marked protected (part 3: never shares a cell with anyone)
//   prison_leave {world_id}                → {ok, contacts}   time served: once per sentence; the crew gets a
//                                             "crew_released" notice (AC9; their mutes/quiet hours apply)
// Tokens, carrying and jobs belong to one sentence; respect, contacts and skills stay with the character.
// Earning only needs time inside: everything requires a sentence being served right now (edge case: farming skills).

const PRISON_JOBS = ["radio", "fan", "lock"];
const PRISON_LESSONS: { [id: string]: string } = { lock_basics: "lock_basics", law_basics: "law_basics", first_aid: "first_aid" };
const PRISON_GOODS: { [id: string]: { price: number; contraband: boolean } } = {
  tea: { price: 1, contraband: false }, phone_card: { price: 4, contraband: true }, shim: { price: 6, contraband: true } };
const PRISON_CONTACTS = [{ id: "bhola", respect: 15 }, { id: "tara", respect: 35 }, { id: "ledger", respect: 60 }];
const PRISON_JOB_MIN_MS = 58 * 1000;           // 60 s on the phone, 2 s of grace for the network
const PRISON_JOB_MAX_MS = 190 * 1000;
const PRISON_JOB_MINUTES = 3;
const PRISON_JOB_TOKENS = 3;
const PRISON_LESSON_MIN_MS = 38 * 1000;
const PRISON_LESSONS_WEEK = 2;
const PRISON_YARD_WINS_DAY = 3;
const PRISON_CAUGHT_MINUTES = 2;
const PRISON_START_TOKENS = 2;

// The prison record on the character, for the sentence being served (a new sentence resets the per-stay parts).
function prisonRec(v: { [key: string]: any }): { [key: string]: any } {
  const sentence = v.jail ? Number(v.jail.from) : 0;
  const p = v.prison && typeof v.prison === "object" ? v.prison : {};
  if (sentence > 0 && Number(p.sentence || 0) !== sentence) {
    p.sentence = sentence;
    p.tokens = PRISON_START_TOKENS;
    p.carrying = {};
    p.job = null;
    p.lesson = null;
    p.left = false;
    p.safe = false;
  }
  p.respect = Number(p.respect || 0);
  p.contacts = socIsArray(p.contacts) ? p.contacts : [];
  p.lessons = socIsArray(p.lessons) ? p.lessons : [];    // [{at}] for the weekly cap
  p.yard = socIsArray(p.yard) ? p.yard : [];             // [{at}] counted yard wins
  v.prison = p;
  return p;
}

function prisonRespect(p: { [key: string]: any }, change: number): void {
  p.respect = Math.max(0, Math.min(100, Number(p.respect || 0) + change));
  PRISON_CONTACTS.forEach(function (c) {
    if (p.respect >= c.respect && p.contacts.indexOf(c.id) < 0) {
      p.contacts.push(c.id);
    }
  });
}

// Runs `edit` on my character while I'm serving a sentence (released on read first, like justiceMine).
function prisonEdit(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string,
  edit: (v: { [key: string]: any }, p: { [key: string]: any }, now: number, req: any) => void): { v: any; req: any } {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  let out: any = null;
  let problem: any = null;
  socCharEdit(nk, me, worldId, function (v) {
    problem = null;
    const now = socNow();
    justiceTick(w, v, now);
    if (!v.jail) {
      problem = socError("You're not serving a sentence.", 9);
      return;
    }
    try {
      edit(v, prisonRec(v), now, req);
    } catch (e) {
      problem = e;
      return;
    }
    out = JSON.parse(JSON.stringify(v));
  });
  if (problem) {
    throw problem;
  }
  return { v: out, req: req };
}

function prisonView(v: any): { [key: string]: any } {
  const now = socNow();
  const p = v.prison || {};
  const j = v.jail;
  const week = (p.lessons || []).filter(function (x: any) { return now - Number(x.at) < 7 * SOC_DAY_MS; }).length;
  return { in_jail: !!j, remaining_s: j ? Math.max(0, Math.ceil((Number(j.until) - now) / 1000)) : 0, minutes: j ? Number(j.minutes) : 0,
    work_off_left_min: j ? Math.max(0, Math.floor(Number(j.minutes) * 0.3) - Number(j.workOff || 0)) : 0,
    tokens: j ? Number(p.tokens || 0) : 0, respect: Number(p.respect || 0), skills: socIsArray(v.skills) ? v.skills.map(function (s: any) { return s.id; }) : [],
    contacts: p.contacts || [], carrying: j ? (p.carrying || {}) : {}, lessons_left_week: Math.max(0, PRISON_LESSONS_WEEK - week), safe_cell: p.safe === true };
}

function rpcPrisonState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  let out: any = null;
  socCharEdit(nk, me, worldId, function (v) {
    justiceTick(w, v, socNow());
    prisonRec(v);
    out = JSON.parse(JSON.stringify(v));
  });
  return JSON.stringify(prisonView(out));
}

function rpcPrisonJobStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  let id = "";
  prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    if (PRISON_JOBS.indexOf(String(req.kind)) < 0) {
      throw socError("Bad request.", 3);
    }
    id = nk.uuidv4().replace(/-/g, "").substring(0, 16);
    p.job = { id: id, kind: String(req.kind), at: now };
  });
  return JSON.stringify({ job_id: id });
}

function rpcPrisonJobFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  let off = 0;
  const r = prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    off = 0;
    const job = p.job;
    if (!job || job.id !== String(req.job_id || "")) {
      throw socError("That job isn't yours to hand in.", 7);
    }
    const took = now - Number(job.at);
    if (took < PRISON_JOB_MIN_MS) {
      throw socError("The foreman hasn't checked it yet.", 9);
    }
    p.job = null;
    if (took > PRISON_JOB_MAX_MS) {
      throw socError("Too slow: the foreman took the job back.", 9);
    }
    off = Math.max(0, Math.min(PRISON_JOB_MINUTES, Math.floor(Number(v.jail.minutes) * 0.3) - Number(v.jail.workOff || 0)));   // DR-062 cap
    v.jail.workOff = Number(v.jail.workOff || 0) + off;
    v.jail.until = Number(v.jail.until) - off * 60000;
    v.safe_until = v.jail.until;
    p.tokens = Number(p.tokens || 0) + PRISON_JOB_TOKENS;
    prisonRespect(p, 1);
  });
  const view = prisonView(r.v);
  return JSON.stringify({ minutes_off: off, remaining_s: view.remaining_s, tokens: view.tokens, respect: view.respect, contacts: view.contacts });
}

function rpcPrisonLessonStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  let id = "";
  prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    if (!PRISON_LESSONS[String(req.lesson)]) {
      throw socError("Bad request.", 3);
    }
    id = nk.uuidv4().replace(/-/g, "").substring(0, 16);
    p.lesson = { id: id, lesson: String(req.lesson), at: now };
  });
  return JSON.stringify({ lesson_id: id });
}

function rpcPrisonLessonFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  let skill = "";
  const r = prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    skill = "";
    const l = p.lesson;
    if (!l || l.id !== String(req.lesson_id || "")) {
      throw socError("That lesson isn't open.", 7);
    }
    if (now - Number(l.at) < PRISON_LESSON_MIN_MS) {
      throw socError("Read it properly first.", 9);
    }
    const week = p.lessons.filter(function (x: any) { return now - Number(x.at) < 7 * SOC_DAY_MS; });
    if (week.length >= PRISON_LESSONS_WEEK) {
      p.lesson = null;
      throw socError("The librarian says that's enough for this week.", 8);
    }
    p.lesson = null;
    skill = PRISON_LESSONS[l.lesson];
    const skills: any[] = socIsArray(v.skills) ? v.skills : [];
    if (skills.some(function (s: any) { return s.id === skill; })) {
      return;                                    // known already: nothing more to learn, nothing counted
    }
    v.skills = skills.concat([{ id: skill, from: "prison", at: now }]);
    p.lessons = week.concat([{ at: now }]);
  });
  const view = prisonView(r.v);
  return JSON.stringify({ skill: skill, skills: view.skills, lessons_left_week: view.lessons_left_week });
}

function rpcPrisonBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const r = prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    const g = PRISON_GOODS[String(req.item)];
    if (!g) {
      throw socError("Bad request.", 3);
    }
    if (Number(p.tokens || 0) < g.price) {
      throw socError("Not enough tokens.", 9);
    }
    p.tokens = Number(p.tokens) - g.price;
    p.carrying = p.carrying || {};
    p.carrying[String(req.item)] = Number(p.carrying[String(req.item)] || 0) + 1;
  });
  const view = prisonView(r.v);
  return JSON.stringify({ tokens: view.tokens, carrying: view.carrying });
}

function rpcPrisonCaught(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const r = prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    const c = p.carrying || {};
    if (req.reason !== "fight") {
      Object.keys(c).forEach(function (k) {
        if (!PRISON_GOODS[k] || PRISON_GOODS[k].contraband) { delete c[k]; }
      });
    }
    p.carrying = c;
    p.job = null;
    p.lesson = null;
    const capUntil = Number(v.jail.from) + JUSTICE_CAP_MIN * 60000;
    v.jail.until = Math.min(capUntil, Number(v.jail.until) + PRISON_CAUGHT_MINUTES * 60000);
    v.jail.minutes = Math.round((v.jail.until - v.jail.from) / 60000);
    v.safe_until = v.jail.until;
  });
  const view = prisonView(r.v);
  return JSON.stringify({ remaining_s: view.remaining_s, carrying: view.carrying });
}

function rpcPrisonYard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const r = prisonEdit(ctx, nk, payload, function (v, p, now, req) {
    if (req.won !== true) {
      prisonRespect(p, -3);
      return;
    }
    const today = p.yard.filter(function (x: any) { return now - Number(x.at) < SOC_DAY_MS; });
    if (today.length >= PRISON_YARD_WINS_DAY) {
      return;                                    // the yard has seen enough of you today
    }
    p.yard = today.concat([{ at: now }]);
    p.tokens = Number(p.tokens || 0) + 1;
    prisonRespect(p, 10);
  });
  const view = prisonView(r.v);
  return JSON.stringify({ respect: view.respect, tokens: view.tokens, contacts: view.contacts });
}

function rpcPrisonSafeCell(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "prison_safe_cell", 3, 60 * 60 * 1000, "Your request is already with the guards and a moderator.");
  const r = prisonEdit(ctx, nk, payload, function (v, p) { p.safe = true; });
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: me, target: me, category: "safe_cell", priority: "normal", matchId: "",
    note: ("Prison safe-cell request (" + String(r.req.world_id) + "). " + String(r.req.note || "")).substring(0, 500),
    createdAt: socNow(), status: "open",
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcPrisonLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  let first = false;
  let still = false;
  let contacts: string[] = [];
  socCharEdit(nk, me, worldId, function (v) {
    first = false;
    still = false;
    justiceTick(w, v, socNow());
    if (v.jail) {
      still = true;
      return;
    }
    const p = v.prison && typeof v.prison === "object" ? v.prison : null;
    if (!p || !Number(p.sentence) || p.left === true) {
      contacts = p && socIsArray(p.contacts) ? p.contacts : [];
      return;
    }
    p.left = true;
    p.carrying = {};
    p.tokens = 0;
    p.job = null;
    p.lesson = null;
    contacts = socIsArray(p.contacts) ? p.contacts : [];
    first = true;
  });
  if (still) {
    throw socError("Your time isn't served yet.", 9);
  }
  if (first) {
    const crew = socMyCrew(nk, me);
    ((crew && crew.members) || []).forEach(function (m: any) {
      if (String(m.id) !== me) {
        socNotify(nk, String(m.id), "crew_released", me, { world_id: worldId });
      }
    });
  }
  return JSON.stringify({ ok: true, first: first, contacts: contacts });
}
