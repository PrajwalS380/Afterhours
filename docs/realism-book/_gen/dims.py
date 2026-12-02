"""Shared dimensions of the AFTERHOURS world, used by every chapter's generated appendices.

Every value here is a working target, not a guess: units are metres, lux, kelvin, linear albedo, ms.
Change a value here and regenerate the book (`python3 docs/realism-book/_gen/build.py`).
"""

# ---- Device tiers (D-65: full realism first, automatic fallback only) --------------------------------
TIERS = [
    # name, renderer, fps target, render scale, triangles in view, draw calls, max texture, shadow distance m,
    # shadow map, lights per object, rain particles, crowd agents visible, traffic cars, frame ms budget
    dict(name="low", renderer="Mobile", fps=30, scale=0.70, tris=150_000, draws=150, tex=512, shadow=25,
         shadow_map=1024, lights=4, rain=1500, crowd=12, cars=6, ms=33.3, gpu_ms=22, cpu_ms=14),
    dict(name="medium", renderer="Mobile", fps=30, scale=0.85, tris=300_000, draws=250, tex=1024, shadow=45,
         shadow_map=2048, lights=8, rain=4000, crowd=30, cars=14, ms=33.3, gpu_ms=24, cpu_ms=14),
    dict(name="high", renderer="Mobile", fps=45, scale=1.00, tris=500_000, draws=400, tex=2048, shadow=70,
         shadow_map=2048, lights=8, rain=8000, crowd=60, cars=24, ms=22.2, gpu_ms=16, cpu_ms=10),
    dict(name="ultra", renderer="Forward+", fps=60, scale=1.00, tris=900_000, draws=650, tex=4096, shadow=110,
         shadow_map=4096, lights=16, rain=16000, crowd=120, cars=40, ms=16.6, gpu_ms=12, cpu_ms=8),
]

# ---- City time phases (D-83) -------------------------------------------------------------------------
TIMES = [
    dict(t="20:00", phase="wake-up", sky_lux=3.0, sky_k=9000, street_on=1.0, windows=0.85, traffic=1.0, crowd=1.0),
    dict(t="21:00", phase="working night", sky_lux=0.5, sky_k=8000, street_on=1.0, windows=0.80, traffic=0.9, crowd=0.9),
    dict(t="22:00", phase="working night", sky_lux=0.3, sky_k=7500, street_on=1.0, windows=0.70, traffic=0.8, crowd=0.75),
    dict(t="23:00", phase="working night", sky_lux=0.2, sky_k=7000, street_on=1.0, windows=0.55, traffic=0.65, crowd=0.6),
    dict(t="00:00", phase="midnight event", sky_lux=0.15, sky_k=6800, street_on=1.0, windows=0.45, traffic=0.5, crowd=0.5),
    dict(t="01:00", phase="peak hours", sky_lux=0.12, sky_k=6600, street_on=1.0, windows=0.35, traffic=0.4, crowd=0.4),
    dict(t="02:00", phase="peak hours", sky_lux=0.10, sky_k=6500, street_on=1.0, windows=0.25, traffic=0.3, crowd=0.3),
    dict(t="03:00", phase="last run", sky_lux=0.10, sky_k=6500, street_on=1.0, windows=0.20, traffic=0.25, crowd=0.25),
    dict(t="03:17", phase="last call", sky_lux=0.10, sky_k=6500, street_on=0.6, windows=0.15, traffic=0.15, crowd=0.15),
    dict(t="04:00", phase="dawn", sky_lux=2.0, sky_k=12000, street_on=0.8, windows=0.20, traffic=0.3, crowd=0.2),
]

# ---- Weather states ----------------------------------------------------------------------------------
WEATHER = [
    dict(name="clear", rain_mm_h=0, wet=0.0, puddle=0.0, fog_m=2500, wind=2, lightning=0, haze=0.10),
    dict(name="humid haze", rain_mm_h=0, wet=0.15, puddle=0.0, fog_m=900, wind=1, lightning=0, haze=0.35),
    dict(name="drizzle", rain_mm_h=1.5, wet=0.45, puddle=0.15, fog_m=1200, wind=3, lightning=0, haze=0.25),
    dict(name="steady rain", rain_mm_h=6, wet=0.8, puddle=0.45, fog_m=700, wind=5, lightning=0, haze=0.35),
    dict(name="heavy rain", rain_mm_h=20, wet=1.0, puddle=0.75, fog_m=350, wind=8, lightning=0.2, haze=0.5),
    dict(name="monsoon storm", rain_mm_h=50, wet=1.0, puddle=1.0, fog_m=180, wind=14, lightning=1.0, haze=0.65),
    dict(name="after rain", rain_mm_h=0, wet=0.7, puddle=0.6, fog_m=800, wind=2, lightning=0, haze=0.3),
    dict(name="sea fog", rain_mm_h=0, wet=0.3, puddle=0.1, fog_m=120, wind=3, lightning=0, haze=0.9),
]

