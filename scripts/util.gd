class_name U
extends RefCounted

static var _mats := {}
static var _meshes := {}
static var _tex := {}

static func mat(col: Color, rough := 0.7, metal := 0.0, emis := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [col.to_html(), rough, metal, emis]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	_mats[key] = m
	return m

static func tex_mat(id: String, col: Color, tex: Texture2D, uvs: float, rough := 0.9) -> StandardMaterial3D:
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uvs, uvs, uvs)
	_mats[id] = m
	return m

static func noise_tex(id: String, freq: float, lo: Color, hi: Color, octaves := 3, cellular := false) -> Texture2D:
	if _tex.has(id):
		return _tex[id]
	var n := FastNoiseLite.new()
	n.frequency = freq
	n.fractal_octaves = octaves
	if cellular:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	var g := Gradient.new()
	g.set_color(0, lo)
	g.set_color(1, hi)
	t.color_ramp = g
	_tex[id] = t
	return t

static func stripe_tex() -> Texture2D:
	if _tex.has("stripe"):
		return _tex["stripe"]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var v := ((x + y) >> 4) & 1
			img.set_pixel(x, y, Color("f5c518") if v == 0 else Color("26282c"))
	var t := ImageTexture.create_from_image(img)
	_tex["stripe"] = t
	return t

static func stripe_mat() -> StandardMaterial3D:
	if _mats.has("stripe"):
		return _mats["stripe"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = stripe_tex()
	m.roughness = 0.6
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.2, 1.2, 1.2)
	_mats["stripe"] = m
	return m

static func cotton_mat() -> StandardMaterial3D:
	return tex_mat("cotton", Color(1, 1, 1), noise_tex("cotton", 0.09, Color("e9e4da"), Color("fbfaf6"), 4), 1.6, 1.0)

static func fluff_mat() -> StandardMaterial3D:
	return tex_mat("fluff", Color(1, 1, 1), noise_tex("fluff", 0.05, Color("ddd7cb"), Color("ffffff"), 5, true), 2.2, 1.0)

static func wrap_mat() -> StandardMaterial3D:
	if _mats.has("wrap"):
		return _mats["wrap"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.95, 1.0, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.12
	m.metallic_specular = 0.9
	_mats["wrap"] = m
	return m

static func _uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector2(p.z, -p.y)
	if a.y >= a.z:
		return Vector2(p.x, p.z)
	return Vector2(p.x, -p.y)

static func bbox(size: Vector3, bevel := 0.08) -> Mesh:
	var key := "bb%s_%.3f" % [size, bevel]
	if _meshes.has(key):
		return _meshes[key]
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	if b < 0.004:
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[key] = bm
		return bm
	var hi := h - Vector3(b, b, b)
	var polys: Array = []
	for a in 3:
		for s in [-1.0, 1.0]:
			var o1 := (a + 1) % 3
			var o2 := (a + 2) % 3
			var pts: Array = []
			for c in [[1.0, 1.0], [1.0, -1.0], [-1.0, -1.0], [-1.0, 1.0]]:
				var p := Vector3()
				p[a] = s * h[a]
				p[o1] = c[0] * hi[o1]
				p[o2] = c[1] * hi[o2]
				pts.append(p)
			polys.append(pts)
	for a in 3:
		for c in range(a + 1, 3):
			var t := 3 - a - c
			for sa in [-1.0, 1.0]:
				for sc in [-1.0, 1.0]:
					var pts: Array = []
					for st in [1.0, -1.0]:
						var p := Vector3()
						p[a] = sa * h[a]
						p[c] = sc * hi[c]
						p[t] = st * hi[t]
						pts.append(p)
					for st in [-1.0, 1.0]:
						var p := Vector3()
						p[a] = sa * hi[a]
						p[c] = sc * h[c]
						p[t] = st * hi[t]
						pts.append(p)
					polys.append(pts)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				var pts: Array = []
				for a in 3:
					var p := hi * sg
					p[a] = h[a] * sg[a]
					pts.append(p)
				polys.append(pts)
	var stl := SurfaceTool.new()
	stl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pts in polys:
		var cen := Vector3()
		for p in pts:
			cen += p
		cen /= float(pts.size())
		var p0: Vector3 = pts[0]
		var p1: Vector3 = pts[1]
		var p2: Vector3 = pts[2]
		var n := (p1 - p0).cross(p2 - p0).normalized()
		if n.dot(cen) < 0.0:
			pts.reverse()
			n = -n
		for i in range(1, pts.size() - 1):
			for p in [pts[0], pts[i + 1], pts[i]]:
				stl.set_normal(n)
				stl.set_uv(_uv(p, n))
				stl.add_vertex(p)
	var m := stl.commit()
	_meshes[key] = m
	return m

static func add_mesh(parent: Node, mesh: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func add_box(parent: Node, size: Vector3, pos: Vector3, m: Material, bevel := 0.08, rot := Vector3.ZERO) -> MeshInstance3D:
	return add_mesh(parent, bbox(size, bevel), pos, m, rot)

static func cyl_mesh(r: float, h: float, top := -1.0, seg := 20) -> Mesh:
	var key := "cy%.3f_%.3f_%.3f_%d" % [r, h, top, seg]
	if _meshes.has(key):
		return _meshes[key]
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	_meshes[key] = c
	return c

static func add_cyl(parent: Node, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, top := -1.0, seg := 20) -> MeshInstance3D:
	return add_mesh(parent, cyl_mesh(r, h, top, seg), pos, m, rot)

static func sphere_mesh(r: float, seg := 16) -> Mesh:
	var key := "sp%.3f_%d" % [r, seg]
	if _meshes.has(key):
		return _meshes[key]
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(4, seg / 2)
	_meshes[key] = s
	return s

static func add_sphere(parent: Node, r: float, pos: Vector3, m: Material, scl := Vector3.ONE, seg := 16) -> MeshInstance3D:
	return add_mesh(parent, sphere_mesh(r, seg), pos, m, Vector3.ZERO, scl)

static func solid(parent: Node, size: Vector3, pos: Vector3, rot_y := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	sb.rotation.y = rot_y
	parent.add_child(sb)
	return sb

static func flat(parent: Node, size: Vector2, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := add_box(parent, Vector3(size.x, 0.012, size.y), pos, m, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
