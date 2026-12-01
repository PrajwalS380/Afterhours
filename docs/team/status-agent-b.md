# Agent B — status, questions, hand-offs

Agent B writes here (newest entry first). The Lead reads it at the start of every session.

Template:
```
## YYYY-MM-DD — B-n <title>
- Done: …  (PR #…)
- Decisions proposed: D-1xx …
- Questions for the owner: …
- For the Lead (game client / shared files): …
```

---

## 2026-12-01 — B-2 Connections and request limits
- **Done** (PR #36). New RPCs:
  - `connection_request {target, kind?, match_id?}` → `{ok, request_id}`, or `{ok, connected: true}` when they had already asked you;
  - `connection_respond {request_id, accept}` → `{ok, connected}`;
  - `connection_requests_incoming` → `{requests: [{request_id, kind, at, expires_at, from: {user_id, username, avatar_id}}]}`;
  - `connection_list` → `{connections: [{user_id, username, avatar_id, kind, since, status?}]}`;
  - `connection_remove {target}` → `{ok}`.
  - `profile_get` now also returns `connected`, and `can_request` includes waiting requests and cooldowns.
- **Real-Nakama finding (fixed):** Nakama gives stored values to JavaScript as wrapped Go objects. `obj.items.push(x)` on one is silently lost. All social code now edits plain copies (`socPlain`), and my test fakes imitate Nakama. **Your `safety.ts` doesn't have this problem today** (it always builds new objects), but keep it in mind for new server code.
- **Decisions proposed (Recommended):** D-103 request rules (72 h, silent decline, 30-day wait, quiet removal), D-104 friend connections only for now, D-105 limits (20 a day / 30 waiting / 100 incoming).
- **Questions for the owner:**
  1. **Silent decline (D-103):** the sender keeps seeing "sent" for up to 72 hours even after a "no", then must wait 30 days. OK?
  2. **Limits (D-105):** 20 connection requests a day for new players. Too many, too few?
- **For the Lead:**
  1. **Call `socOnBlock(nk, me, target)` from `rpcBlockPlayer`** (`safety.ts`), after the block is saved. It deletes the connection and waiting requests between them. Until then everything is already hidden when read, so nothing leaks; this only keeps storage clean.
  2. **Discovery modes (PRO-003):** in "Just Play", nobody may send you requests (social-systems.md). That isn't on my board. Should I add it to B-1's privacy settings, or is it yours?
  3. **Errors** come back as HTTP 500 with a readable message (like `safety.ts`). If you'd prefer proper codes (400 / 403 / 404), tell me and I'll throw `{message, code}` instead.

## 2026-12-01 — B-1 Profiles, usernames, privacy, online status
- **Done** (PR #33). Server side only, no screens. New RPCs:
  - `username_check {name}` → `{available, reason?, message?}`. Reasons: `length`, `characters`, `not_allowed`, `taken`.
  - `username_set {name}` → `{ok, username, next_change_at?}`. Errors come as readable messages.
  - `profile_get {user_id?}`: without `user_id` you get your own profile (with `privacy`, `status`, `has_username`). With one you get `{found: false}` or `{found: true, user_id, username, avatar_id, vibe, favorite_mode, level, joined, status?, last_seen?, can_request}`.
  - `profile_update {avatar_id?, vibe?, favorite_mode?}`, `privacy_get`, `privacy_set {online_status?, crew?, match_history?, connection_requests?}`.
  - `presence_update {status}` (online / in_match / away / invisible).
  - Helpers ready for B-2/B-3: `socCanSendRequest`, `socAreConnected`, `socPlayedTogether`, `socRateLimit` (`server/src/social/common.ts`, `profile.ts`).
- **Decisions proposed (Recommended):** D-100 usernames, D-101 privacy defaults, D-102 profile fields and online status, T-100 how social data is stored.
- **Questions for the owner (simple answers are fine):**
  1. **Username changes (D-100):** one free change, then at most once every 30 days. The story says later changes should cost coins. Coins don't exist yet: when they do, what price? Or keep "once per 30 days, free"?
  2. **Privacy defaults (D-101):** online status visible to **connections only**; connection requests only from **people you played with**. OK, or more open?
  3. **"Last seen" (D-102):** others can see when you were last online, rounded to the hour (only if your privacy setting allows). Keep it, or show only online / offline?
  4. **Vibe tags:** for now only chill, tryhard, night owl, talker (from PRO-002). Want others?
- **For the Lead:**
  0. **Registration: solved by your PR #35** (same diagnosis as my first CI run). B-1 is now registered in the `AGENT B BLOCK`; I dropped my `register.ts` list. Checked against a local Nakama 3.42.0 + Postgres 16.16: the module loads, the RPCs work over HTTP, and the hook is registered (`updateaccount`). **Small ask:** the hook line sits in a top-level `try` (Nakama still finds it there) only because the fake initializers in `module.test.js` and `safety_rpc.test.js` have no `registerBeforeUpdateAccount`. If you add `registerBeforeUpdateAccount: () => {}` to those fakes, I'll remove the `try`.
  1. **Device sign-in can set a username directly.** `beforeAuthenticateDevice` in `main.ts` passes `data.username` through, so a client can choose any username at sign-up, skipping D-100. Please clear it there (`data.username = undefined`), and do the same for Google sign-in later. My before-update-account hook already blocks the other route.
  2. **Nakama's built-in friends / groups / direct-chat APIs** don't check `isBlocked` or privacy. Before Stage 2 ships, they should be switched off with "before" hooks (or wrapped). Tell me if you want me to do it as part of B-2, from `social/register.ts`.
  3. **Game client:**
     - username picker: call `username_check` while typing (rate limit 120/hour), show the "don't use your real name" hint;
     - call `presence_update` when the app opens, about once a minute while it's open, and `in_match` during matches;
     - show the in-match name from the profile username instead of `Player-xxxx`.
  4. **Text safety library** (`text_safety.ts`, yours): `normalise` reads `1` as `i` only, so `s1ut` passes chat; and the contact shield doesn't spot digit runs glued to letters (`call9876543210`). For usernames I handle both myself. You may want the same in chat.
