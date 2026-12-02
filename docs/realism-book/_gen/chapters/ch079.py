from common import auto
NUM, SLUG, TITLE = 79, "attachments-real-behaviour", "Attachments and how they change real behaviour"
CORE = r"""
## 79.1 Built base
`WeaponState.attachments`, `refresh_stats`, `NetProtocol.attachment_mask` (PROTOCOL_VERSION 4).
## 79.2 Realistic effects
| Attachment | Effect |
|---|---|
| Suppressor | Quieter report (−20 to −30 dB perceived), no muzzle flash, slight velocity change, more weight; supersonic crack remains for rifle rounds |
| Compensator | Less vertical kick, louder to the sides, more flash |
| Flash hider | Less flash |
| Vertical grip | Less vertical recoil, slower ADS |
| Angled grip | Faster ADS, less horizontal |
| Stock (heavy) | Less recoil, slower ADS |
| Red dot / holo | Faster target acquisition, reticle glow at night (dim settings) |
| Scopes (3×, 6×, 8×) | Zoom, scope sway, glint visible to enemies when facing a light (fair on all tiers) |
| Extended mag | More rounds, slower reload, heavier |
| Flashlight / laser | Light cone visible to others; laser visible in rain/fog |
| Bipod | Big recoil reduction when deployed on surfaces |
## 79.3 Visuals
Attachment models follow Ch 72 standards; each changes the weapon's sound profile where real.
"""
def appendices(ctx):
    return auto(ctx, "Attachments", 0.0, "effect correctness", "same effects",
                "Attachments it adds change behaviour, visuals and sound realistically")
