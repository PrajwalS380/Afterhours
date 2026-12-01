# Error reporting setup — from your phone (OPS-010)

Status: **optional, ₹0** (Sentry's free Developer plan). The game already contains the reporter;
it stays switched off until a DSN is configured.

1. Open **sentry.io** → sign up (GitHub or Google login is fine) → choose the free **Developer** plan.
2. Create a project → platform **Other** → name it `afterhours`.
3. Copy the **DSN** (Settings → Client Keys (DSN)); it looks like `https://abc123…@o123.ingest.sentry.io/456`.
   A DSN is not a password — it only allows *sending* reports — but keep it out of chat anyway.
4. GitHub → this repo → **Settings → Secrets and variables → Actions → Variables** → **New repository variable**:
   `SENTRY_DSN` = the DSN.
5. Every new APK reports script/engine errors automatically. For the game server, add the same value as
   `SENTRY_DSN=` in `/opt/afterhours/.env` (Claude can do this in the deploy when the server exists).

**What is sent:** build number, platform, quality tier, error message and where in the code it happened.
**Never sent:** player names, chat, device ids, positions, anything a player typed (safety-and-compliance.md).
At most 20 reports per session; repeated errors are sent once.
