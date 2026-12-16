class_name Cast3D
extends RefCounted
# Miniature 3D figures for the story cast. Figures face +Z (toward the camera).

static func build(who: String, with_label := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Cast_" + who
	var skin := Color("c98e68")
	var pants := Color("2b3f6b")
	var top := Color("ff7a1a")
	var hat := Color("ffd21a")
	var has_hat := true
	var scl := 1.0
	match who:
		"player":
			skin = Color("9a6544"); top = Color("ff7a1a"); hat = Color("ffd21a")
		"chief":
			skin = Color("d9a27c"); top = Color("1f3a7a"); hat = Color("f4f6fa"); pants = Color("1b2b55")
		"rui":
			skin = Color("d6a079"); top = Color("3fbf4a"); hat = Color("e0302a"); pants = Color("3a3a44")
		"boss":
			skin = Color("e6a283"); top = Color("7b8494"); has_hat = false; pants = Color("6d7584"); scl = 1.1
		"bia":
			skin = Color("e7b48f"); top = Color("8cc4ff"); hat = Color("ff6fb5"); pants = Color("8cc4ff")
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	body.scale = Vector3.ONE * scl
	var mp := U.mat(pants, 0.8)
	var mt := U.mat(top, 0.7)
	var ms := U.mat(skin, 0.8)
	var black := U.mat(Color("15161c"), 0.5)
	U.add_box(body, Vector3(0.16, 0.55, 0.18), Vector3(-0.11, 0.28, 0), mp, 0.06)
	U.add_box(body, Vector3(0.16, 0.55, 0.18), Vector3(0.11, 0.28, 0), mp, 0.06)
	U.add_box(body, Vector3(0.18, 0.08, 0.24), Vector3(-0.11, 0.04, 0.03), black, 0.03)
	U.add_box(body, Vector3(0.18, 0.08, 0.24), Vector3(0.11, 0.04, 0.03), black, 0.03)
	if who == "boss":
		U.add_box(body, Vector3(0.54, 0.6, 0.34), Vector3(0, 0.84, 0), mt, 0.14)
		U.add_sphere(body, 0.27, Vector3(0, 0.78, 0.06), mt, Vector3(1.0, 0.9, 0.9))
		U.add_box(body, Vector3(0.14, 0.34, 0.04), Vector3(0, 0.9, 0.2), U.mat(Color("f2f2f2"), 0.6), 0.02)
		U.add_box(body, Vector3(0.07, 0.3, 0.05), Vector3(0, 0.88, 0.23), U.mat(Color("e8b923"), 0.3, 0.4), 0.02)
	elif who == "bia":
		U.add_box(body, Vector3(0.46, 0.55, 0.28), Vector3(0, 0.82, 0), mt, 0.12)
		U.add_box(body, Vector3(0.3, 0.3, 0.05), Vector3(0, 0.82, 0.15), U.mat(Color("6aa8ea"), 0.7), 0.03)
	else:
		U.add_box(body, Vector3(0.46, 0.55, 0.28), Vector3(0, 0.82, 0), mt, 0.12)
		if who == "player" or who == "rui":
			U.add_box(body, Vector3(0.47, 0.06, 0.29), Vector3(0, 0.78, 0), U.mat(Color("e8f0f0"), 0.3, 0.0, 0.5), 0.02)
		if who == "chief":
			U.add_box(body, Vector3(0.16, 0.07, 0.03), Vector3(0.1, 0.96, 0.15), U.mat(Color("ffd21a"), 0.4), 0.01)
	# head
	U.add_sphere(body, 0.17, Vector3(0, 1.27, 0), ms)
	U.add_sphere(body, 0.025, Vector3(-0.06, 1.3, 0.155), black)
	U.add_sphere(body, 0.025, Vector3(0.06, 1.3, 0.155), black)
	match who:
		"player":
			U.add_box(body, Vector3(0.26, 0.1, 0.1), Vector3(0, 1.17, 0.1), U.mat(Color("2a1a12"), 0.9), 0.04)
		"chief":
			U.add_box(body, Vector3(0.24, 0.04, 0.02), Vector3(0, 1.31, 0.17), black, 0.01)
			U.add_sphere(body, 0.09, Vector3(0, 1.3, -0.17), U.mat(Color("2a1a12"), 0.9))
			U.add_box(body, Vector3(0.2, 0.26, 0.03), Vector3(0.18, 0.85, 0.2), U.mat(Color("a87a4a"), 0.8), 0.02)
		"rui":
			U.add_box(body, Vector3(0.16, 0.025, 0.03), Vector3(0, 1.21, 0.165), black, 0.01)
			U.add_box(body, Vector3(0.1, 0.012, 0.012), Vector3(0.09, 1.18, 0.17), U.mat(Color("e8d8a8"), 0.8), 0.0, Vector3(0, 0, 0.3))
		"boss":
			U.add_box(body, Vector3(0.24, 0.05, 0.05), Vector3(0, 1.21, 0.16), U.mat(Color("c9c9c9"), 0.9), 0.02)
			U.add_sphere(body, 0.07, Vector3(-0.15, 1.3, -0.02), U.mat(Color("c9c9c9"), 0.9))
			U.add_sphere(body, 0.07, Vector3(0.15, 1.3, -0.02), U.mat(Color("c9c9c9"), 0.9))
			U.add_box(body, Vector3(0.12, 0.02, 0.02), Vector3(-0.06, 1.355, 0.15), black, 0.0, Vector3(0, 0, -0.35))
			U.add_box(body, Vector3(0.12, 0.02, 0.02), Vector3(0.06, 1.355, 0.15), black, 0.0, Vector3(0, 0, 0.35))
		"bia":
			U.add_sphere(body, 0.1, Vector3(0, 1.32, -0.2), U.mat(Color("6b3f22"), 0.9))
			U.add_sphere(body, 0.08, Vector3(0, 1.18, -0.24), U.mat(Color("6b3f22"), 0.9))
	if has_hat:
		var hm := U.mat(hat, 0.35)
		var h := U.add_sphere(body, 0.19, Vector3(0, 1.35, 0), hm, Vector3(1.0, 0.62, 1.0))
		U.add_box(body, Vector3(0.36, 0.025, 0.12), Vector3(0, 1.32, 0.17), hm, 0.01)
		if who == "rui":
			h.rotation.x = -0.25
		if who == "chief":
			U.add_box(body, Vector3(0.05, 0.13, 0.36), Vector3(0, 1.41, 0), U.mat(Color("2f6fd6"), 0.4), 0.02)
	# arms
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.29 if who != "boss" else 0.33, 1.02, 0)
	body.add_child(arm_r)
	U.add_box(arm_r, Vector3(0.12, 0.45, 0.12), Vector3(0, -0.2, 0), mt, 0.05)
	U.add_sphere(arm_r, 0.065, Vector3(0, -0.44, 0), ms)
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.29 if who != "boss" else -0.33, 1.02, 0)
	body.add_child(arm_l)
	U.add_box(arm_l, Vector3(0.12, 0.45, 0.12), Vector3(0, -0.2, 0), mt, 0.05)
	U.add_sphere(arm_l, 0.065, Vector3(0, -0.44, 0), ms)
	if who == "bia":
		U.add_box(arm_r, Vector3(0.07, 0.12, 0.02), Vector3(0, -0.5, 0.05), black, 0.01)
		arm_r.rotation.x = -1.0
	if with_label:
		var lab := Label3D.new()
		lab.name = "Name"
		var c: Dictionary = StoryData.CAST[who]
		lab.text = String(c["name"]).replace("{name}", Save.current_name).to_upper()
		lab.font_size = 44
		lab.outline_size = 10
		lab.modulate = Color(String(c["color"]))
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.no_depth_test = true
		lab.position = Vector3(0, 1.85 * scl, 0)
		root.add_child(lab)
	return root

