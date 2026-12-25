class_name WorldGeometryBuilder
extends RefCounted

## Merges all static Village, Forest, Temple Causeway, Fort Town, Mountain Path,
## Mountain Cave Interior (with Lava Bridge), and Dark Palace geometry into just
## 3 ArrayMeshes (exterior_mesh, interior_mesh, emissive_mesh) to keep Fort Town
## and all other zones well below 130 draw calls on mobile GL Compatibility.

class BuildResult:
	var exterior_mesh: ArrayMesh
	var interior_mesh: ArrayMesh
	var emissive_mesh: ArrayMesh

static func build_all(shrines: Array, fort: Vector3, cave: Vector3, smith: Vector3, bow_chest: Vector3, cave_chest: Vector3) -> BuildResult:
	var res := BuildResult.new()
	var ext_st := SurfaceTool.new()
	ext_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var int_st := SurfaceTool.new()
	int_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var em_st := SurfaceTool.new()
	em_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_exterior(ext_st, em_st, shrines, fort, cave, smith, bow_chest)
	_build_cave_interior(int_st, em_st, shrines, cave_chest)
	_build_dark_palace(int_st, em_st, shrines)

	res.exterior_mesh = ext_st.commit()
	res.interior_mesh = int_st.commit()
	res.emissive_mesh = em_st.commit()
	return res

# ------------------------------------------------------------------------------
# Exterior: Village, Forest, Paths, Fort Town, Mountain Ramp & Summit
# ------------------------------------------------------------------------------

