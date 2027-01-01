# Dev server setup — from your phone (OPS-006)

Goal: a free Oracle Cloud server running the AFTERHOURS dev stack, reachable at `https://<your-name>.duckdns.org`.
You do steps A–E once, in your phone browser. Everything else is automated: the **Deploy dev server**
workflow (OPS-007) runs `infra/setup.sh` on the server, which installs Docker, opens the server's firewall,
keeps DuckDNS updated and generates every password on the server itself.

Cost: **₹0** (Oracle Always Free + DuckDNS). Don't upgrade the Oracle account to Pay-As-You-Go (D-25).
Tip: in Chrome, tick **⋮ → Desktop site** for the Oracle console; it is much easier to use that way.

---

> **Status (D-31):** postponed — Oracle declined the owner's debit card (Oracle effectively needs a credit card in India; RuPay never works).
> Revisit before Stage 1 playtests. The scripts work on any Ubuntu 24.04 server, so a different provider only changes steps B–D.

## A. DuckDNS name (about 2 minutes)
1. Open **duckdns.org** → sign in with **GitHub** or **Google**.
2. Under *sub domain*, type a name (e.g. `afterhours-dev`) → **add domain**. Your address is now `afterhours-dev.duckdns.org`.
   (It points nowhere yet. The server updates it automatically later.)
3. Copy the **token** shown at the top of the page. Keep it private.

## B. Oracle Cloud account (about 10 minutes)
1. Open **oracle.com/cloud/free** → **Start for free**.
2. Country: **India**. **Home region: India West (Mumbai)** or **India South (Hyderabad)**.
   ⚠️ The home region can never be changed, and free ARM servers only run in the home region.
3. Card check: Oracle places a small temporary hold that is released. Credit cards work more reliably than debit cards.
4. Stay on the **Free Tier**. If Oracle offers "Upgrade to Pay As You Go", say no (D-25).

## C. Create the server (about 5 minutes)
Menu (☰) → **Compute** → **Instances** → **Create instance**.

| Setting | Choose |
|---|---|
| Name | `afterhours-dev` |
| Image | **Change image** → **Ubuntu** → **Canonical Ubuntu 24.04** |
| Shape | **Change shape** → **Ampere** → **VM.Standard.A1.Flex** → **2 OCPUs**, **12 GB** memory (shows *Always Free-eligible*) |
| Networking | Create a new virtual cloud network + **public subnet**; **Assign a public IPv4 address: ON** |
| SSH keys | **Generate a key pair for me** → tap **Save private key** (downloads a `.key` file — keep it safe) |
| Boot volume | Leave the default |

Tap **Create**. When the instance shows **Running**, copy its **Public IP address**.

> **"Out of capacity for shape VM.Standard.A1.Flex"** is common for free ARM servers. It is not your fault:
> try again later (early morning often works), or pick another *availability domain* if your region has more than one.

## D. Open the ports in Oracle's cloud firewall (about 3 minutes)
On the instance page: **Primary VNIC** → click the **subnet** → **Security** (or *Security Lists*) → **Default Security List** → **Add Ingress Rules**. Add three rules:

| Source CIDR | IP protocol | Destination port | Why |
|---|---|---|---|
| `0.0.0.0/0` | TCP | `80` | free HTTPS certificate |
| `0.0.0.0/0` | TCP | `443` | the app ↔ backend (HTTPS) |
| `0.0.0.0/0` | UDP | `7777-7780` | the app ↔ game servers (rooms, and the two islands of Kaalvansh) |

SSH (port 22) is already open by default. Don't open anything else.

## E. Tell GitHub about the server (about 3 minutes)
GitHub → this repo → **Settings** → **Secrets and variables** → **Actions**.

**Secrets** tab → **New repository secret** (three times):

| Name | Value |
|---|---|
| `DEPLOY_HOST` | the server's public IP from step C |
| `DEPLOY_SSH_KEY` | the **whole** contents of the `.key` file from step C, including the `-----BEGIN…` and `-----END…` lines (open the file in a text-editor app and copy everything) |
| `DUCKDNS_TOKEN` | the token from step A |

