# DR-002 — First-launch bootstrap: guest session, device profile, language, intro progress

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 1 — Intro "3:17" | Agent B | A | P0 | DR-001, DR-003, account.ts (built), Settings language (built) | D-64, D-65, D-46 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As a **new player opening the app**, I want **the game to start instantly with the right language and quality for my phone and to remember where I was in the intro**, so that **my first minute is smooth even on a weak phone or a bad connection, and nothing personal is asked before I agree to anything**.

## Why it matters
The intro (DR-001/003) must start in under 2 s, speak the player's language, pick the right quality tier and resume after a crash. All of this has to work before the age check and consent, so it may only use the minimum non-personal data needed to run.

## Detailed flow
1. On first launch the client creates a **device-ID guest session** (Nakama device auth) in the background; the intro never waits for it.
2. The client sends a **device profile**: device class (GPU tier, RAM band, Android version), screen size, phone language. No name, no location, no contacts.
3. The server returns: the **install seed** (for seeded intro details), the **recommended quality tier** (D-65, from the device-class table) and the **intro language** (Hinglish default for India; Hindi or English by phone language).
4. The client saves **intro progress** (beat reached, answered/declined, noticed number, skipped) locally and sends it to the server when online.
5. On the next launch the server tells the client to play the 5-second version; after a crash mid-intro, it resumes at the title.
6. When the player completes the age gate and consent (DR-004/005), the guest session is upgraded to a full account; the stored progress and seed move with it.

## Acceptance criteria
- **AC1:** A guest session is created without any user input and without blocking the intro; offline launch works with a local seed and syncs later.
- **AC2:** The device profile contains only the listed non-personal fields; a test asserts no other fields are stored.
- **AC3:** `intro_bootstrap` RPC returns seed, tier and language in < 300 ms (p95) under the B-39 load model.
- **AC4:** The tier table maps device classes to tiers and is editable data; unknown devices get a safe middle tier and the client's automatic fallback still applies (D-65).
- **AC5:** Language: phone language hi → Hindi; en-IN or unknown Indian locale → Hinglish; other English → English; the player can change it later in Settings (built).
- **AC6:** `intro_progress_set` stores beat, answered, noticed_number, skipped_at; idempotent; last write wins by a client timestamp with server clamp.
- **AC7:** Second launch returns `short_intro: true`; a crashed first intro returns `resume_at: title`.
- **AC8:** Upgrading guest → full account keeps seed, progress and language (same user id).
- **AC9:** Guest data that never upgrades, and the guest Nakama account itself, are deleted after 30 days by the maintenance job (B-28).
- **AC10:** Nothing in this story is shown to other players; guest accounts can't use any social feature.

## Edge cases
| Case | Handling |
|---|---|
| Reinstall on the same phone | A new guest session and a new seed; the old guest data expires after 30 days |
| Two phones, one person | Separate guests until sign-in; after sign-in the account's seed wins |
| Server unreachable | Local seed and default tier; progress queued |
| Device spoofing for a higher tier | Harmless: the client fallback still protects fps |
| Old Android version | Lowest tier; the intro still runs |

## Safety, privacy & owner rules
- No personal data before consent; device ID used only to run the session.
- Guest sessions can't message, match socially or see anyone.
- Retention: guest data auto-deleted after 30 days.

## Tech notes
- Server: `server/src/social/bootstrap.ts` with `intro_bootstrap` and `intro_progress_set` RPCs registered in the AGENT B BLOCK.
- Storage: collection `intro`, key `progress`, owner = user, read/write by server only.
- Tier table in `tuning.ts` style data; seed = random 64-bit stored once per account.

## Telemetry
Bootstrap latency; tier distribution; language distribution; resume-after-crash count; guest → account upgrade rate.

## Test plan
- `server/test/social_bootstrap.test.js`: guest creation, fields allow-list, language mapping, short-intro flag, upgrade keeps data, expiry.
- Load: 500 bootstraps per minute in the B-39 harness.

## Out of scope
The intro scenes (DR-001, DR-003); age and consent records (DR-005).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P10 performance: the device-class table also chooses the realism tier (texture size, shadow distance, rain density) so every phone gets the most realism it can run without stutter.
