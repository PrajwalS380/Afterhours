# Plan for every open gap (2026-12-11, D-1173)

The owner asked for a plan for every gap and open question, written into the stories, and then built.
This page is the whole list. Each story file also has a **Gap plan** section with its own part.

## How gaps are sorted

| Kind | What it means | What happens now |
|---|---|---|
| **Build** | Only code is missing. Costs ₹0. | The Lead (or Agent B, for `server/src/social/`) builds it now. |
| **Ready, off** | Code can be built, but it needs a key, an account or an approval from the owner to switch on. | Build everything, keep it **switched off** (hidden button, empty config). The owner only has to paste a key or say yes. |
| **Owner** | Needs money, a legal step or a choice only the owner can make. | Write down a clear recommendation (Recommended in `docs/decisions.md`) and prepare everything around it. Nothing is spent. |
| **Phone check** | Needs a real mid-range phone. | A **Device check** screen in the app measures it on the owner's own Android phone and makes a short report to paste back. |
| **Later stage** | The story belongs to Stage 4–7 on purpose. | Keep a short plan in the story. Start only the ₹0 groundwork that helps today. |

Rule for all of them: no recurring cost is added without the owner's yes (D-02). Anything that would cost money is
marked **(cost)** below.

## The list

### Build now (₹0)

| Story | Gap | Plan | Who |
|---|---|---|---|
| HUB-001 AC2, GFX-003, DATE-006 AC4 | Measured on a real mid-range phone | **Device check** screen (Settings → Device check): measures lobby load time, average and 1%-low frame rate in the Night Market, a date spot and the Harbour, memory and battery temperature if the phone reports it. Shows pass/fail against the budgets and a "Copy report" button. The owner runs it once on their phone and pastes the report into chat. | Lead |
| AVA-008 | Outfit loadouts | 3 free outfit slots (combat, date, crew), one tap to wear, kept on the account. Client: wardrobe tabs + quick switch. Server: store the 3 recipes with the avatar recipe (AVA-010). | Lead (client), Agent B (storage RPC, B-40) |
| ECO-011 | Purchase history | Account → Purchases: every coin purchase and item bought, refunds marked, in the data export. Server reads the coin ledger that already exists. **Built (D-1183)**; B-41 only adds it to the server export. | Lead |
| DATE-012 | Date check-in | "Check on me in 30/60/90 min" before a date; a quiet "Are you okay?" card at that time with "I'm fine" / "Get help". Help screen with Indian helplines works offline. **No location** is ever tracked. A trusted contact is a name + number kept **only on the phone**. **Built (D-1175); reminder with the app closed built too (D-1208, AfterhoursPhone plugin).** | Lead (all on the phone; no server needed) |
| CRW-004 | Crew challenges and crew XP | Crew XP from members' match results, crew levels, weekly challenges with cosmetic rewards only, none asking for social actions. **Built (D-1184).** | Lead |
| ECO-008 | Date-spot themes and couple outfits | Cosmetic-only themes for date spots and matching outfits; every spot works fully without them; both partners see them; never "your partner should buy". Store items + date-spot look. **Looks built (D-1187)**; items are B-43. | Lead (looks), Agent B (items, B-43) |
| MM-001, MM-006 | Ping as a factor, best region | The phone pings each region from a server list (one region today), shows the ping, picks the best, falls back when a region is empty. The matchmaker prefers pairs on the same region. With one region this changes nothing until Stage 4, but it is ready. | Lead (client + `server/src/matchmaking.ts`) |
| OPS-015 | Dev and prod kept apart | Build flavours: debug builds talk to dev, release builds always to prod; separate secrets per environment in deploy workflows; a test that a release build can't point at dev. **Prod server itself = cost** (see OPS-016). | Lead |
| OPS-003 | Release AAB with signing | Release workflow written and tested with a throwaway key; it runs only when the owner adds the real signing secrets. | Lead (Ready, off) |
| SYS-W11 | Riding the train | Stations on the line; get on and off at stations only; the ride is a short scene, not free roam. **Built (D-1185).** | Lead |
| SYS-C1 | Drift sound | Low rumble, distant sirens (slow), falling rubble — quiet with reduced motion. **Built (D-1182).** | Lead |
| SYS-C4 | Each World's own weather in matches | The allocator passes the World's region weather to the match server (server: `--weather` already exists). **Built (D-1188).** | Lead |

### Ready, off (code built, owner switches on)