static func _build_exterior(ext_st: SurfaceTool, em_st: SurfaceTool, shrines: Array, fort: Vector3, cave: Vector3, smith: Vector3, bow_chest: Vector3) -> void:
	# Forest & Village ground discs
	_add_cylinder(ext_st, Vector3(0, -0.26, 30), 12.0, 12.0, 0.5, 24, Color(0.16, 0.26, 0.12))
	_add_cylinder(ext_st, Vector3(0, -0.26, 54), 9.0, 9.0, 0.5, 20, Color(0.45, 0.32, 0.2))
	# Connecting strips (rects + north path)
	_add_box(ext_st, Vector3(0, -0.255, 15), Vector3(6, 0.5, 14), Color(0.4, 0.3, 0.22))
	_add_box(ext_st, Vector3(0, -0.255, 43.5), Vector3(6, 0.5, 9), Color(0.4, 0.3, 0.22))
	_add_box(ext_st, Vector3(0, -0.255, -13.5), Vector3(6, 0.5, 9), Color(0.4, 0.3, 0.22))
	# Forest trees ring
	for i in 24:
		var p := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 13.0
		if absf(p.x) > 4.0:
			_add_cylinder(ext_st, p + Vector3(0, 2.0, 30), 0.02, 1.2, 4.0, 8, Color(0.08, 0.22, 0.12))
	# Village huts + pitched roofs
	var huts := [Vector3(-10, 1, 50), Vector3(10, 1, 50), Vector3(-10, 1, 58), Vector3(10, 1, 58)]
	for h in huts:
		_add_box(ext_st, h, Vector3(3.0, 2.0, 3.0), Color(0.7, 0.55, 0.35))
		_add_prism_roof(ext_st, h + Vector3(0, 1.0, 0), Vector3(3.6, 1.4, 3.4), Color(0.55, 0.18, 0.1))
	# Bow chest base in Forest
	_add_box(ext_st, bow_chest + Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), Color(0.45, 0.25, 0.08))
	# Outdoor shrine pedestals & glowing crystals (0..2)
	for i in range(mini(3, shrines.size())):
		var sp: Vector3 = shrines[i]
		_add_cylinder(ext_st, sp + Vector3(2.4, 0.35, 0), 0.34, 0.44, 0.7, 8, Color(0.32, 0.30, 0.36))
		_add_cylinder(em_st, sp + Vector3(2.4, 1.05, 0), 0.12, 0.26, 0.9, 6, Color(0.18, 0.92, 0.95))

	# Fort Town floor, causeway, walls, stalls, forge anvil
	_add_cylinder(ext_st, fort + Vector3(0, -0.26, 0), 11.8, 11.8, 0.5, 24, Color(0.45, 0.38, 0.3))
	_add_box(ext_st, Vector3(0, -0.26, -24.5), Vector3(5.6, 0.5, 31.0), Color(0.4, 0.3, 0.22))
	# Fort perimeter crenellated wall blocks (merged into exterior_mesh = 0 extra DC!)
	for i in 28:
		var p := Vector3(cos(TAU * i / 28.0), 0, sin(TAU * i / 28.0)) * 12.8
		if absf(p.x) > 4.0:
			var yaw := atan2(p.x, p.z)
			_add_rotated_box(ext_st, fort + p + Vector3(0, 1.5, 0), Vector3(2.8, 3.0, 2.8), yaw, Color(0.6, 0.42, 0.28))
			if i % 2 == 0:
				_add_rotated_box(ext_st, fort + p + Vector3(0, 3.25, 0), Vector3(1.1, 0.55, 1.1), yaw, Color(0.50, 0.34, 0.22))
	# Market stalls & awnings + Lohar Kaka's anvil
	var stalls := [Vector3(-6, 0, -47), Vector3(-6, 0, -54), Vector3(6, 0, -45)]
	for s in stalls:
		_add_box(ext_st, s + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.0), Color(0.45, 0.28, 0.12))
		_add_box(ext_st, s + Vector3(0, 2.0, 0), Vector3(2.0, 0.15, 1.6), Color(0.8, 0.2, 0.15))
		_add_box(ext_st, s + Vector3(-0.7, 1.25, -0.45), Vector3(0.12, 1.5, 0.12), Color(0.32, 0.2, 0.1))
		_add_box(ext_st, s + Vector3(0.7, 1.25, -0.45), Vector3(0.12, 1.5, 0.12), Color(0.32, 0.2, 0.1))
	_add_box(ext_st, smith + Vector3(1.1, 0.3, 0), Vector3(0.9, 0.6, 0.5), Color(0.2, 0.2, 0.22))
	# Small glowing forge ember brazier next to Lohar Kaka
	_add_cylinder(ext_st, smith + Vector3(1.1, 0.35, -1.2), 0.36, 0.28, 0.7, 6, Color(0.2, 0.18, 0.2))
	_add_cylinder(em_st, smith + Vector3(1.1, 0.85, -1.2), 0.04, 0.26, 0.45, 6, Color(1.0, 0.48, 0.12))

	# Mountain ramp (z=-62..z=-74, rises y=0->3) & cave mouth summit
	_add_pitched_box(ext_st, Vector3(0, 1.3, -68), Vector3(6.4, 0.4, 12.4), atan(0.25), Color(0.36, 0.3, 0.26))
	_add_cylinder(ext_st, cave + Vector3(0, 1.29, 0), 9.2, 10.5, 3.4, 20, Color(0.34, 0.29, 0.27))
	# Cave entrance cliff arch framing the doorway behind Captain Kaal
	_add_box(ext_st, Vector3(-5.8, 6.0, -93), Vector3(6.4, 7.2, 4.0), Color(0.24, 0.20, 0.20))
	_add_box(ext_st, Vector3(5.8, 6.0, -93), Vector3(6.4, 7.2, 4.0), Color(0.24, 0.20, 0.20))
	_add_box(ext_st, Vector3(0, 8.8, -93), Vector3(6.2, 2.6, 4.2), Color(0.22, 0.19, 0.20))
	# Rocky cliff flanks outside cave entrance
	_add_box(ext_st, Vector3(-11.5, 6.8, -94), Vector3(6.0, 9.0, 5.5), Color(0.20, 0.17, 0.18))
	_add_box(ext_st, Vector3(11.5, 6.8, -94), Vector3(6.0, 9.0, 5.5), Color(0.20, 0.17, 0.18))

# ------------------------------------------------------------------------------
# Mountain Cave Interior (z = -95 to -146, floor y = 3.0) + Lava Bridge
# ------------------------------------------------------------------------------

