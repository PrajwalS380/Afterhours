# Agent B — task board

Written and ordered by the Lead. Do the tasks **in order**; one PR each. When a task is done, set its status here in
your PR (`Done — PR #n`) and report in [`status-agent-b.md`](status-agent-b.md).
Rules: [`README.md`](README.md). All code: TypeScript in `server/src/social/`, compiled to ES5 for Nakama's
JavaScript runtime. That means no `String.includes`, `Array.from`, `Object.assign` or regex `/u` flag; use `indexOf`
and plain loops. Every registered RPC must be a top-level named function.

Context: Stage 1 (the shooter core) is built. These tasks are **Stage 2 social groundwork on the server**. It doesn't
depend on the game engine (gate G1 is still open), so nothing here is wasted whatever the engine decision.
There is no UI in these tasks: the Lead builds the screens later.

---

## B-1 · Profiles, usernames, privacy, online status
**Status:** Done — PR #33
**Stories:**
- PRO-001 (profile), PRO-005 (privacy controls), PRO-007 (online status): `docs/user-stories/05-profile-discovery.md`
- ACC-006 (username): `docs/user-stories/02-onboarding-account.md`

**Build:**
- **RPCs:** `profile_get {user_id}`, `profile_update {...}`, `username_check {name}`, `username_set {name}`, `privacy_get`, `privacy_set {...}`.
- **Usernames:**
  - unique (case-insensitive), 3–16 characters, letters/digits/`_`/`.`;
  - rejected if `safetyCheck` masks any word or hides contact details (e.g. digits that form a phone number);
  - changing it is rate-limited (propose a limit).
- **Profiles:**
  - only Stage 2-safe fields: username, avatar id placeholder, vibe/level placeholders, joined date;
  - **no real name, photo, age or city** (those come with the Stage 3 reveal rules).
- **Visibility:**
  - `profile_get` returns nothing (as if not found) when `isBlocked`;
  - it respects privacy settings: who can see online status and who can send connection requests (everyone / people I played with / nobody).
- **Online status:** last-seen time stored by the server; shown only if the owner's privacy setting allows.

**Tests:** `server/test/social_profile.test.js`.
**Decisions to propose:** username change limit and the privacy defaults (D-100+).

## B-2 · Connections and request limits
**Status:** To do (after B-1)
**Stories:**
- CON-004, CON-005, CON-006, CON-008, CON-009: `docs/user-stories/11-afterparty-connections.md`
- SAF-007 rate limits: `docs/user-stories/03-safety-moderation.md`

**Build:**
- **RPCs:** `connection_request {target}`, `connection_respond {request_id, accept}`, `connection_list`, `connection_remove {target}`, `connection_requests_incoming`.
- **Blocking:** check `isBlocked` everywhere. Blocking someone (existing `block_player`) must also remove any connection or pending request between them. To do that, add a small exported helper in your files and ask the Lead in `status-agent-b.md` to call it from `rpcBlockPlayer`; don't edit `safety.ts` yourself.
- **Privacy:** respect B-1's "who can send me requests" setting.
- **Rate limits (SAF-007):**
  - caps on requests per day;
  - no re-request for a while after a decline;
  - Trust Levels don't exist yet, so propose default numbers and a single place to scale them later.
- **CON-009:** no rewards of any kind for sending or accepting requests.

**Tests:** `server/test/social_connections.test.js`.

## B-3 · Recently played (server side)
**Status:** To do (after B-2)
**Story:** CON-007.

**Build:**
- **`match_roster` RPC** (game servers only: no user id, called with the HTTP key, like `server_heartbeat` in `main.ts`):
  - stores, for each human in a finished match, who they played with (teammate/opponent, match id, time);
  - keeps the last 50 per player;
  - bots are never stored.
- **`recently_played` RPC** for players: hides blocked users.
- **Connection rule:** B-2's "people I played with" privacy rule should use this data.
- **Hand-off:** tell the Lead in `status-agent-b.md` the exact payload format, so the game server can send it at match end.

**Tests:** `server/test/social_recent.test.js`.

## B-4 · Vouches and Chemistry v1
**Status:** To do (after B-3)
**Stories:** TRU-001 (vouches), TRU-003 (Chemistry score): `docs/user-stories/12-trust-chemistry-reveal.md`. Also read `docs/vision.md` for what Chemistry is meant to feel like.

**Build:**
- server RPCs and storage;
- vouches only between people who really played together (B-3 data), limited per day, never for sale;
- Chemistry computed only on the server, from shared matches, and never shown to anyone outside the pair.

**Decisions:** propose every number (weights, caps, decay) as Recommended D-1xx decisions with simple explanations. The owner must confirm them.
**Tests:** `server/test/social_trust.test.js`.

## B-5 · Delete account (privacy)
**Status:** To do (after B-4)
**Story:** ACC-009: `docs/user-stories/02-onboarding-account.md`. Also read `docs/safety-and-compliance.md` (data retention).

**Build:**
- `account_delete` RPC that removes all of the player's social data: profile, connections (both sides), recently played, vouches, chemistry, block/mute lists.
- Then delete the Nakama account (add the typing for `nk.accountDeleteId` to `nakama.d.ts`).
- **Reports** about or by the player follow the retention rules in safety-and-compliance.md: keep what the law requires, without the personal data. Propose exactly what stays as a Recommended decision.

**Tests:** `server/test/social_delete.test.js`.

---
*Next tasks will be added here by the Lead.*
