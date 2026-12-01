extends RefCounted
## Test players pass the account gate (18+ and consent, ACC-004/005) the same way the app does.

static func pass_gate(api: SocialApi) -> String:
	var st: Dictionary = await api.account_status()
	if not st.ok:
		return "account_status: %s" % st.error
	if not st.data.get("adult", false):
		var a: Dictionary = await api.age_confirm("1995-05-05")
		if not a.ok or not a.data.get("adult", false):
			return "age_confirm: %s" % a
	if not st.data.get("consent_ok", false):
		var c: Dictionary = await api.consent_set(st.data.get("versions", {}), false, false)
		if not c.ok:
			return "consent_set: %s" % c.error
	return ""
