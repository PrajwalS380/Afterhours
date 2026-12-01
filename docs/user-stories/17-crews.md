# Epic 17 — Crews (CRW)

### CRW-001 — Create & join crews
As a player, I want to create or join a crew so that I have a regular group.
- Priority: P1 · Stage: 4
- AC:
  - Up to 30 members; open / request / invite-only; name and emblem filtered.
  - *(Agent B, B-16: server side done — `crew_create/get/join/requests/request_respond/invite/invite_respond/leave` (D-125).)*

### CRW-002 — Crew roles
As a crew leader, I want roles (leader, officer, member) so that we can manage the crew.
- Priority: P1 · Stage: 4
- AC:
  - Permissions for invite, kick, edit; leadership transfer.
  - *(Agent B, B-16: server side done — `crew_role`, `crew_kick`, `crew_edit`, `crew_make_leader` (D-125).)*

### CRW-003 — Crew chat
As a crew member, I want a crew chat so that we can plan sessions.
- Priority: P1 · Stage: 4
- AC:
  - Group chat with filters, mute, report.
  - *(Agent B, B-16: server side done — `crew_chat_send`, `crew_chat_history` with the chat safety rules (D-110, D-125).)*

### CRW-004 — Crew challenges & XP
As a crew, we want shared weekly challenges so that we play together.
- Priority: P2 · Stage: 5
- AC:
  - Crew XP, crew level, cosmetic rewards.

### CRW-005 — Crew Hideout
As a crew, we want a shared hideout so that we have our own space.
- Priority: P2 · Stage: 6
- AC:
  - Customizable decor; hangout instance; host crew parties.

### CRW-006 — City Takeover
As a crew, we want to fight for districts across a season so that crews have long-term goals.
- Priority: P2 · Stage: 7
- AC:
  - Territory map updated by crew results; season rewards.