# ---- Districts of Kalapur ----------------------------------------------------------------------------
DISTRICTS = [
    dict(name="Docks", height_m=12, density=0.55, sodium=0.7, neon=0.05, led=0.25, props_per_100m2=6, people=0.4),
    dict(name="Chawl Lanes", height_m=14, density=0.95, sodium=0.4, neon=0.15, led=0.45, props_per_100m2=18, people=1.0),
    dict(name="Old City", height_m=16, density=0.85, sodium=0.6, neon=0.2, led=0.2, props_per_100m2=14, people=0.9),
    dict(name="Fort", height_m=28, density=0.35, sodium=0.8, neon=0.0, led=0.2, props_per_100m2=4, people=0.3),
    dict(name="Glass Towers", height_m=120, density=0.6, sodium=0.1, neon=0.3, led=0.6, props_per_100m2=7, people=0.6),
    dict(name="Fish Market", height_m=9, density=0.9, sodium=0.5, neon=0.1, led=0.4, props_per_100m2=20, people=1.0),
    dict(name="Rail Yard", height_m=8, density=0.4, sodium=0.75, neon=0.0, led=0.25, props_per_100m2=5, people=0.3),
    dict(name="Sea Face", height_m=40, density=0.5, sodium=0.55, neon=0.25, led=0.2, props_per_100m2=8, people=0.8),
    dict(name="Tunnels", height_m=4, density=0.7, sodium=0.2, neon=0.0, led=0.8, props_per_100m2=6, people=0.2),
    dict(name="Hills", height_m=10, density=0.3, sodium=0.6, neon=0.05, led=0.35, props_per_100m2=5, people=0.25),
]

# ---- Surfaces (linear albedo, roughness, porosity for the wet model) ------------------------------------
SURFACES = [
    dict(name="fresh asphalt", albedo=0.05, rough=0.85, metal=0.0, porosity=0.6, sound="asphalt"),
    dict(name="worn asphalt", albedo=0.11, rough=0.80, metal=0.0, porosity=0.55, sound="asphalt"),
    dict(name="concrete", albedo=0.30, rough=0.90, metal=0.0, porosity=0.5, sound="concrete"),
    dict(name="red brick", albedo=0.22, rough=0.85, metal=0.0, porosity=0.65, sound="brick"),
    dict(name="lime plaster", albedo=0.55, rough=0.92, metal=0.0, porosity=0.7, sound="concrete"),
    dict(name="corrugated tin", albedo=0.45, rough=0.45, metal=1.0, porosity=0.0, sound="tin"),
    dict(name="rusted steel", albedo=0.25, rough=0.75, metal=0.6, porosity=0.2, sound="metal"),
    dict(name="painted steel", albedo=0.35, rough=0.50, metal=0.0, porosity=0.05, sound="metal"),
    dict(name="glass", albedo=0.04, rough=0.05, metal=0.0, porosity=0.0, sound="glass"),
    dict(name="old wood", albedo=0.18, rough=0.80, metal=0.0, porosity=0.6, sound="wood"),
    dict(name="mud", albedo=0.12, rough=0.70, metal=0.0, porosity=0.9, sound="mud"),
    dict(name="sand", albedo=0.40, rough=0.95, metal=0.0, porosity=0.8, sound="sand"),
    dict(name="ceramic tile", albedo=0.50, rough=0.30, metal=0.0, porosity=0.05, sound="tile"),
    dict(name="cloth awning", albedo=0.40, rough=0.95, metal=0.0, porosity=0.9, sound="cloth"),
    dict(name="plastic tarp", albedo=0.25, rough=0.40, metal=0.0, porosity=0.0, sound="plastic"),
    dict(name="water surface", albedo=0.02, rough=0.02, metal=0.0, porosity=0.0, sound="water"),
]

# ---- Light sources found in the city ------------------------------------------------------------------
LIGHTS = [
    dict(name="sodium streetlight", kelvin=2050, lumen=16000, lux_ground=18, height_m=9, flicker=0.02, shadow=True),
    dict(name="LED streetlight", kelvin=4500, lumen=12000, lux_ground=25, height_m=9, flicker=0.0, shadow=True),
    dict(name="tube light", kelvin=6500, lumen=2400, lux_ground=60, height_m=2.8, flicker=0.05, shadow=False),
    dict(name="neon sign", kelvin=0, lumen=900, lux_ground=4, height_m=4, flicker=0.08, shadow=False),
    dict(name="car headlight", kelvin=4300, lumen=1500, lux_ground=40, height_m=0.7, flicker=0.0, shadow=True),
    dict(name="flashlight", kelvin=5500, lumen=600, lux_ground=150, height_m=1.5, flicker=0.0, shadow=True),
    dict(name="fire barrel", kelvin=1850, lumen=1200, lux_ground=12, height_m=1.0, flicker=0.35, shadow=True),
    dict(name="lightning", kelvin=7500, lumen=10_000_000, lux_ground=2000, height_m=800, flicker=1.0, shadow=True),
    dict(name="moonlight", kelvin=4100, lumen=0, lux_ground=0.2, height_m=0, flicker=0.0, shadow=True),
    dict(name="emissive window", kelvin=3000, lumen=300, lux_ground=1, height_m=6, flicker=0.01, shadow=False),
]

