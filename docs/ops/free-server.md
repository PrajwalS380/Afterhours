# The free server with one command (LB-7)

Everything Kaalvansh needs on one small Ubuntu 24.04 machine: the brain (accounts, purse, rooms), two servers for rooms,
the island where people walk together and the shared survival nights. Cost: ₹0 on a free machine. No account is made here:
the machine and its name must be there first, steps A to E of [oracle-setup.md](oracle-setup.md).

## For the owner, on the phone
1. Do steps A to E of `oracle-setup.md` once.
2. At the provider's firewall the third line is UDP **7777-7780** (not 7777-7778).
3. GitHub → Actions → **Deploy dev server** → Run workflow. That is the one command; the same again is an update.
4. Something is wrong: **Rollback dev server** → Run workflow.

## From a computer
```
export DEPLOY_HOST=<address> SSH_KEY_FILE=<key> AH_DOMAIN=<name>.duckdns.org
tools/deploy/free_server.sh up              # from nothing to playing; later: an update
tools/deploy/free_server.sh back            # the release before runs again
tools/deploy/free_server.sh status
tools/deploy/free_server.sh backup          # saves the players' data now
tools/deploy/free_server.sh backup test     # opens the newest copy and counts what is in it
tools/deploy/free_server.sh check           # plays on it once, as a new phone
```
On the machine itself, as root: `DEPLOY_HOST=here`.

## Open doors
| Door | For |
|---|---|
| TCP 80, 443 | the brain, encrypted; 80 only to get the free certificate |
| UDP 7777, 7778 | rooms of friends |
| UDP 7779 | the island where people walk together |
| UDP 7780 | the shared survival nights |

Everything else is shut. The admin page answers only on the machine itself.

## What happens by itself
- **An update waits.** Nobody new is let in, a night that is played is played to its end (25 minutes at most), then the
  players' data is saved and the new release starts. About half a minute nobody can connect; phones play on alone meanwhile.
  The island where people walk together has no end, so it isn't waited for: phones there come back after it.
- **A bad release goes back by itself** when a game server doesn't open its door within a minute.
- **Backup** each night at 03:17, encrypted, 14 days and 8 weeks. Save its key once: [backups.md](backups.md).
- **Safety updates of the system** install themselves. One that needs a restart waits for 04:40 in India (23:10 UTC).
- **A server that dies** comes again in seconds.

## To leave something out
`COMPOSE_PROFILES=night,survive` in `/opt/afterhours/.env` says which islands run. Take one out, then deploy again.

## Tried
`DRY_RUN=1 tools/deploy/dry_run.sh` rehearses all of it on a throw-away machine: from nothing to playing, an update while
somebody plays, a broken release, going back, spoilt data brought back, servers killed. Not tried until there is a real
machine: the certificate, the name, the provider's firewall, an ARM processor.
