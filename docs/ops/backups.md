# Backups (OPS-013)

**What happens by itself:** every night at **03:17** (server time) the server saves an **encrypted** copy of the whole
database (all accounts, connections, chats, coins…). It keeps the last **14 nightly** and **8 weekly** (Sunday) copies
in `/opt/afterhours/backups`. Cost: ₹0. It's set up by `infra/setup.sh`, so every deploy keeps it working.

**What this protects against:** a bad update, a bug that deletes data, a mistake. **Not yet:** losing the whole server
(the copies are on the same disk). For that, add the free off-server copy below before real players join.

## 1. Save the backup key (once, important)
The copies are locked with a key that exists only on the server. If the server is ever lost, off-server copies are
useless without it. Save it in your password manager:
1. Open Termux on your phone and log in: `ssh -i afterhours.key ubuntu@<server IP>`
2. Run `sudo cat /etc/afterhours/backup.key` and copy the line into your password manager.
3. Never paste it into a chat (not even to Claude).

## 2. Check a backup works (once a month)
On the server: `sudo afterhours-restore test`
It loads the newest copy into a throwaway database and prints something like
`RESTORE TEST OK: nakama-20261201-0317.dump.enc → 42 accounts, 1830 stored records.` Players notice nothing.

## 3. If you ever need to roll back the data
`sudo afterhours-restore apply /opt/afterhours/backups/daily/<file>` — it asks you to type `RESTORE`, stops the game
backend for a minute, replaces **all** data with that night's copy and starts it again. Ask Claude first if unsure.

## 4. Optional: free off-server copy (do before the closed beta)
Free choices: **Cloudflare R2** (10 GB free) or **Oracle Object Storage** (20 GB in Always Free). Both may ask for a
card at sign-up; stay inside the free limits (our backups are a few MB each). When you're ready, Claude will give
you the exact steps: you create the storage, then put a small `/etc/afterhours/backup-upload.sh` on the server that
uploads the file it's given. Until then, `afterhours-backup` simply skips the upload.

The log of every nightly run: `/var/log/afterhours-backup.log`.
