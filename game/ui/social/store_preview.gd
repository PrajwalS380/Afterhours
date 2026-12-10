class_name StorePreview
extends RefCounted
## How a store item looks on my own avatar before buying (ECO-005 AC1). Until the new character art arrives these
## are stand-in changes on the menu person: a jacket or hair colour, a cap or glasses, a weapon finish, a frame.
## Items the app doesn't know yet (new ones from remote config) still get a preview from their type, so EVERY item
## can be previewed. Looks only: nothing here touches gameplay (ECO-006).

const LOOKS := {
	"outfit_rain_jacket_pink": {"jacket": Color("c2185b"), "accent": Color("ff3d7f")},
	"outfit_harbour_hoodie": {"jacket": Color("1f3b4d"), "accent": Color("3de0ff")},
	"outfit_night_market_tee": {"jacket": Color("d9962b"), "accent": Color("ffd166")},
	"hair_undercut_teal": {"hair_style": "undercut", "hair": Color("1fb5a8")},
	"hair_braid_silver": {"hair_style": "braid", "hair": Color("c8ccd4")},
	"acc_round_glasses": {"glasses": "round"},
	"acc_sodium_cap": {"headwear": "cap", "accent": Color("ff9a3d"), "outer_color": Color("b36c2b")},
	"skin_vesper_chrome": {"armed": true, "gun_color": Color("c8ccd4")},
	"skin_kestrel_rainwash": {"armed": true, "gun_color": Color("4a6a8a")},
	"frame_neon_border": {"frame": Color("ff3d7f")},
}


## The changes to show for this item ({} never: unknown items get one from their type).
static func look_for(item: Dictionary) -> Dictionary:
	var id := str(item.get("id", ""))
	if LOOKS.has(id):
		return (LOOKS[id] as Dictionary).duplicate()
	var c := Color.from_hsv(float(hash(id) % 360) / 360.0, 0.6, 0.85)    # stable colour per item
	match str(item.get("type", "")):
		"outfit": return {"jacket": c.darkened(0.2), "accent": c}
		"hair": return {"hair": c}
		"accessory": return {"headwear": "cap", "accent": c, "outer_color": c.darkened(0.3)}
		"weapon_skin": return {"armed": true, "gun_color": c}
		"frame": return {"frame": c}
		"emote": return {"emote": true}
	return {"accent": c}


## One line under the preview: what changes and anything still to come.
static func caption(item: Dictionary) -> String:
	var name := str(item.get("name", "?"))
	match str(item.get("type", "")):
		"weapon_skin": return UiKit.t("%s on your weapon") % name
		"frame": return UiKit.t("%s around your profile") % name
		"emote": return UiKit.t("%s: your person does it in the Afterparty") % name
		"pass": return UiKit.t("%s: a pass, nothing to wear") % name
	return UiKit.t("%s on you") % name
