from common import auto
NUM, SLUG, TITLE = 88, "ambience-indian-city-night", "Ambience of an Indian city at night"
CORE = r"""
## 88.1 Layers
Base bed per district (traffic hum, sea, crowd murmur), spot emitters (tea stall kettle and glasses, radio playing faintly
from a window, pressure cooker whistles at 21:00, dogs barking, crows at dawn, temple-like bells far away — generic, local
train horns and rail clatter, autorickshaw engines, bike horns, vendors' calls in Hindi/Hinglish, AC units humming, ceiling
fans, water dripping, rain on tin/cloth/plastic), time-of-day curves (busy at 20:00, quiet at 03:00).
## 88.2 Weather
Rain layers by surface around the listener; thunder; wind in wires.
## 88.3 Sources
Field recordings from CC0/Sonniss libraries; a paid Mumbai field-recording day later (Ch 99).
"""
def appendices(ctx):
    return auto(ctx, "Ambience", 0.0, "layer coverage", "fewer spot emitters",
                "Places it adds have district beds, spot emitters and time/weather curves")
