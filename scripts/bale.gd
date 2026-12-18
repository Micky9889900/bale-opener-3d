class_name Bale
extends Node3D

enum { WRAPPED, OPEN }
const SIZE := Vector3(1.1, 0.9, 0.8)
const KG_MAX := 200.0

var state := WRAPPED
var kg := KG_MAX
var base_y := 0.0
var carried := false
var below: Bale = null
var above: Bale = null
var slot := -1
var in_truck := false
var in_camion := false
var is_golden := false
var rack_idx := -1
var material_id := "cotton"
var has_metal := false
var mat_tag: Label3D

var pivot: Node3D
var core: MeshInstance3D
var wrap_mi: MeshInstance3D
var straps: Array[MeshInstance3D] = []
var body: StaticBody3D
var metal_node: Node3D
var metal_label: Label3D
var _t := 0.0

func _ready() -> void:
	pivot = Node3D.new()
	add_child(pivot)
	core = U.add_box(pivot, SIZE, Vector3(0, SIZE.y * 0.5, 0), U.cotton_mat(), 0.17)
	wrap_mi = U.add_box(pivot, SIZE + Vector3(0.045, 0.045, 0.045), Vector3(0, SIZE.y * 0.5, 0), U.wrap_mat(), 0.18)
	wrap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# v2.3: tensioned metallic steel wire/bands on real cotton/fibre bales
	var sm := U.mat(Color("9aa3ad"), 0.24, 0.85)
	for x in [-0.34, 0.0, 0.34]:
		straps.append(U.add_box(pivot, Vector3(0.075, SIZE.y + 0.07, SIZE.z + 0.07), Vector3(x, SIZE.y * 0.5, 0), sm, 0.03))
	straps.append(U.add_box(pivot, Vector3(SIZE.x + 0.07, 0.075, SIZE.z + 0.07), Vector3(0, SIZE.y * 0.52, 0), sm, 0.03))
	body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = SIZE
	cs.shape = bs
	cs.position = Vector3(0, SIZE.y * 0.5, 0)
	body.add_child(cs)
	add_child(body)

func set_material(mat_id: String) -> void:
	material_id = mat_id
	var md := Econ.material_def(mat_id)
	var bcol := Color(String(md["bale"]))
	var scol := Color(String(md["strap"]))
	var gloss := float(md.get("gloss", 0.85))
	if core and is_instance_valid(core):
		if mat_id == "cotton":
			core.material_override = U.cotton_mat()
		else:
			core.material_override = U.tex_mat("mat_bale_" + mat_id, Color(1, 1, 1), U.noise_tex("mat_bale_" + mat_id, 0.09, bcol.darkened(0.08), bcol.lightened(0.08), 4), 1.6, gloss)
	# Keep metallic steel bands shiny grey, with subtle material tint on the horizontal belly band
	var steel_m := U.mat(Color("a2acb6"), 0.22, 0.88)
	var tag_m := U.mat(scol, 0.35, 0.3)
	for i in straps.size():
		if is_instance_valid(straps[i]):
			straps[i].material_override = tag_m if i == straps.size() - 1 else steel_m
	if wrap_mi and is_instance_valid(wrap_mi):
		wrap_mi.material_override = U.wrap_mat()
	if mat_tag == null and pivot != null:
		mat_tag = Label3D.new()
		mat_tag.font_size = 56
		mat_tag.outline_size = 14
		mat_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mat_tag.no_depth_test = true
		mat_tag.position = Vector3(0, SIZE.y + 0.22, 0)
		pivot.add_child(mat_tag)
	if mat_tag != null:
		mat_tag.text = String(md["code"])
		mat_tag.modulate = Color(String(md["col"])).lightened(0.25)
		mat_tag.visible = mat_id != "cotton" or rack_idx >= 0 or in_camion

func strap_count() -> int:
	match material_id:
		"viscose":
			return 2
		"lyocell", "elastane":
			return 4
	return 3

func top_y() -> float:
	return base_y + SIZE.y * pivot.scale.y

func set_collidable(on: bool) -> void:
	body.collision_layer = 1 if on else 0

