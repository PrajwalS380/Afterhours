# Epic 12 — Trust, Chemistry & Slow Reveal (TRU)

### TRU-001 — Vouches
As a player, I want to vouch for great teammates and opponents so that good behavior is recognized.
- Priority: P0 · Stage: 2
- AC:
  - Categories: Great teammate, Clutch, Respectful, Good comms, Funny.
  - One vouch per person per match; positive only; real players only.
  - *(Agent B, B-4: server side done — `vouch_give`, `vouch_summary`; only people from that match, within 24 h, badges count different people (D-107). Vouch badges also on `profile_get`.)*
  - *(Step 2.7: vouch buttons in the app after online matches (one tag per person).)*

### TRU-002 — Trust Level
As the platform, I want a Trust Level per player so that risky features are earned.
- Priority: P0 · Stage: 3
- AC:
  - Inputs: account age, matches played, Vouches, verification, report outcomes.
  - Gates: messaging strangers (TL2), Date Night (TL2), real video (TL3 + verified).
  - Players see their own level and how to raise it.
  - *(Agent B, B-12: server side done — `trust_get` (level, gates, what's missing); request limits scale with it; contact shield needs Level 5 + consent (D-121). Selfie verification (Stage 3) still to come.)*

### TRU-003 — Chemistry score
As two players, we want to see how in sync we are so that we know we play well together.
- Priority: P0 · Stage: 2
- AC:
  - Calculated from LC-011 events across matches; shown only to the pair.
  - Not on leaderboards, not purchasable.
  - *(Agent B, B-4: server side done — computed from the match report's teamwork events (`match_roster`), `chemistry_get`, also in `connection_list`; formula D-108.)*

### TRU-004 — Chemistry milestones
As a duo, we want milestones (5 missions, 10 wins together…) so that our bond feels meaningful.
- Priority: P1 · Stage: 4
- AC:
  - Milestones logged to the Memory Book; cosmetic duo badges.

### TRU-005 — Reveal levels engine
As a connected pair, we want each reveal step to require both our consent so that nothing is shared without agreement.
- Priority: P0 · Stage: 3
- AC:
  - Levels 1–5 per docs; request/accept flow; either can lower any time.
  - Server enforces what each viewer can see.
  - *(Agent B, B-13: server side done — `reveal_set` / `reveal_get`; the lower of the two choices applies; verification and Trust Level caps (D-122).)*

### TRU-006 — First name reveal
As a player, I want to share my first name only with a connection who also agrees so that I control my identity.
- Priority: P0 · Stage: 3
- AC:
  - Level 2; name field separate from username.
  - *(Agent B, B-13: done — `identity_set`, first name shown only at Level 2+ (D-122).)*

### TRU-007 — Photo reveal
As a verified player, I want to share a real photo at Level 3 so that we see each other after trust is built.
- Priority: P1 · Stage: 3
- AC:
  - Both verified; photo moderated; screenshot blocked in viewer.
  - *(Agent B, B-13: NOT built — needs file storage and moderation, may cost money; owner decision (D-122).)*

### TRU-008 — Hide again
As a player, I want to take back a reveal so that I'm never stuck with a choice.
- Priority: P0 · Stage: 3
- AC:
  - Lowering removes access immediately on the other device.
  - *(Agent B, B-13: done — lowering applies at once for both, silently (D-122).)*
