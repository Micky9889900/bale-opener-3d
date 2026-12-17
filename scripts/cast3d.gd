class_name Cast3D
extends RefCounted
# v2.2 stylized cartoon figures for the story cast. Figures face +Z (toward the camera).
# Rounded low-poly bodies, big expressive heads, signature items, and pivots for
# idle / walk / emote animation (Body, Head, ArmR, ArmL, LegR, LegL, BrowR, BrowL, Mouth).

static var _caps := {}

static func caps_mesh(r: float, h: float) -> Mesh:
	var key := "%.3f|%.3f" % [r, h]
	if _caps.has(key):
		return _caps[key]
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0 + 0.001)
	m.radial_segments = 12
	m.rings = 4
	_caps[key] = m
	return m

static func add_caps(parent: Node, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	return U.add_mesh(parent, caps_mesh(r, h), pos, m, rot, scl)

static func _pivot(parent: Node3D, n: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = n
	p.position = pos
	parent.add_child(p)
	return p

static func build(who: String, with_label := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Cast_" + who
	var skin := Color("c98e68")
	var pants := Color("2b3f6b")
	var top := Color("ff7a1a")
	var shoes := Color("2a2420")
	var hair := Color("2a1a12")
	var scl := 1.0
	var belly := 1.0
	match who:
		"player":
			skin = Color("a66d48"); top = Color("ff7a1a"); pants = Color("2b3f6b")
		"chief":
			skin = Color("e0ab84"); top = Color("1f3a7a"); pants = Color("1b2b55"); hair = Color("3a2216")
		"rui":
			skin = Color("d6a079"); top = Color("3fa34a"); pants = Color("3a3a44"); hair = Color("1c1410")
		"boss":
			skin = Color("eaa889"); top = Color("2c3446"); pants = Color("2c3446"); hair = Color("d8d8d8"); scl = 1.08; belly = 1.25; shoes = Color("120e0c")
		"bia":
			skin = Color("e7b48f"); top = Color("8cc4ff"); pants = Color("4f86c6"); hair = Color("6b3f22")
		"worker":
			skin = Color("c98e68"); top = Color("ffb21a"); pants = Color("3a4a6a")
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	body.scale = Vector3.ONE * scl
	var mp := U.mat(pants, 0.8)
	var mt := U.mat(top, 0.65)
	var ms := U.mat(skin, 0.75)
	var mshoe := U.mat(shoes, 0.55)
	var black := U.mat(Color("17141a"), 0.4)
	var white := U.mat(Color("ffffff"), 0.3)
	var mhair := U.mat(hair, 0.85)
	# ---- legs (pivot at hip)
	for side: int in [-1, 1]:
		var leg := _pivot(body, "LegL" if side < 0 else "LegR", Vector3(0.11 * side, 0.56, 0))
		add_caps(leg, 0.085, 0.5, Vector3(0, -0.25, 0), mp)
		U.add_sphere(leg, 0.1, Vector3(0, -0.52, 0.05), mshoe, Vector3(1.0, 0.62, 1.45), 10)
	# ---- torso
	if who == "boss":
		add_caps(body, 0.25 * belly, 0.62, Vector3(0, 0.86, 0), mt, Vector3.ZERO, Vector3(1.0, 1.0, 0.85))
		U.add_box(body, Vector3(0.16, 0.34, 0.04), Vector3(0, 0.98, 0.26), U.mat(Color("f2f2f2"), 0.6), 0.02)
		U.add_box(body, Vector3(0.07, 0.3, 0.03), Vector3(0, 0.95, 0.285), U.mat(Color("c8202a"), 0.4), 0.015)
		# lapels + gold buttons + pocket square
		U.add_box(body, Vector3(0.07, 0.3, 0.03), Vector3(-0.11, 0.98, 0.25), U.mat(Color("1d2332"), 0.5), 0.015, Vector3(0, 0, 0.25))
		U.add_box(body, Vector3(0.07, 0.3, 0.03), Vector3(0.11, 0.98, 0.25), U.mat(Color("1d2332"), 0.5), 0.015, Vector3(0, 0, -0.25))
		var gold := U.mat(Color("e8b923"), 0.25, 0.7)
		U.add_sphere(body, 0.022, Vector3(0, 0.76, 0.29), gold, Vector3.ONE, 8)
		U.add_sphere(body, 0.022, Vector3(0, 0.68, 0.28), gold, Vector3.ONE, 8)
		U.add_box(body, Vector3(0.08, 0.035, 0.02), Vector3(0.16, 1.02, 0.235), U.mat(Color("ffd21a"), 0.4), 0.01)
	else:
		add_caps(body, 0.22, 0.6, Vector3(0, 0.86, 0), mt, Vector3.ZERO, Vector3(1.0, 1.0, 0.8))
		if who == "player" or who == "rui" or who == "worker":
			# hi-vis reflective stripes
			U.add_cyl(body, 0.225, 0.05, Vector3(0, 0.82, 0), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.5), Vector3.ZERO, -1.0, 14).scale = Vector3(1.0, 1.0, 0.8)
			U.add_cyl(body, 0.225, 0.05, Vector3(0, 0.72, 0), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.5), Vector3.ZERO, -1.0, 14).scale = Vector3(1.0, 1.0, 0.8)
		if who == "chief":
			U.add_box(body, Vector3(0.12, 0.06, 0.03), Vector3(0.1, 1.0, 0.18), U.mat(Color("ffd21a"), 0.4), 0.01)
			U.add_cyl(body, 0.225, 0.05, Vector3(0, 0.66, 0), U.mat(Color("15161c"), 0.5), Vector3.ZERO, -1.0, 14).scale = Vector3(1.0, 1.0, 0.8)
		if who == "bia":
			U.add_box(body, Vector3(0.28, 0.26, 0.04), Vector3(0, 0.8, 0.17), U.mat(Color("4f86c6"), 0.7), 0.03)
			U.add_box(body, Vector3(0.05, 0.12, 0.02), Vector3(0.07, 0.86, 0.2), U.mat(Color("ffd21a"), 0.5), 0.01)
	# ---- head (pivot at neck)
	var head := _pivot(body, "Head", Vector3(0, 1.2, 0))
	U.add_cyl(head, 0.07, 0.1, Vector3(0, 0.0, 0), ms, Vector3.ZERO, -1.0, 10)
	U.add_sphere(head, 0.235, Vector3(0, 0.22, 0), ms, Vector3(1.0, 0.98, 0.95), 18)
	# ears
	U.add_sphere(head, 0.05, Vector3(-0.23, 0.21, 0), ms, Vector3(0.6, 1.0, 1.0), 8)
	U.add_sphere(head, 0.05, Vector3(0.23, 0.21, 0), ms, Vector3(0.6, 1.0, 1.0), 8)
	# eyes: white + pupil + glint
	for side: int in [-1, 1]:
		var ex := 0.085 * side
		U.add_sphere(head, 0.055, Vector3(ex, 0.25, 0.195), white, Vector3(1.0, 1.15, 0.6), 10)
		U.add_sphere(head, 0.032, Vector3(ex + 0.004 * side, 0.245, 0.225), black, Vector3(1.0, 1.1, 0.6), 8)
		U.add_sphere(head, 0.011, Vector3(ex + 0.012, 0.262, 0.243), white, Vector3.ONE, 6)
		var brow := _pivot(head, "BrowL" if side < 0 else "BrowR", Vector3(ex, 0.33, 0.205))
		var bcol := mhair
		if who == "boss":
			bcol = U.mat(Color("f0f0f0"), 0.8)
		U.add_box(brow, Vector3(0.09, 0.022, 0.03), Vector3.ZERO, bcol, 0.01)
		if who == "rui":
			brow.rotation.z = -0.3 * side
		if who == "boss":
			brow.rotation.z = 0.25 * side
	# nose + cheeks
	U.add_sphere(head, 0.035, Vector3(0, 0.19, 0.235), U.mat(skin.darkened(0.08), 0.75), Vector3(1.0, 0.9, 0.9), 8)
	var blush := U.mat(Color("ff8a8a"), 0.9)
	U.add_sphere(head, 0.03, Vector3(-0.14, 0.17, 0.19), blush, Vector3(1.0, 0.6, 0.4), 6)
	U.add_sphere(head, 0.03, Vector3(0.14, 0.17, 0.19), blush, Vector3(1.0, 0.6, 0.4), 6)
	# mouth
	var mouth := _pivot(head, "Mouth", Vector3(0, 0.1, 0.215))
	U.add_box(mouth, Vector3(0.1, 0.022, 0.03), Vector3.ZERO, U.mat(Color("6a1f22"), 0.6), 0.01)
	if who == "rui":
		mouth.rotation.z = 0.25
		U.add_box(head, Vector3(0.09, 0.012, 0.012), Vector3(0.08, 0.09, 0.235), U.mat(Color("e8d8a8"), 0.8), 0.0, Vector3(0, 0, 0.3))
	# ---- hair + signature hats
	match who:
		"player":
			U.add_sphere(head, 0.24, Vector3(0, 0.26, -0.02), mhair, Vector3(1.03, 0.85, 1.0), 14)
			U.add_box(head, Vector3(0.22, 0.07, 0.06), Vector3(0, 0.07, 0.18), mhair, 0.03)
			var cap := U.mat(Color("e0302a"), 0.5)
			U.add_sphere(head, 0.25, Vector3(0, 0.33, 0), cap, Vector3(1.0, 0.62, 1.0), 16)
			U.add_box(head, Vector3(0.3, 0.025, 0.2), Vector3(0, 0.33, 0.25), cap, 0.012, Vector3(-0.15, 0, 0))
			U.add_sphere(head, 0.03, Vector3(0, 0.48, 0), U.mat(Color("ffffff"), 0.5), Vector3.ONE, 8)
			U.add_box(head, Vector3(0.1, 0.06, 0.02), Vector3(0, 0.39, 0.235), U.mat(Color("ffffff"), 0.5), 0.01, Vector3(-0.4, 0, 0))
		"chief":
			U.add_sphere(head, 0.24, Vector3(0, 0.27, -0.03), mhair, Vector3(1.04, 0.9, 1.0), 14)
			U.add_sphere(head, 0.11, Vector3(0, 0.24, -0.25), mhair, Vector3.ONE, 10)
			var hh := U.mat(Color("f4f6fa"), 0.3)
			U.add_sphere(head, 0.26, Vector3(0, 0.34, 0), hh, Vector3(1.0, 0.7, 1.05), 16)
			U.add_cyl(head, 0.3, 0.025, Vector3(0, 0.31, 0.02), hh, Vector3.ZERO, -1.0, 18)
			U.add_box(head, Vector3(0.05, 0.12, 0.42), Vector3(0, 0.45, 0), U.mat(Color("2f6fd6"), 0.4), 0.02)
		"rui":
			var bean := U.mat(Color("23262e"), 0.95)
			U.add_sphere(head, 0.25, Vector3(0, 0.31, -0.01), bean, Vector3(1.0, 0.8, 1.0), 14)
			U.add_cyl(head, 0.252, 0.1, Vector3(0, 0.3, 0), U.mat(Color("2d313b"), 0.95), Vector3.ZERO, -1.0, 16)
			U.add_sphere(head, 0.05, Vector3(0, 0.52, -0.02), bean, Vector3.ONE, 8)
			# stubble
			U.add_sphere(head, 0.17, Vector3(0, 0.1, 0.09), U.mat(skin.darkened(0.25), 0.95), Vector3(1.0, 0.5, 0.8), 10)
		"boss":
			# bald top, grey sides, big mustache
			U.add_sphere(head, 0.09, Vector3(-0.2, 0.25, -0.03), mhair, Vector3(0.7, 1.0, 1.2), 8)
			U.add_sphere(head, 0.09, Vector3(0.2, 0.25, -0.03), mhair, Vector3(0.7, 1.0, 1.2), 8)
			U.add_sphere(head, 0.12, Vector3(0, 0.2, -0.17), mhair, Vector3(1.4, 0.8, 0.8), 10)
			var mus := U.mat(Color("dcdcdc"), 0.85)
			U.add_sphere(head, 0.07, Vector3(-0.06, 0.14, 0.225), mus, Vector3(1.3, 0.55, 0.7), 8)
			U.add_sphere(head, 0.07, Vector3(0.06, 0.14, 0.225), mus, Vector3(1.3, 0.55, 0.7), 8)
			mouth.position.y = 0.085
		"bia":
			U.add_sphere(head, 0.245, Vector3(0, 0.27, -0.03), mhair, Vector3(1.04, 0.9, 1.0), 14)
			U.add_sphere(head, 0.1, Vector3(0, 0.27, -0.27), mhair, Vector3.ONE, 10)
			add_caps(head, 0.06, 0.26, Vector3(0, 0.12, -0.32), mhair)
			# sports visor
			var vis := U.mat(Color("ff6fb5"), 0.4)
			U.add_cyl(head, 0.25, 0.05, Vector3(0, 0.33, 0), vis, Vector3.ZERO, -1.0, 16)
			U.add_box(head, Vector3(0.3, 0.02, 0.17), Vector3(0, 0.33, 0.27), U.mat(Color("2fd0ff"), 0.2, 0.0, 0.4), 0.01, Vector3(-0.12, 0, 0))
		_:
			var wh := U.mat(Color("ffd21a"), 0.35)
			U.add_sphere(head, 0.25, Vector3(0, 0.33, 0), wh, Vector3(1.0, 0.66, 1.0), 14)
			U.add_cyl(head, 0.29, 0.02, Vector3(0, 0.3, 0.02), wh, Vector3.ZERO, -1.0, 16)
	# ---- arms (pivot at shoulder)
	var sh := 0.27 if who != "boss" else 0.31
	var glove := ms
	if who == "bia":
		glove = U.mat(Color("ff6fb5"), 0.6)
	if who == "player" or who == "worker":
		glove = U.mat(Color("6a5a40"), 0.8)
	for side: int in [-1, 1]:
		var a := _pivot(body, "ArmL" if side < 0 else "ArmR", Vector3(sh * side, 1.06, 0))
		add_caps(a, 0.07, 0.42, Vector3(0.02 * side, -0.19, 0), mt)
		U.add_sphere(a, 0.085, Vector3(0.01 * side, -0.02, 0), mt, Vector3.ONE, 10)
		U.add_sphere(a, 0.075 if who == "bia" else 0.065, Vector3(0.02 * side, -0.42, 0), glove, Vector3.ONE, 10)
		a.rotation.z = 0.12 * side
	var arm_r := body.get_node("ArmR") as Node3D
	var arm_l := body.get_node("ArmL") as Node3D
	if who == "chief":
		# clipboard held in the left hand
		var cb := U.add_box(arm_l, Vector3(0.2, 0.26, 0.025), Vector3(0.0, -0.44, 0.12), U.mat(Color("a87a4a"), 0.8), 0.015)
		cb.rotation.x = -0.5
		U.add_box(cb, Vector3(0.16, 0.18, 0.01), Vector3(0, -0.01, 0.015), U.mat(Color("ffffff"), 0.6), 0.0)
		U.add_box(cb, Vector3(0.08, 0.03, 0.02), Vector3(0, 0.12, 0.015), U.mat(Color("c0c4cc"), 0.3, 0.6), 0.005)
		arm_l.rotation.x = -0.9
	if who == "bia":
		U.add_box(arm_r, Vector3(0.07, 0.12, 0.02), Vector3(0, -0.5, 0.05), black, 0.01)
		arm_r.rotation.x = -1.0
	if who == "boss":
		# gold watch
		U.add_cyl(arm_l, 0.075, 0.04, Vector3(-0.02, -0.33, 0), U.mat(Color("e8b923"), 0.25, 0.7), Vector3.ZERO, -1.0, 10)
	if with_label:
		var lab := Label3D.new()
		lab.name = "Name"
		var lname := "WORKER"
		var lcol := "ffd21a"
		if StoryData.CAST.has(who):
			var c: Dictionary = StoryData.CAST[who]
			lname = String(c["name"]).replace("{name}", Save.current_name).to_upper()
			lcol = String(c["color"])
		lab.text = lname
		lab.font_size = 44
		lab.outline_size = 10
		lab.modulate = Color(lcol)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true
		lab.position = Vector3(0, 1.95 * scl, 0)
		root.add_child(lab)
	root.set_meta("who", who)
	return root

static func arm(fig: Node3D, side := "R") -> Node3D:
	return fig.get_node_or_null("Body/Arm" + side) as Node3D

static func _part(fig: Node3D, path: String) -> Node3D:
	return fig.get_node_or_null(path) as Node3D

# idle / walk / angry / laugh / wave / cheer / think, call every frame
static func animate(fig: Node3D, t: float, mode := "idle") -> void:
	var b := _part(fig, "Body")
	if b == null:
		return
	var ar := arm(fig, "R")
	var al := arm(fig, "L")
	var lr := _part(fig, "Body/LegR")
	var ll := _part(fig, "Body/LegL")
	var hd := _part(fig, "Body/Head")
	var br := _part(fig, "Body/Head/BrowR")
	var bl := _part(fig, "Body/Head/BrowL")
	var mo := _part(fig, "Body/Head/Mouth")
	var who := String(fig.get_meta("who", ""))
	var keep_l := who == "chief"
	var keep_r := who == "bia"
	# reset to rest pose each frame
	b.rotation = Vector3.ZERO
	b.position.y = 0.0
	if lr:
		lr.rotation = Vector3.ZERO
	if ll:
		ll.rotation = Vector3.ZERO
	if hd:
		hd.rotation = Vector3.ZERO
	if mo:
		mo.scale = Vector3.ONE
	if ar and not keep_r:
		ar.rotation = Vector3(0, 0, 0.12)
	if al and not keep_l:
		al.rotation = Vector3(0, 0, -0.12)
	if br and who != "rui" and who != "boss":
		br.rotation.z = 0.0
		br.position.y = 0.33
	if bl and who != "rui" and who != "boss":
		bl.rotation.z = 0.0
		bl.position.y = 0.33
	match mode:
		"angry":
			b.position.y = absf(sin(t * 10.0)) * 0.05
			b.rotation.x = 0.12
			if ar:
				ar.rotation = Vector3(-2.6 + sin(t * 16.0) * 0.4, 0, 0.1)
			if al and not keep_l:
				al.rotation = Vector3(0, 0, -0.5)
			if hd:
				hd.rotation.y = sin(t * 9.0) * 0.15
			if br:
				br.rotation.z = -0.45
			if bl:
				bl.rotation.z = 0.45
			if mo:
				mo.scale = Vector3(1.2, 2.6 + sin(t * 18.0) * 0.8, 1.0)
		"walk":
			var s := sin(t * 11.0)
			b.position.y = absf(s) * 0.045
			b.rotation.z = s * 0.04
			if lr:
				lr.rotation.x = s * 0.6
			if ll:
				ll.rotation.x = -s * 0.6
			if ar and not keep_r:
				ar.rotation.x = -s * 0.6
			if al and not keep_l:
				al.rotation.x = s * 0.6
		"sneak":
			var s2 := sin(t * 8.0)
			b.position.y = -0.06 + absf(s2) * 0.03
			b.rotation.x = 0.25
			if lr:
				lr.rotation.x = s2 * 0.5 - 0.2
			if ll:
				ll.rotation.x = -s2 * 0.5 - 0.2
			if ar:
				ar.rotation.x = -0.8
			if al:
				al.rotation.x = -0.8
			if hd:
				hd.rotation.y = sin(t * 2.5) * 0.5
		"laugh":
			b.position.y = absf(sin(t * 14.0)) * 0.04
			b.rotation.x = -0.18 + sin(t * 14.0) * 0.06
			if ar and not keep_r:
				ar.rotation = Vector3(-0.4, 0, 0.6)
			if al and not keep_l:
				al.rotation = Vector3(-0.4, 0, -0.6)
			if hd:
				hd.rotation.x = -0.3
			if mo:
				mo.scale = Vector3(1.3, 3.2 + sin(t * 20.0) * 0.8, 1.0)
		"wave":
			if ar:
				ar.rotation = Vector3(0, 0, 2.6 + sin(t * 8.0) * 0.35)
			if hd:
				hd.rotation.z = sin(t * 4.0) * 0.08
			if mo:
				mo.scale = Vector3(1.3, 1.6, 1.0)
		"cheer":
			b.position.y = absf(sin(t * 9.0)) * 0.14
			if ar:
				ar.rotation = Vector3(0, 0, 2.7 + sin(t * 18.0) * 0.2)
			if al:
				al.rotation = Vector3(0, 0, -2.7 - sin(t * 18.0) * 0.2)
			if br:
				br.position.y = 0.35
			if bl:
				bl.position.y = 0.35
			if mo:
				mo.scale = Vector3(1.4, 3.0, 1.0)
		"think":
			if ar:
				ar.rotation = Vector3(-2.2, 0, 0.9)
			if hd:
				hd.rotation = Vector3(-0.1, 0, 0.15)
			if br:
				br.rotation.z = -0.2
		_:
			# idle: breathing, gentle sway, occasional glance
			b.position.y = sin(t * 2.0) * 0.012
			b.rotation.z = sin(t * 0.9) * 0.02
			if hd:
				hd.rotation.y = sin(t * 0.6) * 0.18
				hd.rotation.x = sin(t * 1.3) * 0.03
			if ar and not keep_r:
				ar.rotation.x = sin(t * 1.5) * 0.08
			if al and not keep_l:
				al.rotation.x = -sin(t * 1.5) * 0.08
