# server/src/social — Agent B's code

Social features (profiles, connections, chat, …). Define every RPC/hook as a **top-level named function** here,
then register it inside the `AGENT B BLOCK` in `server/src/main.ts` (directly in `InitModule`; Nakama can't find
functions registered from a helper function). `test/module.test.js` checks this rule.
