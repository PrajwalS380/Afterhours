# Safety, Privacy & Compliance

Status: Principles **Confirmed**; specific mechanisms **Recommended**. A lawyer must review before public launch (gate G3). This document is not legal advice.

## Principles
1. Adults only (18+).
2. Every step closer between two people is mutual.
3. Collect the minimum personal data.
4. Make reporting and blocking instant and everywhere.
5. Protect people from money scams.

## Age assurance (layered)
| Layer | When |
|---|---|
| Date of birth + 18+ confirmation at signup; under-18 blocked | Stage 1 |
| Google account age signals where available | Stage 2 |
| Selfie liveness + age estimation before Open-to-Dating, photo reveal or video calls | Stage 3 |
| Manual review / ID check only when flagged | Stage 4 |

## Player controls
Block, mute, report (from profile, chat, call, Afterparty, in-match), Do Not Disturb, discovery mode, hide photo again, lower Reveal Level, delete account.

## Automatic protections
- Chat filters: slurs, sexual harassment, threats; phone numbers/emails/handles hidden before Reveal Level 5.
- Scam detection: money/gift/UPI/crypto requests flagged with a warning to the receiver.
- Rate limits: messages to new connections, connection requests, calls.
- Trust Level gates (see social-systems.md).
- No coin gifting or trading at launch.

## Moderation workflow
1. Report filed with category and evidence (chat log, match ID, call metadata).
2. Auto-actions for high-confidence cases (e.g., temp mute).
3. Review queue in admin console (T-09), SLA targets set before launch.
4. Actions: warning, mute, feature ban (no dating/calls), temp ban, permanent ban, device ban.
5. Appeals path.

## Privacy & data
- Login with Google; no phone number at signup.
- Selfie checks: store the result (pass/fail, age estimate band), not the raw selfie, beyond what the provider needs.
- Precise location never collected; region only.
- Retention (D-109, D-138): chats kept while the connection exists and at most 180 days; read notifications 30 days; reports and evidence kept 180 days after the account is deleted (longer only if the law requires); account deletion removes personal data except what the law requires.
- Phone permissions (D-1208, D-1209): **notifications** are asked for only when a date check-in is set; the **camera** only when the player switches on Avatar video in a call. Camera pictures never leave the on-phone plugin (only head-turn numbers do) and nothing is stored. Play's Data safety form: camera used on the device only, not collected or shared.
- Privacy policy, terms, community guidelines written before closed beta.

## India-specific (verify with counsel)
- **Digital Personal Data Protection Act, 2023** and its Rules: consent notices, purpose limitation, data principal rights, breach reporting.
- **IT Rules, 2021**: grievance officer, complaint handling timelines.
- **Online gaming law (2025)**: AFTERHOURS must not be an online money game — coins are not redeemable for money, not transferable, and nothing of monetary value can be won.
- GST on digital sales.

## Google Play
- Content rating via IARC questionnaire (realistic violence + user interaction + dating features → mature rating).
- Comply with user-generated content and dating-related policies (reporting, blocking, moderation, age gating).
- Play Integrity API for account protection.

## Global later
GDPR (EU/UK), US state privacy laws, App Store guidelines (iOS), regional age-assurance laws.
