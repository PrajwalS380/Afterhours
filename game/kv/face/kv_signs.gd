class_name KvSigns
extends RefCounted
## The small drawn signs on the buttons, and their words. Lines only, in a square from -1 to 1. Our own.

const LINES := {
	"talk": [[-.9, -.6, .5, -.6, .5, .2, -.3, .2, -.6, .55, -.6, .2, -.9, .2, -.9, -.6], [.1, .5, .3, .5, .6, .8, .6, .5, .9, .5, .9, -.2, .75, -.2]],
	"take": [[-.8, .15, -.45, .75, .35, .75, .6, .3, .6, -.35], [.6, -.1, .3, -.1, .3, -.65], [.3, -.1, .0, -.1, .0, -.8], [.0, -.1, -.3, -.1, -.3, -.65], [-.3, .1, -.3, .3, -.62, -.05, -.8, .15]],
	"open": [[-.6, .85, -.6, -.85, .6, -.85, .6, .85], [-.6, -.85, .15, -.55, .15, 1.0, -.6, .85], [-.05, .2, -.05, .35], [-.9, .85, -.6, .85], [.15, .85, .9, .85]],
	"climb": [[-.9, .8, -.1, .8, -.1, .0, .9, .0], [-.5, .4, -.5, -.8], [-.8, -.45, -.5, -.8, -.2, -.45]],
	"sit": [[-.55, -.9, -.55, .15, .5, .15, .5, .85], [-.55, .15, -.55, .85], [-.55, -.3, -.3, -.3], [-.9, .85, .9, .85]],
	"search": [[-.95, .0, -.5, -.45, .0, -.6, .5, -.45, .95, .0, .5, .45, .0, .6, -.5, .45, -.95, .0], [.0, -.25, .22, -.12, .22, .12, .0, .25, -.22, .12, -.22, -.12, .0, -.25]],
	"light": [[.0, -.95, .45, -.25, .5, .2, .25, .6, -.25, .6, -.5, .2, -.35, -.2, -.1, -.05, .0, -.95], [-.4, .9, .4, .9]],
	"drink": [[.0, -.9, .5, -.05, .55, .35, .3, .75, -.3, .75, -.55, .35, -.5, -.05, .0, -.9], [-.25, .3, -.1, .5]],
	"help": [[-.9, .5, -.35, .15, .2, .3, .9, -.05], [-.9, .85, -.2, .7, .4, .75, .95, .3], [.0, -.85, .0, -.25], [-.3, -.55, .3, -.55]],
	"low": [[-.8, .85, .8, .85], [-.55, .5, -.1, .1, -.5, -.15, .2, -.4, .55, .1], [.35, -.75, .6, -.75, .6, -.5, .35, -.5, .35, -.75]],
}


static func draw(on: CanvasItem, sign_name: String, at: Vector2, r: float, ink: Color) -> void:
	var wide := maxf(r * 0.11, 1.5)
	for line: Array in LINES.get(sign_name, []):
		var p := PackedVector2Array()
		for i in range(0, line.size(), 2):
			p.append(at + Vector2(line[i], line[i + 1]) * r)
		on.draw_polyline(p, ink, wide, true)


static func word(verb: String) -> String:
	match verb:
		"talk": return tr_s("Talk")
		"take": return tr_s("Take")
		"open": return tr_s("Open")
		"climb": return tr_s("Climb")
		"sit": return tr_s("Sit")
		"search": return tr_s("Search")
		"light": return tr_s("Light")
		"drink": return tr_s("Drink")
		"help": return tr_s("Help")
	return ""


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)