# ---- Fictional weapons (no real trademarks) -----------------------------------------------------------
WEAPONS = [
    dict(name="Kestrel 9", cls="pistol", cal="9x19", v0=360, mass_g=8.0, rpm=0, mag=15, range_m=50),
    dict(name="Bastion .45", cls="pistol", cal=".45", v0=260, mass_g=15.0, rpm=0, mag=8, range_m=40),
    dict(name="Viper SMG", cls="smg", cal="9x19", v0=400, mass_g=8.0, rpm=900, mag=30, range_m=80),
    dict(name="Monsoon SMG", cls="smg", cal=".45", v0=280, mass_g=15.0, rpm=700, mag=25, range_m=60),
    dict(name="Raptor AR", cls="rifle", cal="5.56", v0=920, mass_g=4.0, rpm=750, mag=30, range_m=400),
    dict(name="Ironwood AR", cls="rifle", cal="7.62x39", v0=715, mass_g=7.9, rpm=600, mag=30, range_m=350),
    dict(name="Harbor DMR", cls="dmr", cal="7.62x51", v0=840, mass_g=9.5, rpm=0, mag=20, range_m=600),
    dict(name="Longwatch", cls="sniper", cal=".338", v0=900, mass_g=16.2, rpm=0, mag=5, range_m=1000),
    dict(name="Breaker 12", cls="shotgun", cal="12g", v0=400, mass_g=32.0, rpm=0, mag=6, range_m=35),
    dict(name="Anvil LMG", cls="lmg", cal="5.56", v0=900, mass_g=4.0, rpm=800, mag=100, range_m=450),
]

# ---- Reference phones by class (D-20 / D-29 style classes, no brand names) ----------------------------
DEVICES = [
    dict(name="budget-2021 (4 GB, Mali-G52 class)", tier="low"),
    dict(name="budget-2023 (4 GB, Adreno 610 class)", tier="low"),
    dict(name="mid-2022 (6 GB, Adreno 619 class)", tier="medium"),
    dict(name="mid-2024 (8 GB, Mali-G68 class)", tier="medium"),
    dict(name="upper-mid-2024 (8 GB, Adreno 710 class)", tier="high"),
    dict(name="flagship-2023 (12 GB, Adreno 740 class)", tier="ultra"),
    dict(name="flagship-2025 (12 GB, Adreno 830 class)", tier="ultra"),
]

CHARACTERS = [
    dict(name="adult man, average build", height_m=1.66, mass_kg=62),
    dict(name="adult woman, average build", height_m=1.53, mass_kg=54),
    dict(name="tall man, athletic", height_m=1.82, mass_kg=80),
    dict(name="short woman, slim", height_m=1.48, mass_kg=46),
    dict(name="heavy man", height_m=1.70, mass_kg=95),
    dict(name="older woman", height_m=1.50, mass_kg=58),
]

def kelvin_rgb(k):
    """Approximate sRGB tint of a black-body colour temperature (Tanner Helland approximation)."""
    import math
    if k <= 0:
        return "varies"
    t = k / 100.0
    r = 255 if t <= 66 else 329.698727446 * ((t - 60) ** -0.1332047592)
    g = 99.4708025861 * math.log(t) - 161.1195681661 if t <= 66 else 288.1221695283 * ((t - 60) ** -0.0755148492)
    b = 255 if t >= 66 else (0 if t <= 19 else 138.5177312231 * math.log(t - 10) - 305.0447927307)
    c = lambda v: max(0, min(255, int(v)))
    return "#%02X%02X%02X" % (c(r), c(g), c(b))

def wet_albedo(albedo, porosity, wet):
    """Lagarde-style darkening: porous surfaces darken up to ~50% when soaked."""
    return round(albedo * (1 - 0.5 * porosity * wet), 3)

def wet_rough(rough, porosity, wet, puddle):
    """A water film lowers roughness; puddles go almost mirror-like."""
    film = rough - (rough - 0.18) * wet * (1 - 0.5 * porosity)
    return round(max(0.02, film - (film - 0.03) * puddle), 3)
