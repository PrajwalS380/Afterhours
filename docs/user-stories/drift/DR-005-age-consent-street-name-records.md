# DR-005 — Age, consent and street-name records with live checks

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 2 — Enter the Night | Agent B | A | P0 | DR-004, account.ts (age gate, consent, built), text_safety.ts, profile.ts | D-46, D-66, D-100, D-122 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **the platform**, I want **reliable server records of each player's 18+ status, consent versions and street name, with live name checks**, so that **only adults get in, consent is provable, and names are safe and unique**.

## Why it matters
These records are the legal and safety backbone of an 18+ social game. They must be minimal (privacy), tamper-proof (server decides) and fast enough for the live spray-painted name on the wall (DR-004).

## Detailed flow
1. The client sends the date of birth; the server computes 18+ (D-46).
2. 18+: store `adult_verified_at`, `age_rule_version` and the **year and month of birth** (needed for dating age ranges, PRO-004, and SAF-008 checks); the day of birth is not stored (D-202).
3. Under 18: store nothing about the person; set a **device lock** for 30 days (built rule) and return a coded error with a plain message; repeated attempts return the same lock.
4. Consent: for each paper (Terms, Privacy, Community Rules) store the version accepted and the time; store the optional ticks (stats, news) separately; when a paper changes, only that paper is required again.
5. Street name: `name_check` RPC returns available / taken (+3 suggestions) / blocked (slur, hate, impersonation) / warning (looks like a real full name); `name_set` claims it atomically.
6. Rate limits: name checks per minute per user; DOB submissions per device per day.

## Acceptance criteria
- **AC1:** The server alone decides 18+; the client can't set the flag.
- **AC2:** Minors' DOB and identity are never stored; only a device lock record (hashed device ID, expiry).
- **AC3:** Consent records keep one entry per paper version with time; optional ticks default to false.
- **AC4:** `consent_status` returns which papers need re-acceptance after a version change.
- **AC5:** `name_check` p95 < 300 ms; results include 3 free suggestions when taken.
- **AC6:** Names go through `safetyCheck` and the reserved list (staff, moderator, brand-like, impersonation of famous people).
- **AC7:** Real-full-name detector warns (not blocks) when the name looks like first + last name.
- **AC8:** `name_set` is atomic: two players can't claim the same name (unique index or versioned write).
- **AC9:** Name changes follow D-100 limits (e.g. once per 30 days); old names are reserved for 30 days.
- **AC10:** All errors use `socError` and translated `socMe` messages.

## Edge cases
| Case | Handling |
|---|---|
| Player lies about age | Reports (SAF-013 fast path) and moderators; the gate is one layer |
| Same name typed by two people at once | Atomic claim; the loser gets suggestions |
| Consent version changes mid-session | Next RPC that needs consent returns a coded error; the client shows only the changed paper |
| Device lock evasion by reinstall | Device ID hash persists; lock still applies |
| Unicode look-alike names | Normalised (confusables) before uniqueness and safety checks |

## Safety, privacy & owner rules
- Minimal data; minors' data not stored.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent provable per version; withdrawing consent for optional ticks any time in Settings.

## Tech notes
- Extends the built account RPCs; new `name_check`/`name_set` in `server/src/social/profile.ts`.
- Storage: account metadata for flags; collection `consent` per version; a names index collection keyed by normalised name.

## Telemetry
Age-gate lock rate; consent re-acceptance rate; name collisions; blocked-name categories.

## Test plan
- `social_identity.test.js`: 18+ boundary dates, lock behaviour, consent versions, name normalisation, atomic claim race, D-100 limits.

## Out of scope
The scenes (DR-004); appearance (DR-006).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** Indirect: plain, real legal text and real-looking props (paper texture, ink signature) keep the scene believable.
