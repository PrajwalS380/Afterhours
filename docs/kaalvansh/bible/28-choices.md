# 28. Technical choices and why

Each choice can be changed. "Look again when" says what would make us do that.

| # | Choice | Instead of | Why | Look again when |
|---|---|---|---|---|
| A1 | Server decides everything | Trusting phones | Theft and money make cheating worth it | Never |
| A2 | Godot now, a fair look-off early | Deciding by opinion | Free, builds from a phone, text files | Look-off result |
| A3 | Nakama for accounts, friends, storage, purchases | Own backend; Firebase; Supabase | Already runs with about 670 of our calls; open source; hosts anywhere | Over 50,000 at once |
| A4 | PostgreSQL | MongoDB, MySQL | Nakama needs it; strict money records | Never for money |
| A5 | One process per island | One big world server | A crash hurts 50 people and not everyone; easy to grow | Islands over 100 people |
| A6 | 30 steps a second | 20 or 60 | 60 wouldn't fit with 50 people and residents | Faster cores |
| A7 | UDP with DTLS | WebSocket | Late packets are useless in a fight | Networks that block UDP get a slower backup way |
| A8 | Cases built ahead | Built at the moment of need | Proof can take up to a second | – |
| A9 | Keyed one-to-one mixing for case numbers | Random plus "have we used it?" | Can't repeat even when the check is broken | – |
| A10 | Everything saved as events and a snapshot | Only a snapshot | Undo, disputes, "who robbed me" | – |
| A11 | Items as data with a strict form | Code for each item | A thousand items without a new app | – |
| A12 | Plugs with one shared test per kind | Direct calls | Owner's rule | – |
| A13 | One region (Mumbai) first | Many | Cost and full islands | 1,000 at once outside India |
| A14 | Containers with a plain list of parts | Kubernetes from day one | One small server is enough and free | Over 30 islands at once |
| A15 | Feature flags with kill switches | New app to switch off | Minutes instead of days | – |
| A16 | No separate microservices early | Many small services | A small team can't run twenty | A part needs its own speed |
| A17 | Offline solo with later check | Always online | Trains, tunnels, poor areas | – |
| A18 | Our own voice relay, later LiveKit | Paid voice from the start | ₹0 now | Over 500 voices at once |
| A19 | Phone-made recordings and our own tools for art | Bought packs | Ours, unique, free | Owner approves a budget |
| A20 | Numbers live in settings files with limits | Numbers in code | Tuning without release | – |

## How the plugs stay honest
1. One interface for each kind, as small as possible.
2. One shared test file. Every company's plug runs it nightly in its free test mode.
3. No company's words leave its plug: no "Razorpay order" anywhere else in the code.
4. Our own ids everywhere. Theirs are stored beside.
5. A **shadow mode**: the new company gets copies of real requests, and answers are compared before switching.
6. Switching back is always one setting.

| Kind | Now (free) | Test double | Ready next |
|---|---|---|---|
| Host | Oracle free, or any Docker machine | GitHub Actions | AWS, Google, Azure, Hetzner, E2E |
| Database host | Same machine | In CI | Neon, RDS, Cloud SQL, Aiven |
| Files | Cloudflare R2 (10 GB free) | Folder on disk | S3, GCS, Azure Blob, Backblaze |
| Sign-in | Google | Test user | Apple, phone, email |
| Push | Firebase | Printed to log | Apple directly, OneSignal |
| Payment | None (play money) | Fake company with 14 kinds of failure | Google Play, Razorpay, Apple, Cashfree, PhonePe, Stripe |
| Voice | Own relay | Echo room | LiveKit, Agora |
| Errors | Sentry free | Log | Bugsink, GlitchTip |
| Numbers | Own tables, Grafana | File | ClickHouse, PostHog |
| Text safety | Own rules | – | A paid checker |
| Mail | None | Log | SES, Resend |
| Maps of the real world | None, on purpose | – | – |
