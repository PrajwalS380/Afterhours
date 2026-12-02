from common import auto
NUM, SLUG, TITLE = 91, "voices-callouts-dialogue", "Voices, callouts and dialogue (Hinglish, Hindi, English)"
CORE = r"""
## 91.1 Voices
Player callouts (enemy spotted, reloading, need help) in Hinglish/Hindi/English, several voice types; NPC barks (vendors,
police, guards, Syndicate); story voices (Meera/Kabir).
## 91.2 Production
Volunteer voices or approved TTS at first (owner decision), later paid voice actors (Ch 99). Scripts in translation files
(UX-007).
## 91.3 Safety
Player voice chat (if added) follows safety rules; callouts never include insults.
"""
def appendices(ctx):
    return auto(ctx, "Voices", 0.0, "line coverage", "same lines",
                "Characters it adds have callouts/barks in the three languages")