static func arm(fig: Node3D, side := "R") -> Node3D:
	return fig.get_node_or_null("Body/Arm" + side) as Node3D

# idle / angry / sneaky animation, call every frame
static func animate(fig: Node3D, t: float, mode := "idle") -> void:
	var b := fig.get_node_or_null("Body") as Node3D
	if b == null:
		return
	var ar := arm(fig, "R")
	var al := arm(fig, "L")
	match mode:
		"angry":
			b.position.y = absf(sin(t * 10.0)) * 0.06
			if ar:
				ar.rotation.x = -2.6 + sin(t * 16.0) * 0.4
			if al:
				al.rotation.z = -0.4
		"walk":
			b.position.y = absf(sin(t * 12.0)) * 0.05
			if ar:
				ar.rotation.x = sin(t * 12.0) * 0.7
			if al:
				al.rotation.x = -sin(t * 12.0) * 0.7
		"laugh":
			b.position.y = absf(sin(t * 14.0)) * 0.04
			b.rotation.x = -0.15 + sin(t * 14.0) * 0.05
			if ar:
				ar.rotation.x = -0.6
		"wave":
			if ar:
				ar.rotation.z = 2.6 + sin(t * 8.0) * 0.3
		_:
			b.position.y = sin(t * 2.0) * 0.01
			b.rotation.x = 0.0
			if ar and fig.name != "Cast_bia":
				ar.rotation.x = sin(t * 1.5) * 0.1
