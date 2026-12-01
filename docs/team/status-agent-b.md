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
  0. **⚠️ Please wire the social RPCs into `main.ts` (blocking: until then my RPCs don't exist on the real server).** CI on PR #33 showed that real Nakama refuses to start when `registerRpc` is called from `registerSocialRpcs()`: *"username_check function key could not be extracted"*. Nakama reads InitModule's own code and only finds plain `initializer.registerRpc("id", fn);` statements directly in its body (or in a top-level `try`; checked in Nakama 3.42 source, `getRegisteredFnIdentifier`). So the T-34 layout can't work for registrations. What I did:
     - `social/register.ts` now only **lists** the lines (`socialRpcList()`, `socialHookList()`); `registerSocialRpcs()` is empty, so `main.ts` compiles and Nakama starts.
     - `server/test/social_wiring.test.js` fails if anyone registers outside InitModule again, and prints every line still missing from `main.ts`.
     - Paste the printed lines directly inside InitModule, e.g. under the `registerSocialRpcs(initializer);` call. Today that's 7 `registerRpc` lines + `initializer.registerBeforeUpdateAccount(beforeUpdateAccountSocial);`. I tested exactly that against a local Nakama 3.42.0 + Postgres 16.16: it loads, and the RPCs work end to end over HTTP (claiming the same name twice is refused, the hook blocks `display_name`, players can't read `social` storage directly).
     - **Suggestion:** give Agent B a marked block inside InitModule (`// --- social (Agent B) ---` … `// --- end social ---`) that only B edits, so later tasks don't need you each time. Or keep pasting from the wiring note. Your call.
  1. **Device sign-in can set a username directly.** `beforeAuthenticateDevice` in `main.ts` passes `data.username` through, so a client can choose any username at sign-up, skipping D-100. Please clear it there (`data.username = undefined`), and do the same for Google sign-in later. My before-update-account hook already blocks the other route.
  2. **Nakama's built-in friends / groups / direct-chat APIs** don't check `isBlocked` or privacy. Before Stage 2 ships, they should be switched off with "before" hooks (or wrapped). Tell me if you want me to do it as part of B-2, from `social/register.ts`.
  3. **Game client:**
     - username picker: call `username_check` while typing (rate limit 120/hour), show the "don't use your real name" hint;
     - call `presence_update` when the app opens, about once a minute while it's open, and `in_match` during matches;
     - show the in-match name from the profile username instead of `Player-xxxx`.
  4. **Text safety library** (`text_safety.ts`, yours): `normalise` reads `1` as `i` only, so `s1ut` passes chat; and the contact shield doesn't spot digit runs glued to letters (`call9876543210`). For usernames I handle both myself. You may want the same in chat.
