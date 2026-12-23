class_name KvMarksShow
extends Node3D
## Shows marks as coloured shapes in their real size (K-03), for looking at a house or lane while it's being built. Never in
## the finished game. The short white line on each shape points the way the mark faces.
##   add_child(KvMarksShow.make(marks))            ## all kinds
##   add_child(KvMarksShow.make(marks, ["spot"]))  ## only clue spots

const COLOURS := {
	"door": Color(0.25, 0.55, 1.0), "hold": Color(1.0, 0.55, 0.1), "rope": Color(0.85, 0.75, 0.35), "seat": Color(0.55, 0.35, 0.9),
	"spot": Color(1.0, 0.15, 0.35), "dry": Color(0.95, 0.9, 0.3), "hide": Color(0.15, 0.4, 0.3), "life": Color(1.0, 0.6, 0.75),
	"power": Color(1.0, 1.0, 1.0), "water": Color(0.1, 0.8, 0.95), "way": Color(0.3, 0.95, 0.35), "past": Color(0.65, 0.65, 0.7)}

var names := true                      ## write each mark's id beside it


static func make(marks: KvMarks, only: Array = [], with_names := true) -> KvMarksShow:
	var s := KvMarksShow.new()
	s.name = "Marks"
	s.names = with_names
	for m in marks.all:
		if only.is_empty() or m.data.kind in only:
			s._show(m)
	return s


func _show(m: KvMarks.Mark) -> void:
	var d := m.data
	var box := Vector3.ONE * 0.12
	var middle := Vector3.ZERO           # from the mark's point to the middle of its shape, in the mark's own frame
	var mesh: Mesh
	match d.kind:
		"door":
			box = Vector3(d.width, d.height, 0.05)
			middle.y = d.height * 0.5
		"hold":
			box = Vector3(d.length, 0.04, d.depth)
			if d.use in ["pipe", "ladder"]:            # these run upwards
				box = Vector3(0.08 if d.use == "pipe" else 0.4, d.length, d.depth)
				middle.y = d.length * 0.5
		"seat":
			box = Vector3(0.45, 0.06, 0.45) if d.what != "bed" else Vector3(0.9, 0.06, 1.9)
			middle.y = d.height
		"spot":
			box = Vector3(d.width, d.height, d.depth)
			middle.z = d.depth * 0.5                   # behind the surface
		"dry":
			box = Vector3(d.width, 0.03, d.depth)
		"hide":
			box = Vector3(d.width, d.height, d.depth)
			middle.y = d.height * 0.5
		"way":
			box = Vector3(d.width, 0.05, 1.0)
		"life":
			var c := CapsuleMesh.new()
			c.radius = 0.2
			c.height = 1.65
			mesh = c
			middle.y = 0.825
		"water", "power":
			var b := SphereMesh.new()
			b.radius = 0.12
			b.height = 0.24
			b.radial_segments = 12 if d.kind == "water" else 4     # power is a diamond
			b.rings = 6 if d.kind == "water" else 1
			mesh = b
		"past", "rope":
			var t := TorusMesh.new()
			t.inner_radius = 0.1 if d.kind == "rope" else 0.3
			t.outer_radius = 0.14 if d.kind == "rope" else 0.36
			mesh = t
	if mesh == null:
		mesh = BoxMesh.new()
		mesh.size = box
	var colour: Color = COLOURS[d.kind]
	var see_through: bool = d.kind in ["door", "dry", "hide", "past", "life"]
	_add(mesh, m.at * Transform3D(Basis.IDENTITY, middle), Color(colour, 0.45 if see_through else 1.0))
	var line := BoxMesh.new()
	line.size = Vector3(0.025, 0.025, 0.4)
	_add(line, m.at * Transform3D(Basis.IDENTITY, Vector3(0, middle.y, -0.2)), Color.WHITE)
	if names:
		var l := Label3D.new()
		l.text = str(d.id)
		l.font_size = 40
		l.outline_size = 14
		l.fixed_size = true
		l.pixel_size = 0.0007
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.modulate = colour.lightened(0.45)
		l.position = m.at * (middle + Vector3(0, box.y * 0.5 + 0.12, 0))
		add_child(l)


func _add(mesh: Mesh, at: Transform3D, colour: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	if colour.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.transform = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