static func _build_cave_interior(int_st: SurfaceTool, em_st: SurfaceTool, shrines: Array, cave_chest: Vector3) -> void:
	var dark_rock := Color(0.14, 0.11, 0.12)
	var rock_mid := Color(0.20, 0.16, 0.16)
	var rock_light := Color(0.26, 0.20, 0.19)
	var basalt := Color(0.11, 0.09, 0.10)

	# Entry tunnel (z=-93..-97)
	_add_box(int_st, Vector3(0, 2.75, -95.0), Vector3(6.0, 0.5, 5.0), rock_mid)
	# Entry chamber floor (z=-97..-113, x=-10..10)
	_add_box(int_st, Vector3(0, 2.75, -105.0), Vector3(20.0, 0.5, 16.0), rock_mid)
	# Cave side walls & high arched ceiling along entire cave (z=-94..-145)
	for x_side in [-10.5, 10.5]:
		_add_box(int_st, Vector3(x_side, 6.5, -119.5), Vector3(2.2, 10.0, 51.0), dark_rock)
	# Faceted rocky pilasters for visual depth
	for z_p in [-100.0, -108.0, -116.0, -124.0, -132.0, -140.0]:
		_add_box(int_st, Vector3(-8.8, 6.6, z_p), Vector3(1.8, 8.2, 2.0), rock_mid)
		_add_box(int_st, Vector3(8.8, 6.6, z_p), Vector3(1.8, 8.2, 2.0), rock_mid)
	# High ceiling slabs (leaves camera plenty of clearance above y=3.0)
	_add_box(int_st, Vector3(0, 11.4, -119.5), Vector3(23.0, 1.4, 51.0), basalt)
	_add_box(int_st, Vector3(-6.2, 10.1, -119.5), Vector3(6.5, 1.8, 50.0), dark_rock)
	_add_box(int_st, Vector3(6.2, 10.1, -119.5), Vector3(6.5, 1.8, 50.0), dark_rock)

	# Cave Shrine pedestal & cyan crystal (SHRINES[3])
	if shrines.size() > 3:
		var sp: Vector3 = shrines[3]
		_add_cylinder(int_st, sp + Vector3(2.2, 0.35, 0), 0.34, 0.44, 0.7, 8, Color(0.28, 0.25, 0.30))
		_add_cylinder(em_st, sp + Vector3(2.2, 1.05, 0), 0.12, 0.26, 0.9, 6, Color(0.18, 0.92, 0.95))

	# Treasure chest base & alcove platform in cave
	_add_box(int_st, cave_chest + Vector3(0, -0.05, 0), Vector3(2.6, 0.2, 2.6), rock_light)
	_add_box(int_st, cave_chest + Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.8), Color(0.38, 0.22, 0.08))

	# Lava pit cavern floor & glowing magma surface (z=-113..-129, y=1.55)
	_add_box(int_st, Vector3(0, 1.0, -121.0), Vector3(19.0, 0.6, 17.0), basalt)
	_add_box(em_st, Vector3(0, 1.52, -121.0), Vector3(18.6, 0.12, 16.4), Color(1.0, 0.32, 0.04))
	# Brighter molten lava vein strips across the pit
	for z_v in [-115.5, -120.5, -125.5]:
		_add_box(em_st, Vector3(0, 1.60, z_v), Vector3(17.5, 0.06, 1.15), Color(1.0, 0.68, 0.10))
	# Cliff edges facing lava pit
	_add_box(int_st, Vector3(0, 2.15, -112.8), Vector3(19.0, 1.5, 0.8), dark_rock)
	_add_box(int_st, Vector3(0, 2.15, -129.2), Vector3(19.0, 1.5, 0.8), dark_rock)

	# Narrow stone lava bridge (x=-1.85..1.85, z=-112.8..-129.2, top y=3.0)
	_add_box(int_st, Vector3(0, 2.75, -121.0), Vector3(3.7, 0.5, 16.8), rock_light)
	# Under-bridge arch ribs
	for z_r in [-116.5, -121.0, -125.5]:
		_add_box(int_st, Vector3(0, 2.15, z_r), Vector3(3.2, 0.8, 0.9), dark_rock)
	# Small warning bollards along bridge edges (visual edge readability!)
	for z_b in [-114.5, -118.8, -123.2, -127.5]:
		for bx in [-1.72, 1.72]:
			_add_box(int_st, Vector3(bx, 3.22, z_b), Vector3(0.28, 0.44, 0.28), rock_mid)
			_add_box(em_st, Vector3(bx, 3.48, z_b), Vector3(0.18, 0.10, 0.18), Color(1.0, 0.52, 0.10))

	# Cave exit landing (z=-129..-144) & tunnel to Dark Palace (z=-144..-149)
	_add_box(int_st, Vector3(0, 2.75, -136.5), Vector3(19.0, 0.5, 15.0), rock_mid)
	_add_box(int_st, Vector3(0, 2.75, -145.5), Vector3(7.0, 0.5, 5.0), Color(0.12, 0.10, 0.16))
	# Archway separating Cave -> Dark Palace (z=-144.5)
	_add_box(int_st, Vector3(-5.8, 6.2, -144.5), Vector3(6.2, 6.8, 2.4), Color(0.10, 0.08, 0.14))
	_add_box(int_st, Vector3(5.8, 6.2, -144.5), Vector3(6.2, 6.8, 2.4), Color(0.10, 0.08, 0.14))
	_add_box(int_st, Vector3(0, 8.8, -144.5), Vector3(6.4, 2.2, 2.6), Color(0.10, 0.08, 0.14))
	_add_box(em_st, Vector3(0, 7.65, -143.2), Vector3(5.2, 0.22, 0.2), Color(0.12, 0.90, 0.82))

	# Wall torches & emissive flame cones inside the cave
	for z_t in [-99.0, -107.0, -115.0, -127.0, -134.0, -140.0]:
		for sx in [-7.6, 7.6]:
			_add_cylinder(int_st, Vector3(sx, 4.3, z_t), 0.12, 0.16, 2.6, 6, basalt)
			_add_cylinder(int_st, Vector3(sx, 5.65, z_t), 0.30, 0.18, 0.28, 6, Color(0.28, 0.22, 0.18))
			_add_cylinder(em_st, Vector3(sx, 6.08, z_t), 0.03, 0.22, 0.65, 6, Color(1.0, 0.58, 0.12))

