class_name Inventory
extends RefCounted
## What a player carries in a match (CBT-014): ammo per type, meds, vest/helmet level, Cash.
## Weapons themselves live in PlayerBody.weapons (2 primary + 1 sidearm). Pure rules, no nodes.

var ammo := {}            ## type → rounds in reserve
var meds := {}            ## "bandage"/"medkit"/"adrenaline" → count
var throwables := {}      ## "frag"/"smoke" → count (CBT-009)
var vest_level := 0
var helmet_level := 0
var cash := 0
var infinite_ammo := false   ## Training Range / bots


func ammo_count(type: String) -> int:
	return 999 if infinite_ammo else int(ammo.get(type, 0))


## Takes up to `wanted` rounds; returns how many you actually got.
func take_ammo(type: String, wanted: int) -> int:
	if infinite_ammo:
		return wanted
	var have := int(ammo.get(type, 0))
	var got := mini(have, wanted)
	ammo[type] = have - got
	return got


## Adds rounds up to the carry limit; returns how many were accepted.
func add_ammo(type: String, amount: int) -> int:
	var have := int(ammo.get(type, 0))
	var room := int(ItemTable.AMMO_LIMIT.get(type, 0)) - have
	var accepted := clampi(amount, 0, maxi(room, 0))
	ammo[type] = have + accepted
	return accepted


func med_count(kind: String) -> int:
	return int(meds.get(kind, 0))


func add_med(kind: String, amount: int) -> int:
	var limit := int(ItemTable.MEDS[kind].limit)
	var have := med_count(kind)
	var accepted := clampi(amount, 0, maxi(limit - have, 0))
	meds[kind] = have + accepted
	return accepted


func consume_med(kind: String) -> bool:
	if med_count(kind) <= 0:
		return false
	meds[kind] = med_count(kind) - 1
	return true


func throwable_count(kind: String) -> int:
	return int(throwables.get(kind, 0))


func add_throwable(kind: String, amount: int) -> int:
	var limit := int(ItemTable.THROWABLES[kind].limit)
	var have := throwable_count(kind)
	var accepted := clampi(amount, 0, maxi(limit - have, 0))
	throwables[kind] = have + accepted
	return accepted


func consume_throwable(kind: String) -> bool:
	if throwable_count(kind) <= 0:
		return false
	throwables[kind] = throwable_count(kind) - 1
	return true
