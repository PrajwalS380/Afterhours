from common import auto
NUM, SLUG, TITLE = 92, "music-follows-action", "Music that follows the action (never passive listening)"
CORE = r"""
## 92.1 Rule (D-94)
Music is never an activity to sit and listen to. It supports action: tension stingers at the midnight bell, combat
intensity layers, the LAST CALL siren theme, dawn relief cue.
## 92.2 System
Layered stems that fade in/out by game state (calm, alert, combat, chase, LAST CALL); diegetic radios in the world play
fictional short tracks quietly.
## 92.3 Sources
Royalty-free/commissioned music only (licence recorded); no copyrighted songs.
"""
def appendices(ctx):
    return auto(ctx, "Music", 0.0, "state coverage", "same stems",
                "Moments it adds use state-driven music only, never passive listening")