# ------------------------------------------------------------------------------
# Dark Palace & Vritra Throne Room (z = -146 to -206, floor y = 3.0)
# ------------------------------------------------------------------------------

static func _build_dark_palace(int_st: SurfaceTool, em_st: SurfaceTool, shrines: Array) -> void:
	var obsidian := Color(0.08, 0.07, 0.12)
	var stone_dark := Color(0.13, 0.10, 0.18)
	var purple := Color(0.36, 0.15, 0.56)
	var purple_light := Color(0.55, 0.24, 0.82)
	var teal := Color(0.06, 0.86, 0.78)
	var violet_glow := Color(0.76, 0.25, 0.98)

	# Outer Palace Courtyard (z=-147..-172, x=-13..13)
	_add_box(int_st, Vector3(0, 2.75, -159.5), Vector3(26.0, 0.5, 25.0), obsidian)
	# Central teal-bordered runner leading toward the Boss Door
	_add_box(int_st, Vector3(0, 3.01, -159.5), Vector3(4.6, 0.04, 24.0), purple)
	_add_box(em_st, Vector3(-2.35, 3.02, -159.5), Vector3(0.22, 0.05, 23.6), teal)
	_add_box(em_st, Vector3(2.35, 3.02, -159.5), Vector3(0.22, 0.05, 23.6), teal)
	# Palace courtyard side walls
	for sx in [-13.4, 13.4]:
		_add_box(int_st, Vector3(sx, 7.2, -159.5), Vector3(1.6, 9.0, 26.0), stone_dark)
		_add_box(int_st, Vector3(sx, 11.4, -159.5), Vector3(2.0, 0.7, 26.0), purple)
	# Courtyard colonnade pillars with purple bands & teal rune strips
	for z_p in [-152.0, -160.0, -168.0]:
		for sx in [-9.2, 9.2]:
			_add_cylinder(int_st, Vector3(sx, 7.2, z_p), 0.72, 0.85, 8.4, 8, stone_dark)
			_add_box(int_st, Vector3(sx, 4.0, z_p), Vector3(1.85, 0.6, 1.85), purple)
			_add_box(int_st, Vector3(sx, 10.6, z_p), Vector3(2.0, 0.6, 2.0), purple)
			_add_box(em_st, Vector3(sx, 7.2, z_p + (0.78 if sx < 0 else -0.78)), Vector3(0.18, 4.8, 0.18), teal)
			# Floating violet brazier flame beside pillar
			_add_cylinder(em_st, Vector3(sx * 0.78, 4.35, z_p), 0.04, 0.24, 0.7, 6, violet_glow)
			_add_cylinder(int_st, Vector3(sx * 0.78, 3.65, z_p), 0.28, 0.20, 1.0, 6, obsidian)

	# Palace Shrine before Boss Door (SHRINES[4])
	if shrines.size() > 4:
		var sp: Vector3 = shrines[4]
		_add_cylinder(int_st, sp + Vector3(2.2, 0.35, 0), 0.36, 0.46, 0.7, 8, stone_dark)
		_add_cylinder(em_st, sp + Vector3(2.2, 1.05, 0), 0.14, 0.28, 0.95, 6, teal)

	# Grand Boss Doorway wall at z=-172.0 (opening x=-3.6..3.6)
	_add_box(int_st, Vector3(-8.5, 7.4, -172.0), Vector3(10.0, 9.2, 2.0), stone_dark)
	_add_box(int_st, Vector3(8.5, 7.4, -172.0), Vector3(10.0, 9.2, 2.0), stone_dark)
	_add_box(int_st, Vector3(0, 10.5, -172.0), Vector3(8.2, 3.2, 2.4), purple)
	_add_box(em_st, Vector3(0, 8.8, -170.8), Vector3(7.4, 0.26, 0.2), violet_glow)
	_add_box(em_st, Vector3(-3.8, 5.8, -170.8), Vector3(0.24, 5.6, 0.2), teal)
	_add_box(em_st, Vector3(3.8, 5.8, -170.8), Vector3(0.24, 5.6, 0.2), teal)

	# Vritra Throne Arena (center (0, 3.0, -190), radius 14.2)
	var arena_c := Vector3(0, 2.75, -190.0)
	_add_cylinder(int_st, arena_c, 15.0, 15.4, 0.5, 28, obsidian)
	# Concentric glowing purple/teal ritual sigil rings on the arena floor
	_add_ring(em_st, Vector3(0, 3.01, -190.0), 11.4, 11.8, 0.04, 28, teal)
	_add_ring(em_st, Vector3(0, 3.01, -190.0), 6.2, 6.55, 0.04, 24, violet_glow)
	# Passage from boss door into arena
	_add_box(int_st, Vector3(0, 2.75, -175.0), Vector3(7.6, 0.5, 6.0), obsidian)

	# Spiked dark obsidian perimeter pillars around the throne arena
	for i in 10:
		var a := (float(i) + 0.5) * TAU / 10.0
		var p := Vector3(cos(a) * 14.8, 3.0, -190.0 + sin(a) * 14.8)
		# Keep south doorway clear
		if p.z > -177.0 and absf(p.x) < 5.0:
			continue
		_add_cylinder(int_st, p + Vector3(0, 5.2, 0), 0.55, 0.95, 10.4, 6, stone_dark)
		_add_cylinder(int_st, p + Vector3(0, 11.6, 0), 0.05, 0.65, 2.6, 6, purple_light)
		_add_box(em_st, p + Vector3(0, 4.8, 0), Vector3(0.32, 3.8, 0.32), teal if i % 2 == 0 else violet_glow)

	# Asura King Vritra's Throne at north edge (0, 3.0, -202.5)
	var th := Vector3(0, 3.0, -202.2)
	_add_box(int_st, th + Vector3(0, 0.35, 0), Vector3(6.8, 0.7, 4.2), stone_dark)
	_add_box(int_st, th + Vector3(0, 1.0, -0.4), Vector3(4.2, 0.6, 2.6), purple)
	_add_box(int_st, th + Vector3(0, 3.6, -1.2), Vector3(3.4, 5.2, 0.8), obsidian)
	_add_box(int_st, th + Vector3(-1.8, 2.2, -0.4), Vector3(0.6, 2.2, 2.0), stone_dark)
	_add_box(int_st, th + Vector3(1.8, 2.2, -0.4), Vector3(0.6, 2.2, 2.0), stone_dark)
	_add_box(em_st, th + Vector3(0, 4.4, -0.76), Vector3(1.2, 2.6, 0.16), violet_glow)
	_add_cylinder(em_st, th + Vector3(-2.4, 1.6, 1.4), 0.05, 0.25, 0.8, 6, teal)
	_add_cylinder(em_st, th + Vector3(2.4, 1.6, 1.4), 0.05, 0.25, 0.8, 6, teal)

