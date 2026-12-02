from common import auto
NUM, SLUG, TITLE = 86, "audio-architecture-mixing", "Audio architecture and mixing"
CORE = r"""
## 86.1 Buses
Master → (Weapons, Impacts, Footsteps/Foley, Vehicles, Ambience, Weather, Voices, UI, Music). Sidechain ducking: weapons
duck ambience/weather slightly; voices duck music.
## 86.2 Loudness targets
Mix to −16 LUFS integrated for phone speakers (with a "headphones" mode at −23 LUFS and wider dynamics).
## 86.3 Voice limits
Max simultaneous voices: low 24, medium 32, high 48, ultra 64; priority: own weapon > nearby gunshots > footsteps >
voices > vehicles > ambience.
## 86.4 3D audio
Distance attenuation curves per category, air absorption (high frequencies drop with distance), HRTF-like panning on
headphones, mono-safe on speakers.
## 86.5 Fairness
Positional cues are equal on speakers and headphones in direction information (on-screen sound indicators exist, built).
"""
def appendices(ctx):
    return auto(ctx, "Audio mix", 0.0, "voice count", "fewer voices, same priorities",
                "Sounds it adds use the buses, loudness targets and priorities")
