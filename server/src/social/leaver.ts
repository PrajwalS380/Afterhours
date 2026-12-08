// AFK and leaver penalties (Agent B task B-18, MM-009). Decision D-128.
//
// Light and fair: a warning first, then short matchmaking cool-downs for repeat leavers, which fade over time.
//
// Input: the match report (match_result) may carry two optional fields per player, filled by the game server:
//   left:  true  → the player quit while still in play (alive or downed, not after being eliminated or extracting)
//                  AND did not come back within the 90 s reconnect window (D-40, MM-010). A drop that reconnects in
//                  time is never reported as left, so it is never punished.
//   afk_s: whole seconds the player was alive but sent no input. AFK = at least 120 s AND at least half of the
//          time alive.
// At most one strike per match.
//
// Rules (defaults; tunable with remote config `leaver`, see tuning.ts):
//   • A strike counts for 7 days.
//   • Every 5 clean matches (finished, not AFK) forgive the oldest counting strike.
//   • 1 counting strike: a warning only. 2: 5 minutes. 3: 15 minutes. 4: 30 minutes. 5 or more: 60 minutes.
//     The cool-down runs from the latest strike.
//
// For the Lead (find_match in matchmaking.ts):
//   socMatchmakingBlock(nk, userId) → {blocked, until, reason: "" | "ban" | "leaver", message}
//   Pure read, no side effects. `until` is ms since 1970 (0 = permanent ban). Also covers a moderator's
//   "matchmaking" ban (B-11), so one call is enough.
// For players: my_restrictions now also returns {matchmaking: {...same...}, leaver: {strikes, warning}}.

const LEAVER_KEEP = 20;

interface SocLeaverRules { fadeMs: number; forgiveAfter: number; cooldownsMin: number[]; }

function socLeaverRules(tuning: { [key: string]: any }): SocLeaverRules {
  const o = socTuneObj(tuning.leaver);
  let ladder: number[] = [0, 5, 15, 30, 60];
  if (socIsArray(o.cooldowns_min) && o.cooldowns_min.length >= 1 && o.cooldowns_min.length <= 8) {
    ladder = o.cooldowns_min.map(function (m: any, i: number) { return socTuneNum(m, ladder[Math.min(i, ladder.length - 1)], 0, 240); });
  }
  return { fadeMs: socTuneNum(o.fade_days, 7, 1, 30) * SOC_DAY_MS, forgiveAfter: socTuneNum(o.forgive_after, 5, 1, 20), cooldownsMin: ladder };
}

// MM-011 AC4 (Lead, D-1076): leaving a ranked match → the cool-down is ranked_factor × longer (default 3) and at
// least ranked_min_min minutes (default 10), even for a first strike. Remote config `leaver` {ranked_factor, ranked_min_min}.
function socLeaverRankedRules(tuning: { [key: string]: any }): { factor: number; minMin: number } {
  const o = socTuneObj(tuning.leaver);
  return { factor: socTuneNum(o.ranked_factor, 3, 1, 10), minMin: socTuneNum(o.ranked_min_min, 10, 0, 240) };
}

function socIsAfk(r: SocResult): boolean {
  const afk = Number(r.afk_s || 0);
  return afk >= 120 && afk * 2 >= Number(r.alive_s || 0);
}

// Strikes that still count (newest last).
function socActiveStrikes(v: { [key: string]: any }, now: number, rules: SocLeaverRules): any[] {
  return socItems({ items: v.strikes }).filter(function (s: any) { return now - Number(s.at) < rules.fadeMs; });
}

function socLeaverCooldown(strikes: any[], rules: SocLeaverRules, ranked?: { factor: number; minMin: number }): number {
  if (strikes.length === 0) {
    return 0;
  }
  const ladder = rules.cooldownsMin;
  let minutes = ladder[Math.min(strikes.length - 1, ladder.length - 1)];
  if (strikes[strikes.length - 1].ranked === true && ranked) {
    minutes = Math.max(minutes * ranked.factor, ranked.minMin);
  }
  return minutes > 0 ? Number(strikes[strikes.length - 1].at) + minutes * 60 * 1000 : 0;
}

// Called by match_result once per player and match (fresh results only). Records a strike or a clean match.
function socLeaverMatch(nk: nkruntime.Nakama, r: SocResult, matchId: string, now: number, ranked?: boolean): void {
  const rules = socLeaverRules(socTuning(nk));
  const kind = r.left === true ? "left" : socIsAfk(r) ? "afk" : "";
  let notice: { [key: string]: any } | null = null;
  socUpdate(nk, [{ userId: r.user_id, key: "leaver", edit: function (v) {
    let strikes = socActiveStrikes(v, now, rules);
    if (kind === "") {
      v.clean = Math.min(Number(v.clean || 0) + 1, rules.forgiveAfter);
      if (v.clean >= rules.forgiveAfter && strikes.length > 0) {
        strikes = strikes.slice(1);           // forgive the oldest counting strike
        v.clean = 0;
      }
    } else {
      strikes.push(ranked ? { at: now, match_id: matchId, kind: kind, ranked: true } : { at: now, match_id: matchId, kind: kind });
      strikes = strikes.slice(-LEAVER_KEEP);
      v.clean = 0;
      const until = socLeaverCooldown(strikes, rules, socLeaverRankedRules(socTuning(nk)));
      notice = { kind: kind, strikes: strikes.length, until: until, warning: until === 0 };
    }
    v.strikes = strikes;
  } }]);
  if (notice) {
    socNotify(nk, r.user_id, "matchmaking_notice", "", notice);
  }
}

function socMatchmakingBlock(nk: nkruntime.Nakama, userId: string): { blocked: boolean; until: number; reason: string; message: string } {
  const now = socNow();
  if (hasBan(nk, userId, "matchmaking")) {
    let until = -1;
    const bans = socItems(socRead(nk, userId, "bans"));
    for (let i = 0; i < bans.length; i++) {
      const b = bans[i];
      if ((b.feature === "matchmaking" || b.feature === "all") && (Number(b.until) === 0 || now < Number(b.until))) {
        until = Number(b.until) === 0 ? 0 : until === 0 ? 0 : Math.max(until, Number(b.until));
      }
    }
    return { blocked: true, until: Math.max(until, 0), reason: "ban",
      message: socT("Matchmaking is paused on your account. See your account notices.") };
  }
  const rules = socLeaverRules(socTuning(nk));
  const until = socLeaverCooldown(socActiveStrikes(socRead(nk, userId, "leaver"), now, rules), rules, socLeaverRankedRules(socTuning(nk)));
  if (until > now) {
    const minutes = Math.ceil((until - now) / 60000);
    return { blocked: true, until: until, reason: "leaver",
      message: socT("You left recent matches early, so you can queue again in " + minutes + " minute" + (minutes === 1 ? "" : "s") + ".") };
  }
  return { blocked: false, until: 0, reason: "", message: "" };
}

// For my_restrictions and the data export.
function socLeaverSummary(nk: nkruntime.Nakama, userId: string): { strikes: number; warning: boolean } {
  const now = socNow();
  const rules = socLeaverRules(socTuning(nk));
  const strikes = socActiveStrikes(socRead(nk, userId, "leaver"), now, rules);
  return { strikes: strikes.length, warning: strikes.length > 0 };
}
