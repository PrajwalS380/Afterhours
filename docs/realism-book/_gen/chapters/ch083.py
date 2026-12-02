from common import auto
NUM, SLUG, TITLE = 83, "vehicle-physics", "Vehicle physics"
CORE = r"""
## 83.1 Model
Raycast/wheel-based vehicles (Jolt vehicle constraints) with suspension, tyre grip curves (slip-based), weight transfer,
drivetrain (FWD/RWD/AWD), gears, handbrake.
## 83.2 Surfaces
Grip multipliers: dry asphalt 1.0, wet 0.7, puddles 0.5 (aquaplaning above 80 km/h), mud 0.4, sand 0.45, gravel 0.6.
## 83.3 Damage
Engine, tyres (can be shot flat), fuel (fire → explosion), glass, panels (visual deformation); performance loss with damage.
## 83.4 Classes
Scooter/bike (lean physics simplified), auto-rickshaw (three wheels, tippy), cars, trucks (heavy), boats (Ch 84).
## 83.5 Network
Server-authoritative with client prediction for the driver; others interpolate.
"""
def appendices(ctx):
    return auto(ctx, "Vehicle physics", 0.03, "handling correctness", "same physics",
                "Vehicles it adds use the vehicle model with surface grip and damage")