**Variables** tab → **New repository variable**:

| Name | Value |
|---|---|
| `AH_DOMAIN` | your full DuckDNS name, e.g. `afterhours-dev.duckdns.org` |

That's it. Tell Claude when this is done.

## F. First deploy and test
1. GitHub → **Actions** → **Deploy dev server** → **Run workflow**.
   It installs everything on the server, starts the stack and runs a real sign-in + game-server ping against it.
2. From now on every PR's APK is built with `https://<AH_DOMAIN>` as its server.
   Install the newest APK → tap **Connect to dev server** → you should see *Signed in* and a **ping** in ms.
   That is the **Stage 0 exit test**.

---

## Day to day
- **Every merge to `main` deploys automatically.** The run's summary shows which release is live and the result of the outside test.
- **Something broke?** Actions → **Rollback dev server** → **Run workflow** (empty = previous release).
- A release that fails to start is rolled back automatically; you'll see a red deploy run.

## If the server is lost or you want a fresh one
Oracle may reclaim an idle free server (D-25). Rebuilding takes about 10 minutes and needs no code changes:
1. Repeat **C** and **D** (new server, same three firewall rules).
2. Update the `DEPLOY_HOST` secret with the new IP (and `DEPLOY_SSH_KEY` if you generated a new key).
3. Run **Deploy dev server**. DuckDNS is re-pointed automatically.

New passwords are generated on the new server. Dev accounts and data from the old server are gone,
which is fine in Stage 0. Nightly backups come with OPS-013 once there is data worth keeping.

## Where the secrets live
| Secret | Where | Who can read it |
|---|---|---|
| Database password, Nakama keys, game-server token, admin console login | `/opt/afterhours/.env` **on the server only** (created by `infra/setup.sh`, file mode 600) | someone logged in to the server |
| SSH private key, DuckDNS token | GitHub encrypted secrets (and your phone's download) | GitHub Actions only |
| Nakama "server key" | inside every APK, on purpose | anyone (it is not a secret, see `game/core/backend_config.gd`) |

## Make yourself a moderator (D-127)
Moderator tools (in the app: **More → Moderator tools**) only work for user ids listed in `AH_ADMIN_IDS`. Ids are not secret.
1. Open the app, sign in, and go to **More**. Copy "Your player id".
2. On the server, add one line to `/opt/afterhours/.env`: `AH_ADMIN_IDS=<your id>`. For more than one person, separate the ids with commas.
3. Run **Actions → Deploy dev → Run workflow** again. The new setting is used once the server restarts.

Nobody else becomes a moderator unless you add them here.

## Account deletion page for the Play Store (ACC-009, D-1028)
Google Play asks for a web link where people can delete their account without the app. The server already has one:
`https://<your DuckDNS name>/delete-account`. It shows the in-app steps and what is deleted and kept.
1. Pick an email address for deletion requests (not your personal one if you can avoid it).
2. On the server, add one line to `/opt/afterhours/.env`: `AH_DELETION_CONTACT=<that email>`. It is not a secret.
3. Run **Actions → Deploy dev → Run workflow** again, then open the link on your phone to check it.
4. When you fill in the Play Console's "Data safety" form, paste the link as the account deletion URL.

Until you set the email, the page only shows the in-app steps. Requests that come by email: check the username, reply from
the same address, then delete the account in **More → Moderator tools → Deletion** within 7 days. It does the same clean-up as deleting in the app.

## Optional: Nakama admin console
The console is never exposed to the internet. To open it from your phone you need an SSH tunnel
(e.g. with **Termux**: `ssh -i afterhours.key -L 7351:127.0.0.1:7351 ubuntu@<IP>`, then open `http://localhost:7351`).
The login is in `/opt/afterhours/.env` on the server (`NAKAMA_CONSOLE_USER` / `NAKAMA_CONSOLE_PASSWORD`).
Claude can walk you through this when it is needed.
