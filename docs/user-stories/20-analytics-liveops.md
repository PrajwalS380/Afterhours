# Epic 20 — Analytics & Live Ops (LIVE)

### LIVE-001 — Core analytics events
As the owner, I want key events tracked so that I can see what players enjoy.
- Priority: P0 · Stage: 2
- AC:
  - Install, tutorial steps, match start/end, extraction, connections sent/accepted, dates, purchases.
  - Only with analytics consent; no chat content; pseudonymous IDs.
  - *(Agent B, B-10: server side done — `track` with consent (the analytics tick on the consent screen, default off), whitelisted events, daily counters; `analytics_day` for admins (D-117).)*

### LIVE-002 — Retention dashboard
As the owner, I want D1/D7/D30 retention and funnel views so that I know if the game works.
- Priority: P1 · Stage: 4
- AC:
  - Self-hosted or free-tier tool within budget; viewable on phone.

### LIVE-003 — Safety metrics
As the owner, I want reports per 1,000 matches and response times so that I know if people feel safe.
- Priority: P0 · Stage: 3
- AC:
  - Dashboard in admin console.
  - *(Agent B, B-11: numbers ready — `mod_metrics {day}` (reports per 1,000 matches, by reason, hours to first action, actions, appeals) (D-119).)*

### LIVE-004 — Remote config
As the owner, I want to change tuning and events without an app update so that live ops are fast.
- Priority: P1 · Stage: 4
- AC:
  - Server-driven config with versioning and rollback.
  - *(Agent B, B-10: server side done — `config_get`, admin `config_set` / `config_rollback`, last 10 versions (D-118).)*

### LIVE-005 — Limited-time events
As a player, I want special weekend events so that there's always something new.
- Priority: P2 · Stage: 5
- AC:
  - Event framework: modifiers, rewards, schedule.
  - *(B-25, server: events in remote config with schedule, modifiers, event challenges and cosmetic rewards (D-135).)*

### LIVE-006 — Seasons framework
As the owner, I want seasons with a start/end, pass and rank reset so that the game refreshes regularly.
- Priority: P1 · Stage: 5
- AC:
  - Season config, pass track, soft rank reset job.
  - *(B-25, server: season config, season id on every match, soft hidden-rating reset at the first match of a new season; pass track later (G4) (D-135).)*

### LIVE-007 — Feature flags
As the developer, I want feature flags so that risky features roll out gradually.
- Priority: P1 · Stage: 3
- AC:
  - Per-user/percentage flags; kill switch for calls and dating features.
  - *(Agent B, B-10: server side done — flags with percentage, named users and kill switch; `socFeatureOn()` for server code (D-118).)*
