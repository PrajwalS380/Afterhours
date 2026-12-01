# Combat & Movement

Status: Lethal realistic combat is **Confirmed** (D-06). Details below are **Recommended**.

## Feel
Grounded and lethal. Fights end fast, positioning matters, sound tells you where enemies are. Mobile-first controls, but a high skill ceiling.

## Damage model
- Health 100, armor absorbs a share of damage by level.
- Hit zones: head (×2.0–2.5), torso (×1.0), limbs (×0.75).
- Target time-to-kill against medium armor: ~0.35–0.6 s for rifles at close range.
- **Projectile ballistics** for rifles/DMR at range (bullet travel + drop); short-range weapons use fast projectiles, validated by the server.
- Downed state → revive or bleed out (see last-call.md).

## Weapons
- Classes: pistol, SMG, assault rifle, DMR, shotgun; sniper and LMG later.
- Recoil patterns that can be learned, first-shot accuracy, ADS (aim down sights) vs hip fire.
- Attachments: optics (red dot, 2×, 4×), muzzle, grip, mag. Found in matches, never sold for power.
- **Fictional names and designs only** (D-16).

## Movement
Sprint, crouch, prone, slide, vault/mantle low walls, lean (peek), climb ladders, swim (later). Stamina-free sprint for mobile simplicity.

## Mobile controls
- Fully customizable HUD layout (position, size, opacity per button).
- **Gyroscope aiming** (popular with Indian shooter players), sensitivity per scope.
- Optional auto-fire on target (casual setting; disabled in ranked).
- Left-thumb peek-and-fire, quick-switch weapons, one-tap meds.
- Haptics on hits.

## Audio
Directional footsteps (surface-aware), gunshot echo by environment, suppressed vs loud shots, rain masking. Visual sound indicator for accessibility.

## Netcode (fairness)
- Server-authoritative hits with **lag compensation** (server rewinds to what the shooter saw, capped ~200 ms).
- Client prediction for own movement and shooting effects; server confirms damage.
- Hit markers only after server confirmation (avoids fake hits).

## Violence level
- Realistic blood impacts; **no dismemberment or gore close-ups**. Blood can be toned down in settings.
- 18+ product rating anyway; this keeps the tone right for a social/dating platform and keeps store review smooth.

## Anti-toxicity in combat
- No teabag-style taunt emotes over downed players.
- Friendly fire off in LAST CALL.
- Team-killing (in modes where possible) → auto-penalties.
