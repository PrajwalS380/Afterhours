class_name PlayBilling
extends RefCounted
## Buying coins with Google Play Billing (ECO-003, ECO-004, ECO-009; D-1186). Ready but switched OFF: the store's
## "Get coins" section shows only when the Android billing plugin is in the build AND the server lists coin packs
## (coin_packs_get → enabled). Coins are a fixed amount per pack: no random rewards, no bonuses that change by
## chance (D-93), and coins never cash out. Prices are whatever Play shows for the player's country (ECO-009): the
## app shows Play's own price text and the server keeps no price list.
## Flow: Play takes the payment → the server checks the receipt with Google and adds the coins once
## (coin_pack_verify) → only then the purchase is "consumed" so it can be bought again. A pending payment is checked
## again later (restore()), which also finishes any purchase the app was closed in the middle of.
## The plugin's contract (docs/ops/billing.md): singleton PLUGIN with
##   queryProducts(ids: PackedStringArray) → emits products_ready(json: String)   [{id, price_text, price_micros, currency}]
##   purchase(product_id: String)          → emits purchase_done(json: String)    {state, receipt, product_id, purchase_token, error}
##                                                     state: "purchased" | "pending" | "cancelled" | "error"
##   queryPurchases()                      → emits purchases_ready(json: String)  [{receipt, product_id, purchase_token}] unconsumed
##   consume(purchase_token: String)       → emits consume_done(ok: bool)

const PLUGIN := "AfterhoursBilling"

static var plugin_override: Object       ## tests


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


static func has_plugin() -> bool:
	return _plugin() != null


## The packs on sale with Play's price for this phone: [{product_id, coins, price_text, price_micros, currency}].
## Empty when buying coins is switched off (no plugin, or the server lists no packs).
static func packs(api) -> Array:
	var p := _plugin()
	if p == null or not api.has_method("coin_packs_get"):
		return []
	var r: Dictionary = await api.coin_packs_get()
	if not r.ok or typeof(r.data) != TYPE_DICTIONARY or not r.data.get("enabled", false):
		return []
	var server_packs: Array = r.data.get("packs", [])
	var ids := PackedStringArray()
	for sp in server_packs:
		ids.append(str(sp.get("product_id", "")))
	p.call("queryProducts", ids)
	var got = await Signal(p, "products_ready")
	var listed = JSON.parse_string(str(got[0] if got is Array else got))
	var by_id := {}
	if listed is Array:
		for d in listed:
			if d is Dictionary:
				by_id[str(d.get("id", ""))] = d
	var out := []
	for sp in server_packs:
		var d: Dictionary = by_id.get(str(sp.get("product_id", "")), {})
		if d.is_empty():
			continue   # not set up in Play Console yet
		out.append({"product_id": str(sp.product_id), "coins": int(sp.get("coins", 0)), "price_text": str(d.get("price_text", "")),
			"price_micros": int(d.get("price_micros", 0)), "currency": str(d.get("currency", ""))})
	return out


## Buys one pack: {ok, added, balance} | {ok, pending: true} | {ok: false, error}.
static func buy(api, pack: Dictionary) -> Dictionary:
	var p := _plugin()
	if p == null:
		return {"ok": false, "error": UiKit.t("Buying coins isn't available in this version of the app.")}
	p.call("purchase", str(pack.get("product_id", "")))
	var got = await Signal(p, "purchase_done")
	var res = JSON.parse_string(str(got[0] if got is Array else got))
	if not res is Dictionary:
		return {"ok": false, "error": UiKit.t("Something went wrong with Google Play. You weren't charged twice; try again.")}
	match str(res.get("state", "")):
		"cancelled":
			return {"ok": false, "error": "", "cancelled": true}
		"pending":
			return {"ok": true, "pending": true}
		"purchased":
			return await _finish(api, res, int(pack.get("price_micros", 0)), str(pack.get("currency", "")))
	return {"ok": false, "error": str(res.get("error", "")) if str(res.get("error", "")) != "" else UiKit.t("Google Play couldn't finish the purchase.")}


## The server checks the receipt and adds the coins; only then is the purchase consumed.
static func _finish(api, res: Dictionary, micros: int, currency: String) -> Dictionary:
	var v: Dictionary = await api.coin_pack_verify(str(res.get("receipt", "")), micros, currency)
	if not v.ok:
		return {"ok": false, "error": v.error}
	if v.data.get("pending", false):
		return {"ok": true, "pending": true}
	var p := _plugin()
	if p != null and str(res.get("purchase_token", "")) != "":
		p.call("consume", str(res.purchase_token))
		await Signal(p, "consume_done")
	return {"ok": true, "added": int(v.data.get("added", 0)), "repaid": int(v.data.get("repaid", 0)),
		"balance": int(v.data.get("balance", 0))}


## Finishes purchases left unconsumed (app closed mid-purchase, or a pending payment that has now gone through).
## Returns the coins added.
static func restore(api) -> int:
	var p := _plugin()
	if p == null or not api.has_method("coin_pack_verify"):
		return 0
	p.call("queryPurchases")
	var got = await Signal(p, "purchases_ready")
	var list = JSON.parse_string(str(got[0] if got is Array else got))
	var added := 0
	if list is Array:
		for res in list:
			if res is Dictionary:
				var r: Dictionary = await _finish(api, res, 0, "")
				added += int(r.get("added", 0))
	return added