| Story | Gap | Plan | Owner's one step |
|---|---|---|---|
| ACC-002 | Google sign-in button | Button + Android sign-in plugin wrapper, hidden while no client ID is set. Server part exists (#111). | Create the Google OAuth client IDs (free) and paste them into the project settings. |
| HUB-005, PHN-009 | Push notifications | Settings switch "Notifications on this phone", registration with the server (`push_register`, B-37 is built), Android FCM plugin wrapper. Off until set up. | Create a free Firebase project, add `google-services.json` as a CI secret, set the server key (guide: `docs/ops/push.md`). |
| PRO-004, SAF-008 | Dating gate (age check) | The gate flow with a provider slot: "Verify to use Dates" screen, status from the server, and a **manual review** fallback (an admin looks at the selfie and deletes it within 24 h). Provider stays empty. **Built off (D-1197, L-159).** | Choose a provider **(cost)** or approve the manual-review fallback (₹0, but takes admin time). Recommended: manual review for the closed beta. |
| TRU-007 | Photo storage | Upload, moderation queue and auto-delete built against a storage slot. Recommended slot: Cloudflare R2 free tier (10 GB free, no egress fees). **Built off (D-1198, L-160)**, stored in the game server's own database instead (₹0, no bucket needed). | Say yes to turning photos on. |
| OPS-012 AC5 | Content pack hosting | Built (#268). Recommended host: same R2 free tier. | Say yes to R2 free tier. |
| ECO-003, ECO-004, ECO-009 | Buying coins, refunds, regional prices | Google Play Billing wrapper, server receipt check and refund handling, all switched off. Price templates prepared. **Built off (D-1186)**; the Android plugin is still to build. | Buy Play Console near Stage 2 (one-time USD 25, **cost**), set up the merchant account, approve prices (G4). |

### Owner decisions (recommendations written, nothing spent)

| Story | Question | Recommendation |
|---|---|---|
| PHN-010 (D-18) | The phone's name | **Nightline** — fictional, short, fits the night theme. Used on every phone screen once confirmed. Ready: one line in `PhoneKit.app_name()` (D-1189). |
| GFX-007 (D-43) | Gate G1: is the realism good enough? | A side-by-side page from the look test and the latest renders; the owner says yes or names what's missing. |
| SAF-012 | Grievance officer and timelines | Fill the template page (name, email, address) — the law needs a real person. Timelines from the IT Rules: acknowledge in 24 h, resolve in 15 days; 72 h for takedown of intimate content. Ask a lawyer to confirm before launch. |
| OPS-006 | The live free VM | Create it when the first playtest is booked (guide `docs/ops/oracle-setup.md`). ₹0. |
| OPS-016 | Paid Mumbai server | Only at Stage 4 if the free VM is full; about ₹800–1,000/month, inside the ₹1,000 cap only if nothing else costs money. **(cost)** |
| PHN-004, DATE-002 voice, FUT-009 | Voice calls need a relay (TURN) server | Direct phone-to-phone voice first (free STUN), and a TURN relay on the same free VM only for calls that can't connect directly. ₹0 at playtest size. **Built off (D-1199, L-161)** with a simpler ₹0 route: the audio goes through our own Nakama server, so no STUN/TURN is needed. |
| D-1159 – D-1173 | The Lead's recent Recommended decisions | Listed in `docs/decisions.md`; each needs a yes or a change. |

### Realism (work through in order, after the Build list)

| Story | Gap | Plan |
|---|---|---|
| AVA-004, AVA-005, AVA-007, AVA-011 | Realistic people (SYS-W15) | One shared body (**built, D-1191**: a shaped skin in code), skin shader with detail toggle per tier (**built, D-1192**), 10+ hair-card styles (**built, D-1193**: 11), modular clothes on the shared skeleton, kept inside the people draw-call budget per tier. |
| AVA-012 AC4 | Faces at full strength | **Built (D-1195).** Review done: expressions read; nose, ears and a fuller neck added. Left: the owner's look on a phone. |
| LC-002 | The rest of the Harbour (SYS-W4) | All nine sectors are dressed; **review and lived-in detail built (D-1196)**. Left, **owner**: a denser layout along the roads (changes cover and sightlines). |
| PHN-001 AC3 | Realistic phone look | **Built.** D-1139 handset frame; the wallpaper is now a night skyline with lit windows and lens bokeh, the glass has a glare, a top sheen and darker edges, and the battery icon is drawn properly. Left: the owner's look on a phone. |
| DATE-002 AC4, DATE-006 AC3 | Date spots to the realism bar | **Built (D-1190).** Screenshot review of all four spots; fixes at the bonfire (moon, stars, moon path, waterline, fire bounce), market (bulbs, kettle, steam) and Ferris wheel (cabin beside the wheel, colours, stalls). Rooftop already passed. Left: the owner's look. |
| GFX-005 AC4 | Big maps loaded in parts (SYS-W3) | **Already built** (`CellLoader`/`CellGrid`, the Harbour streams its props in 100 m cells with baked impostors). Left: the AC1/AC2 numbers on the owner's phone, which the Device check screen measures. |

### Later stages (short plan kept, no build now)

| Story | Plan |
|---|---|
| PHN-005, PHN-006 | Avatar video call (Stage 5), real video (Stage 6) after voice works. **PHN-005 built switched off (D-1202):** face numbers through the voice room, voice-driven mouth and tap expressions; **on-phone head tracking built (D-1209)**, full expression tracking later (ML Kit in CI). PHN-006 stays Stage 6. |
| ECO-010 | Membership: write the evaluation only (what's in it, what is never in it: no advantage). **Built:** `docs/plans/membership-evaluation.md` (D-1201). Left: the owner's decision at G4. |
| FUT-006 Last Train | **Built vs bots (D-1204) and online in private rooms (D-1207):** the train stands still and the world moves past it on a timetable, so phones only share the server's clock. Left: B-54, phone frame check, a public queue later. |
| FUT-009 | **Built switched off (D-1203):** squad voice relayed by the game server (₹0), push-to-talk, strangers off by default. |
| FUT-007 | **Built vs bots (D-1205) and online in private rooms (D-1206).** Left: B-53, a public queue later. |
| FUT-010, FUT-012 | iOS, partner venues: Stage 6/7, no work now. |
| AVA-008 extra slots, OPS-015 prod | Covered above. |

## Order of work

1. Device check (unblocks 3 phone-only checks).
2. Outfit loadouts, date check-in, ping and regions, dev/prod split.
3. Ready-but-off: release signing, Google sign-in, push, dating gate, photo storage, billing. **Android plugins:** our own plugin and its build step exist now (D-1208: check-in reminders; D-1209: avatar head tracking). The sign-in, push and billing plugins follow the same pattern but need Google's libraries (Credential Manager, Firebase, Play Billing), which only the CI machines can download; they are written and tried together with the owner's accounts (Google client IDs, Firebase project, Play Console), because without those accounts they can't be tested at all.
4. Train stations, Drift sound.
5. Realism list.

Agent B's part is in `docs/team/agent-b-tasks.md` (B-40 to B-44).
