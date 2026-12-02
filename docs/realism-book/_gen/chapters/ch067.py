from common import auto
NUM, SLUG, TITLE = 67, "driving-riding-boats", "Driving, riding and boat animations"
CORE = r"""
## 67.1 Vehicles
Enter/exit by door side, seat poses per vehicle class (car, auto, bike, scooter, boat, raft), steering wheel IK,
shifting, looking back, passenger shooting poses, ducking under fire, bailing out.
## 67.2 Bikes
Lean with the bike, feet down at stops, helmet on/off.
## 67.3 Boats and rafts
Standing balance on waves, paddling cycles, falling overboard.
"""
def appendices(ctx):
    return auto(ctx, "Vehicle animation", 0.01, "pose accuracy", "simpler poses",
                "Vehicles it adds have seat, enter/exit and passenger animations")