func update_height() -> void:
	if state == OPEN:
		pivot.scale.y = maxf(0.07, kg / KG_MAX)

func open_bale() -> void:
	if state == OPEN:
		return
	state = OPEN
	for s in straps:
		var tw := create_tween()
		var dirv := Vector3(randf_range(-1.0, 1.0), 1.3, randf_range(0.6, 1.6))
		tw.set_parallel(true)
		tw.tween_property(s, "position", s.position + dirv, 0.55)
		tw.tween_property(s, "rotation", Vector3(randf() * 3.0, randf() * 3.0, randf() * 3.0), 0.55)
		tw.tween_property(s, "scale", Vector3(0.01, 0.01, 0.01), 0.4).set_delay(0.15)
		tw.chain().tween_callback(s.queue_free)
	straps.clear()
	if is_instance_valid(wrap_mi):
		var wm := (wrap_mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		wrap_mi.material_override = wm
		var tw2 := create_tween()
		tw2.set_parallel(true)
		tw2.tween_property(wrap_mi, "scale", Vector3(1.25, 1.35, 1.25), 0.6)
		tw2.tween_property(wrap_mi, "position:y", SIZE.y * 1.3, 0.6)
		tw2.tween_property(wm, "albedo_color:a", 0.0, 0.6)
		tw2.chain().tween_callback(wrap_mi.queue_free)
	core.material_override = U.fluff_mat()
	var fm := U.fluff_mat()
	for i in 10:
		var p := Vector3(randf_range(-0.42, 0.42), SIZE.y - 0.03, randf_range(-0.28, 0.28))
		U.add_sphere(pivot, randf_range(0.12, 0.2), p, fm, Vector3(1.3, 0.5, 1.1), 10)
	core.scale = Vector3(0.95, 0.95, 0.95)
	var tw3 := create_tween()
	tw3.tween_property(core, "scale", Vector3(1.05, 1.0, 1.07), 0.35).set_trans(Tween.TRANS_BACK)

func set_metal(on: bool) -> void:
	has_metal = on
	if on and metal_node == null:
		metal_node = Node3D.new()
		add_child(metal_node)
		U.add_cyl(metal_node, 0.06, 0.26, Vector3(0.22, 0.04, 0.05), U.mat(Color("6b7480"), 0.3, 0.9), Vector3(0, 0.4, PI / 2))
		U.add_cyl(metal_node, 0.3, 0.025, Vector3(0.22, 0.0, 0.05), U.mat(Color("ff2b2b"), 0.5, 0.0, 3.0))
		metal_label = Label3D.new()
		metal_label.text = "!"
		metal_label.font_size = 110
		metal_label.outline_size = 28
		metal_label.modulate = Color("ff3b30")
		metal_label.outline_modulate = Color.WHITE
		metal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		metal_label.no_depth_test = true
		metal_label.position = Vector3(0.22, 0.75, 0.05)
		metal_node.add_child(metal_label)
	if metal_node:
		metal_node.visible = on

func _process(delta: float) -> void:
	_t += delta
	if metal_node and metal_node.visible:
		metal_node.position.y = top_y() - base_y
		metal_label.position.y = 0.75 + sin(_t * 6.0) * 0.08

func set_golden(on := true) -> void:
	is_golden = on
	if not on:
		return
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("ffd54f")
	gmat.metallic = 0.85
	gmat.roughness = 0.22
	gmat.emission_enabled = true
	gmat.emission = Color("ffae00")
	gmat.emission_energy_multiplier = 0.45
	if core:
		core.material_override = gmat
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("fff5c0")
	smat.metallic = 0.95
	smat.roughness = 0.15
	for st in straps:
		st.material_override = smat
	if get_node_or_null("GoldLbl") == null:
		var lb := Label3D.new()
		lb.name = "GoldLbl"
		lb.text = "GOLDEN BALE"
		lb.font_size = 34
		lb.outline_size = 10
		lb.modulate = Color("ffd21a")
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.position = Vector3(0, 1.38, 0)
		add_child(lb)
