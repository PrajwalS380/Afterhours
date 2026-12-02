from common import auto
NUM, SLUG, TITLE = 95, "police-guards-squad-ai", "Police, guards and squad AI"
CORE = r"""
## 95.1 Police AI
Responds to crimes by priority; searches last known positions; sets roadblocks; calls backup; arrests rather than kills
when possible; respects surrender.
## 95.2 Guards
Patrol routes with timings (heists), suspicion meters (DR-040), alarm raising, investigate noises.
## 95.3 Squads
Syndicate squads (DR-039): flank, suppress, overwatch, retreat; Hinglish callouts.
## 95.4 Tech
BotBrain (InputCommands only, T-21) with role behaviours; server-side.
"""
def appendices(ctx):
    return auto(ctx, "Security AI", 0.03, "behaviour realism", "same AI (server)",
                "AI it adds uses BotBrain roles with search, suspicion and tactics")