# ------------------------------------------------------------------------------
# Low-level flat-shaded primitive builders (matches ArenaGeometryBuilder winding)
# ------------------------------------------------------------------------------

static func _add_flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n); st.set_color(color); st.add_vertex(a)
	st.set_normal(n); st.set_color(color); st.add_vertex(b)
	st.set_normal(n); st.set_color(color); st.add_vertex(c)

static func _add_flat_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_add_flat_tri(st, a, b, c, color)
	_add_flat_tri(st, a, c, d, color)

static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	_add_rotated_box(st, center, size, 0.0, color)

static func _add_rotated_box(st: SurfaceTool, center: Vector3, size: Vector3, yaw: float, color: Color) -> void:
	_add_xf_box(st, Transform3D(Basis(Vector3.UP, yaw), center), size, color)

static func _add_pitched_box(st: SurfaceTool, center: Vector3, size: Vector3, pitch: float, color: Color) -> void:
	_add_xf_box(st, Transform3D(Basis(Vector3.RIGHT, pitch), center), size, color)

static func _add_xf_box(st: SurfaceTool, xf: Transform3D, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	var v0 := xf * Vector3(-h.x, -h.y, -h.z)
	var v1 := xf * Vector3( h.x, -h.y, -h.z)
	var v2 := xf * Vector3( h.x, -h.y,  h.z)
	var v3 := xf * Vector3(-h.x, -h.y,  h.z)
	var v4 := xf * Vector3(-h.x,  h.y, -h.z)
	var v5 := xf * Vector3( h.x,  h.y, -h.z)
	var v6 := xf * Vector3( h.x,  h.y,  h.z)
	var v7 := xf * Vector3(-h.x,  h.y,  h.z)
	_add_flat_quad(st, v7, v6, v2, v3, color)
	_add_flat_quad(st, v5, v4, v0, v1, color)
	_add_flat_quad(st, v6, v5, v1, v2, color)
	_add_flat_quad(st, v4, v7, v3, v0, color)
	_add_flat_quad(st, v4, v5, v6, v7, color.lightened(0.06))
	_add_flat_quad(st, v3, v2, v1, v0, color.darkened(0.10))

static func _add_prism_roof(st: SurfaceTool, base_center: Vector3, size: Vector3, color: Color) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var hy := size.y
	var b0 := base_center + Vector3(-hx, 0, -hz)
	var b1 := base_center + Vector3( hx, 0, -hz)
	var b2 := base_center + Vector3( hx, 0,  hz)
	var b3 := base_center + Vector3(-hx, 0,  hz)
	var t0 := base_center + Vector3(-hx, hy, 0)
	var t1 := base_center + Vector3( hx, hy, 0)
	_add_flat_quad(st, b3, b2, t1, t0, color)
	_add_flat_quad(st, b1, b0, t0, t1, color.darkened(0.08))
	_add_flat_tri(st, b0, b3, t0, color.darkened(0.12))
	_add_flat_tri(st, b2, b1, t1, color.darkened(0.12))

static func _add_cylinder(st: SurfaceTool, center: Vector3, top_r: float, bot_r: float, height: float, segs: int, color: Color) -> void:
	var hy := height * 0.5
	var top_c := center + Vector3(0.0, hy, 0.0)
	var bot_c := center - Vector3(0.0, hy, 0.0)
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var t0 := top_c + Vector3(cos(a0) * top_r, 0.0, sin(a0) * top_r)
		var t1 := top_c + Vector3(cos(a1) * top_r, 0.0, sin(a1) * top_r)
		var b0 := bot_c + Vector3(cos(a0) * bot_r, 0.0, sin(a0) * bot_r)
		var b1 := bot_c + Vector3(cos(a1) * bot_r, 0.0, sin(a1) * bot_r)
		_add_flat_quad(st, t1, t0, b0, b1, color)
		if top_r > 0.001:
			_add_flat_tri(st, top_c, t0, t1, color.lightened(0.06))
		if bot_r > 0.001:
			_add_flat_tri(st, bot_c, b1, b0, color.darkened(0.10))

static func _add_ring(st: SurfaceTool, center: Vector3, inner_r: float, outer_r: float, height: float, segs: int, color: Color) -> void:
	var y_top := center.y + height * 0.5
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var it0 := Vector3(center.x + cos(a0) * inner_r, y_top, center.z + sin(a0) * inner_r)
		var it1 := Vector3(center.x + cos(a1) * inner_r, y_top, center.z + sin(a1) * inner_r)
		var ot0 := Vector3(center.x + cos(a0) * outer_r, y_top, center.z + sin(a0) * outer_r)
		var ot1 := Vector3(center.x + cos(a1) * outer_r, y_top, center.z + sin(a1) * outer_r)
		_add_flat_quad(st, it0, ot0, ot1, it1, color)
