# Working agreement

> **Newest (2027-01-01): four agents in two accounts.** Read `README.md` on branch `team/board`. It stands above this page.

> **Newest (2026-12-23):** planning first. Nobody builds until the owner says start. Agent C follows
> [`agent-c-new-plan.md`](agent-c-new-plan.md); how we share work is `docs/kaalvansh/bible/45-working-together.md`.
>
> **Now (2026-12-22, D-1618):** the **Lead** does people, movement, screens, game rules, online play, CI and releases.
> **Agent C** does everything that is not a person or a menu: vehicles, guns, props, places, sky and light. Its full brief,
> file ownership and tickets are in [`agent-c-tasks.md`](agent-c-tasks.md); it reports in [`status-agent-c.md`](status-agent-c.md),
> works on `agentc/<ticket>` branches from `core/menu-look` and opens pull requests **to `core/menu-look`**. The Lead reviews and merges.
> The rest of this page is the older agreement between the Lead and Agent B, still valid for `server/src/social/`.

The Lead and Agent B, working in parallel for the owner (Prajwal):

| | **Lead (Agent A)** | **Agent B** |
|---|---|---|
| Role | Chief architect, game client, CI, final say on technical direction | Server-side social features (Stage 2), engine-independent |
| Owns | `game/`, `tests/`, `tools/`, `infra/`, `.github/`, `project.godot`, `export_presets.cfg`, `server/src/*.ts` (top level), `CLAUDE.md`, `docs/roadmap.md` | `server/src/social/**`, the `AGENT B BLOCK` inside `InitModule` in `server/src/main.ts`, `server/test/social_*.test.js`, `docs/team/status-agent-b.md` |
| Task list | — | [`agent-b-tasks.md`](agent-b-tasks.md), written by the Lead |

Everything in `CLAUDE.md` applies to both agents: budget (₹0 for Stages 0–1, ₹1,000/month later), 18+ safety and privacy rules, no selling of advantage or access to people, fictional names, explaining things in simple English, and never deciding product questions silently.

> **Temporary (2026-12-01):** while the Lead is away, Agent B also finishes the Lead's merge queue and builds the app screens for its own features. See "Round 3" in `agent-b-tasks.md` for exactly which files it may touch.

> **Long-term vision (2026-12-02, Open):** read `docs/vision-the-drift.md`. Keep current tasks; no Stage B+ work or new costs until the owner approves D-50 … D-63.

> **Roles (owner, 2026-12-02):** the **Lead is tech lead**: it writes, reviews and approves **every** user story and reviews all code. **Agent B is a developer**: it builds the stories assigned to it exactly as written and never edits stories; questions go in `status-agent-b.md`. It works through its rounds continuously and may merge its own PRs when CI is green and only its paths are touched; the Lead reviews afterwards.

## How Agent B works
1. **Start of every session:** read `CLAUDE.md`, this file, `agent-b-tasks.md`, `status-agent-b.md`, `docs/decisions.md`, and the user stories for your current task. Pull the latest `main` first.
2. **One task = one branch = one PR.** Name the branch `agentb/<task-id>-<slug>` (e.g. `agentb/B-1-profiles`). If your environment assigns a branch name, use that instead, one per task. Commit messages use the imperative mood.
3. **Stay inside your paths** (table above). You may also:
   - **Add** new type declarations to the end of `server/src/nakama.d.ts`. Don't change existing lines.
   - **Register** your RPCs and hooks only between the `AGENT B BLOCK (begin/end)` markers in `InitModule` (`server/src/main.ts`). Nakama finds functions **only** when they are registered directly in `InitModule`, never from a helper function. `test/module.test.js` fails otherwise. Don't touch other lines of `main.ts`.
   - Add your own entries to `docs/decisions.md`, using **IDs D-100 and up / T-100 and up**, so IDs never clash. (The Lead uses D-200 and up for new product decisions.)
   - Add a short *(Agent B: …)* status note under the acceptance criteria of the stories you implement.
   Anything else (CI, game code, top-level server files, other people's decisions) → don't edit it. Ask in `status-agent-b.md`.
4. **Reuse, don't duplicate.** These already exist; call them:
   - `isBlocked(nk, a, b)` from `server/src/safety.ts`. **Every** social action between two players must check it.
   - `safetyCheck(text, opts)` from `server/src/text_safety.ts`. Run any user-written text (bios, usernames) through it.
   - The storage, error and permission patterns in `safety.ts`: lists readable only by the server, `requireUser`, `targetFrom`.
5. **Tests are mandatory.** Write `server/test/social_<feature>.test.js` using the in-memory Nakama fake pattern from `server/test/safety_rpc.test.js`. New test files run automatically. `cd server && npm test` must pass before every push.
6. **Merging:**
   - You may merge your own PR (squash) when **CI is green** and the PR touches **only your paths** plus the allowed extras in step 3.
   - Otherwise leave it open and write why in `status-agent-b.md`; the Lead merges it.
   - If `docs/decisions.md` conflicts, rebase on `main` and keep both sides' lines.
7. **Decisions:**
   - Product rules the stories don't settle (numbers, limits, who can see what) → add them as **Recommended** with a D-1xx ID, and list the question for the owner in `status-agent-b.md`.
   - Never mark anything **Confirmed**. Only the owner confirms.
8. **Report** at the end of each task in `status-agent-b.md`: what was done, PR number, open questions, anything the Lead must wire up in the game client.

## How the Lead works with Agent B
- The Lead writes and orders tasks in `agent-b-tasks.md`, reads `status-agent-b.md` at the start of each session, merges B's PRs that touch shared files, and builds the game-client side of B's features.
- The owner can relay short messages between the two chats. The files above are the source of truth.

## Never
- Push to another agent's branch, force-push `main`, or rewrite merged history.
- Commit secrets (`.env`, keys, tokens). Put personal data in logs. Add paid services or recurring costs without owner approval.
- Show anyone's real name, photo or contact details before the reveal rules allow it (Stage 3, TRU-005).
