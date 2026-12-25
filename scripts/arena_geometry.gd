class_name ArenaGeometryBuilder
extends RefCounted

## Procedural low-poly geometry builder for the Indian temple courtyard arena.
## Merges static matte geometry, metallic gold/brass trim, torch flames, and
## festive banners into separate ArrayMeshes to minimize draw calls on Android.

const ARENA_RADIUS := 11.5
const PILLAR_COUNT := 8
const PILLAR_RING_RADIUS := 12.2
const TORCH_COUNT := 6
const TORCH_RING_RADIUS := 10.6

# Warm Indian sandstone + peacock teal + ceremonial gold palette (calibrated for sunset lighting)
const COL_SANDSTONE := Color(0.58, 0.40, 0.27)
const COL_SANDSTONE_LIGHT := Color(0.68, 0.49, 0.34)
const COL_SANDSTONE_DARK := Color(0.40, 0.26, 0.19)
const COL_SANDSTONE_RED := Color(0.52, 0.24, 0.17)
const COL_TEAL := Color(0.08, 0.39, 0.40)
const COL_TEAL_LIGHT := Color(0.12, 0.50, 0.49)
const COL_OCHRE := Color(0.72, 0.44, 0.16)
const COL_IVORY := Color(0.78, 0.70, 0.56)
const COL_PORTAL_DARK := Color(0.06, 0.05, 0.10)
const COL_GOLD := Color(0.95, 0.72, 0.20)
const COL_BRASS := Color(0.62, 0.40, 0.15)
const COL_CHARCOAL := Color(0.14, 0.10, 0.09)
const COL_TRUNK := Color(0.28, 0.17, 0.11)
const COL_LEAF_A := Color(0.16, 0.34, 0.18)
const COL_LEAF_B := Color(0.23, 0.42, 0.19)
const COL_LEAF_C := Color(0.11, 0.27, 0.17)
const COL_GROUND := Color(0.36, 0.23, 0.18)
const COL_GROUND_FAR := Color(0.26, 0.16, 0.17)
const COL_MTN_NEAR := Color(0.28, 0.17, 0.27)
const COL_MTN_FAR := Color(0.20, 0.13, 0.26)
const COL_MTN_PEAK := Color(0.38, 0.21, 0.28)
const COL_SAFFRON := Color(0.86, 0.40, 0.10)
const COL_VERMILION := Color(0.68, 0.16, 0.13)


class BuildResult:
	var matte_mesh: ArrayMesh
	var metal_mesh: ArrayMesh
	var floor_mesh: ArrayMesh
	var flames_mesh: ArrayMesh
	var banners_mesh: ArrayMesh
	var pillar_positions: Array[Vector3] = []
	var torch_flame_positions: Array[Vector3] = []
	var lit_torch_positions: Array[Vector3] = []
	var gopuram_position: Vector3 = Vector3(0.0, -0.35, -30.5)


static func build_all() -> BuildResult:
	var res := BuildResult.new()

	var matte_st := SurfaceTool.new()
	matte_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var metal_st := SurfaceTool.new()
	metal_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var flames_st := SurfaceTool.new()
	flames_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var banners_st := SurfaceTool.new()
	banners_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_courtyard_base(matte_st)
	_build_pillars_and_lintels(matte_st, metal_st, banners_st, res)
	_build_gopuram_and_walls(matte_st, metal_st, res.gopuram_position)
	_build_torches_and_diyas(matte_st, metal_st, flames_st, res)
	_build_trees(matte_st)
	_build_distant_mountains(matte_st)

	res.floor_mesh = _build_floor_disc(ARENA_RADIUS, 48)
	res.matte_mesh = matte_st.commit()
	res.metal_mesh = metal_st.commit()
	res.flames_mesh = flames_st.commit()
	res.banners_mesh = banners_st.commit()
	return res


# ------------------------------------------------------------------------------
# Arena floor & courtyard base
# ------------------------------------------------------------------------------

static func _build_floor_disc(radius: float, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0.0, 0.0, 0.0)
	var n := Vector3.UP
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		# Winding for +Y normal in Godot (clockwise looking from +Y)
		st.set_normal(n)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(center)
		st.set_normal(n)
		st.set_uv(Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5))
		st.add_vertex(p0)
		st.set_normal(n)
		st.set_uv(Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5))
		st.add_vertex(p1)
	return st.commit()


static func _build_courtyard_base(st: SurfaceTool) -> void:
	# Main stone rim ring beneath and around the rangoli floor
	_add_ring_band(st, 11.42, 12.65, -0.35, 0.24, 32, COL_SANDSTONE_DARK)
	_add_ring_band(st, 11.50, 12.15, 0.24, 0.34, 32, COL_SANDSTONE_LIGHT)
	_add_ring_band(st, 11.52, 11.72, 0.34, 0.38, 32, COL_TEAL)

	# Outer octagonal sandstone courtyard terrace (Y = -0.35)
	_add_cylinder(st, Vector3(0.0, -0.65, 0.0), 21.8, 21.2, 0.60, 16, COL_SANDSTONE)
	_add_ring_band(st, 19.6, 21.3, -0.35, -0.18, 16, COL_SANDSTONE_DARK)

	# Stepped stone causeway leading north toward the temple gopuram
	for step_i in range(3):
		var y_top := -0.35 + float(3 - step_i) * 0.14
		var z_c := -12.6 - float(step_i) * 0.65
		_add_box(st, Vector3(0.0, y_top - 0.10, z_c), Vector3(5.6 + step_i * 0.5, 0.20, 0.9), COL_SANDSTONE_LIGHT)
	_add_box(st, Vector3(0.0, -0.28, -20.2), Vector3(5.4, 0.16, 12.8), COL_SANDSTONE_LIGHT)
	# Teal inlaid border strips along causeway
	_add_box(st, Vector3(-2.35, -0.20, -20.2), Vector3(0.28, 0.05, 12.4), COL_TEAL)
	_add_box(st, Vector3(2.35, -0.20, -20.2), Vector3(0.28, 0.05, 12.4), COL_TEAL)

	# Wide south ceremonial landing step
	for step_i in range(2):
		var y_top := -0.12 - float(step_i) * 0.14
		_add_box(st, Vector3(0.0, y_top - 0.12, 12.8 + float(step_i) * 0.7), Vector3(4.8 + step_i * 0.6, 0.24, 0.85), COL_SANDSTONE_LIGHT)

	# Outer gentle valley floor extending toward the mountains
	_add_ring_band(st, 20.8, 72.0, -0.45, -0.42, 32, COL_GROUND)
	_add_ring_band(st, 70.0, 145.0, -0.45, 2.2, 32, COL_GROUND_FAR)


# ------------------------------------------------------------------------------
# 8 Carved-look pillars (sandstone + teal accents) & swaying temple pennants
# ------------------------------------------------------------------------------

static func _build_pillars_and_lintels(
	matte_st: SurfaceTool,
	metal_st: SurfaceTool,
	banners_st: SurfaceTool,
	res: BuildResult
) -> void:
	for i in range(PILLAR_COUNT):
		# Offset by 22.5 deg so N/S/E/W sightlines stay open
		var angle := (float(i) + 0.5) * (TAU / float(PILLAR_COUNT))
		var pos := Vector3(cos(angle) * PILLAR_RING_RADIUS, -0.35, sin(angle) * PILLAR_RING_RADIUS)
		var yaw := -angle + PI * 0.5
		res.pillar_positions.append(Vector3(pos.x, 0.0, pos.z))
		_add_carved_pillar(matte_st, metal_st, pos, yaw)

	# Decorative architrave beams & temple pennant garlands connecting pillar pairs
	# Leave North (between 5 & 6) and South (between 1 & 2) open for grand vistas
	var linked_pairs := [
		[0, 1], # SE quadrant
		[2, 3], # SW quadrant
		[3, 4], # W side
		[4, 5], # NW quadrant
		[6, 7], # NE quadrant
		[7, 0], # E side
	]
	for pair in linked_pairs:
		var a: Vector3 = res.pillar_positions[pair[0]]
		var b: Vector3 = res.pillar_positions[pair[1]]
		var mid := (a + b) * 0.5
		var span := a.distance_to(b)
		var dir := (b - a).normalized()
		var yaw := atan2(dir.x, dir.z)

		# Stone top beam connecting paired capitals
		_add_rotated_box(matte_st, Vector3(mid.x, 6.28, mid.z), Vector3(0.56, 0.42, span - 0.5), yaw, COL_SANDSTONE_DARK)
		_add_rotated_box(matte_st, Vector3(mid.x, 6.54, mid.z), Vector3(0.72, 0.16, span - 0.2), yaw, COL_SANDSTONE_LIGHT)
		_add_rotated_box(matte_st, Vector3(mid.x, 6.32, mid.z), Vector3(0.60, 0.12, span - 0.6), yaw, COL_TEAL)

		# Festive swaying pennants along beam underside
		var pennant_count := 7
		for k in range(pennant_count):
			var t0 := lerpf(0.12, 0.88, float(k) / float(pennant_count))
			var t1 := lerpf(0.12, 0.88, float(k + 1) / float(pennant_count))
			var p0 := a.lerp(b, t0)
			var p1 := a.lerp(b, t1)
			var tip_base := (p0 + p1) * 0.5
			var sag := sin(PI * float(k + 0.5) / float(pennant_count)) * 0.28
			var p_top0 := Vector3(p0.x, 6.06 - sag * 0.35, p0.z)
			var p_top1 := Vector3(p1.x, 6.06 - sag * 0.35, p1.z)
			var p_tip := Vector3(tip_base.x, 5.18 - sag, tip_base.z)
			var pcol := COL_SAFFRON if (k % 3 == 0) else (COL_TEAL_LIGHT if (k % 3 == 1) else COL_VERMILION)
			var seed_val := float(pair[0] * 13 + k) * 0.37
			_add_banner_tri(banners_st, p_top0, p_top1, p_tip, pcol, seed_val)


static func _add_carved_pillar(matte_st: SurfaceTool, metal_st: SurfaceTool, base: Vector3, yaw: float) -> void:
	var y := base.y

	# 1. Stepped square plinth
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.26, base.z), Vector3(1.96, 0.52, 1.96), yaw, COL_SANDSTONE_DARK)
	y += 0.52
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.22, base.z), Vector3(1.64, 0.44, 1.64), yaw, COL_SANDSTONE)
	y += 0.44
	# Teal recessed base molding
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.14, base.z), Vector3(1.38, 0.28, 1.38), yaw, COL_TEAL)
	y += 0.28
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.14, base.z), Vector3(1.48, 0.28, 1.48), yaw, COL_SANDSTONE_LIGHT)
	y += 0.28

	# 2. Lower octagonal carved shaft
	_add_cylinder(matte_st, Vector3(base.x, y + 0.85, base.z), 0.56, 0.62, 1.70, 8, COL_SANDSTONE_LIGHT, yaw)
	_add_cylinder(metal_st, Vector3(base.x, y + 0.08, base.z), 0.63, 0.65, 0.16, 8, COL_BRASS, yaw)
	y += 1.70

	# 3. Mid-shaft sculpted square block (kattu) with teal inlay
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.12, base.z), Vector3(1.18, 0.24, 1.18), yaw, COL_SANDSTONE_RED)
	y += 0.24
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.26, base.z), Vector3(1.06, 0.52, 1.06), yaw, COL_SANDSTONE)
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.26, base.z), Vector3(1.12, 0.18, 1.12), yaw, COL_TEAL_LIGHT)
	y += 0.52
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.10, base.z), Vector3(1.16, 0.20, 1.16), yaw, COL_SANDSTONE_DARK)
	y += 0.20

	# 4. Upper tapered octagonal shaft
	_add_cylinder(matte_st, Vector3(base.x, y + 0.82, base.z), 0.45, 0.54, 1.64, 8, COL_SANDSTONE_LIGHT, yaw)
	y += 1.64

	# 5. Lotus neck & brass ring
	_add_cylinder(metal_st, Vector3(base.x, y + 0.08, base.z), 0.52, 0.50, 0.16, 8, COL_GOLD, yaw)
	y += 0.16
	_add_cylinder(matte_st, Vector3(base.x, y + 0.16, base.z), 0.68, 0.46, 0.32, 8, COL_TEAL, yaw)
	y += 0.32

	# 6. Flared Dravidian bracket capital (potika)
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.16, base.z), Vector3(1.42, 0.32, 1.42), yaw, COL_SANDSTONE_LIGHT)
	y += 0.32
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.16, base.z), Vector3(1.92, 0.28, 0.66), yaw, COL_SANDSTONE_RED)
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.16, base.z), Vector3(0.66, 0.28, 1.92), yaw, COL_SANDSTONE_RED)
	y += 0.30

	# 7. Flat square abacus slab + lotus cap
	_add_rotated_box(matte_st, Vector3(base.x, y + 0.16, base.z), Vector3(1.56, 0.32, 1.56), yaw, COL_SANDSTONE_DARK)
	y += 0.32
	_add_cylinder(matte_st, Vector3(base.x, y + 0.14, base.z), 0.48, 0.62, 0.28, 8, COL_OCHRE, yaw)
	y += 0.28
	# Small gold kalasa finial atop each pillar
	_add_cylinder(metal_st, Vector3(base.x, y + 0.20, base.z), 0.08, 0.24, 0.40, 8, COL_GOLD, yaw)
	_add_cylinder(metal_st, Vector3(base.x, y + 0.46, base.z), 0.02, 0.10, 0.18, 6, COL_GOLD, yaw)


# ------------------------------------------------------------------------------
# Monumental Dravidian temple gopuram silhouette & courtyard compound wall
# ------------------------------------------------------------------------------

static func _build_gopuram_and_walls(
	matte_st: SurfaceTool,
	metal_st: SurfaceTool,
	base: Vector3
) -> void:
	var gx := base.x
	var gy := base.y
	var gz := base.z

	# Raised base platform
	_add_box(matte_st, Vector3(gx, gy + 0.55, gz), Vector3(23.5, 1.1, 10.6), COL_SANDSTONE_DARK)
	var y := gy + 1.1

	# Lower gateway wall split around central open portal
	var wall_h := 6.8
	_add_box(matte_st, Vector3(gx - 7.1, y + wall_h * 0.5, gz), Vector3(8.4, wall_h, 8.8), COL_SANDSTONE_RED)
	_add_box(matte_st, Vector3(gx + 7.1, y + wall_h * 0.5, gz), Vector3(8.4, wall_h, 8.8), COL_SANDSTONE_RED)
	_add_box(matte_st, Vector3(gx, y + 6.0, gz), Vector3(6.2, 1.6, 8.8), COL_SANDSTONE_RED)
	# Dark interior recess behind gateway opening
	_add_box(matte_st, Vector3(gx, y + 2.6, gz - 1.2), Vector3(5.6, 5.2, 3.8), COL_PORTAL_DARK)

	# Portal jamb pilasters & teal lintel
	_add_box(matte_st, Vector3(gx - 2.95, y + 2.8, gz + 4.35), Vector3(0.85, 5.6, 0.95), COL_SANDSTONE_LIGHT)
	_add_box(matte_st, Vector3(gx + 2.95, y + 2.8, gz + 4.35), Vector3(0.85, 5.6, 0.95), COL_SANDSTONE_LIGHT)
	_add_box(matte_st, Vector3(gx, y + 5.6, gz + 4.42), Vector3(7.4, 0.55, 1.1), COL_TEAL)
	_add_box(matte_st, Vector3(gx, y + 6.3, gz + 4.46), Vector3(23.6, 0.55, 9.6), COL_SANDSTONE_DARK)
	_add_box(matte_st, Vector3(gx, y + 6.72, gz + 0.0), Vector3(24.0, 0.36, 9.8), COL_OCHRE)

	# Hanging ceremonial temple bell inside portal entrance
	_add_cylinder(metal_st, Vector3(gx, y + 4.5, gz + 3.1), 0.04, 0.04, 1.4, 6, COL_BRASS)
	_add_cylinder(metal_st, Vector3(gx, y + 3.65, gz + 3.1), 0.24, 0.58, 0.72, 10, COL_GOLD)

	# Decorative front vertical pilasters on gateway wall
	for px in [-9.6, -7.2, -4.8, 4.8, 7.2, 9.6]:
		_add_box(matte_st, Vector3(gx + px, y + 3.2, gz + 4.48), Vector3(0.65, 5.8, 0.5), COL_SANDSTONE_LIGHT)
		_add_box(matte_st, Vector3(gx + px, y + 3.2, gz + 4.65), Vector3(0.32, 3.6, 0.28), COL_TEAL)

	y += wall_h

	# 5 Stacked shrinking sculpted tiers (talas) for balanced full-silhouette framing
	var tiers := [
		Vector3(20.6, 2.5, 8.0),
		Vector3(17.4, 2.3, 7.0),
		Vector3(14.2, 2.1, 6.0),
		Vector3(11.4, 1.9, 5.0),
		Vector3(8.8, 1.7, 4.0),
	]
	for t_idx in range(tiers.size()):
		var sz: Vector3 = tiers[t_idx]
		var body_col := COL_SANDSTONE if (t_idx % 2 == 0) else COL_SANDSTONE_RED
		var frieze_col := COL_TEAL if (t_idx % 2 == 0) else COL_OCHRE

		# Tier core block
		_add_box(matte_st, Vector3(gx, y + sz.y * 0.5, gz), sz, body_col)
		# Projecting cornice overhang
		_add_box(matte_st, Vector3(gx, y + sz.y - 0.18, gz), Vector3(sz.x + 0.9, 0.36, sz.z + 0.8), COL_SANDSTONE_LIGHT)
		# Colorful recessed frieze band
		_add_box(matte_st, Vector3(gx, y + sz.y * 0.34, gz), Vector3(sz.x + 0.36, 0.38, sz.z + 0.36), frieze_col)

		# Sculpted miniature corner kutams & facade pilasters (for iconic Dravidian silhouette!)
		var bump_count := maxi(3, 7 - t_idx)
		for b_i in range(bump_count):
			var u := -1.0 if bump_count == 1 else (float(b_i) / float(bump_count - 1)) * 2.0 - 1.0
			var bx := gx + u * (sz.x * 0.44)
			var bw := 1.05 - float(t_idx) * 0.05
			var bh := sz.y * 0.78
			_add_box(matte_st, Vector3(bx, y + bh * 0.5 + 0.12, gz + sz.z * 0.5 + 0.22), Vector3(bw, bh, 0.54), COL_SANDSTONE_LIGHT)
			_add_box(matte_st, Vector3(bx, y + bh + 0.22, gz + sz.z * 0.5 + 0.22), Vector3(bw + 0.24, 0.26, 0.70), COL_OCHRE)
			# Back side silhouette bumps too (in case camera orbits wide)
			_add_box(matte_st, Vector3(bx, y + bh * 0.5 + 0.12, gz - sz.z * 0.5 - 0.22), Vector3(bw, bh, 0.54), COL_SANDSTONE_DARK)

		# Central recessed shrine niche
		_add_box(matte_st, Vector3(gx, y + sz.y * 0.48, gz + sz.z * 0.5 + 0.40), Vector3(1.5, sz.y * 0.62, 0.30), COL_PORTAL_DARK)
		_add_box(matte_st, Vector3(gx, y + sz.y * 0.84, gz + sz.z * 0.5 + 0.40), Vector3(1.9, 0.28, 0.44), COL_TEAL_LIGHT)

		y += sz.y

	# Barrel-vaulted Sala roof crown (low-poly chamfered prism)
	_add_box(matte_st, Vector3(gx, y + 0.55, gz), Vector3(9.4, 1.1, 4.0), COL_SANDSTONE_DARK)
	_add_cylinder_horizontal_x(matte_st, Vector3(gx, y + 1.15, gz), 1.95, 9.0, 8, COL_SANDSTONE_RED)
	_add_cylinder_horizontal_x(matte_st, Vector3(gx, y + 1.25, gz), 1.45, 9.3, 8, COL_OCHRE)
	# Ornate side gable end caps (kudu discs)
	_add_cylinder_horizontal_x(metal_st, Vector3(gx - 4.7, y + 1.5, gz), 1.05, 0.28, 8, COL_GOLD)
	_add_cylinder_horizontal_x(metal_st, Vector3(gx + 4.7, y + 1.5, gz), 1.05, 0.28, 8, COL_GOLD)

	# Row of 7 gleaming gold Kalasa finials along the gopuram crown
	var finial_y := y + 2.95
	for k_i in range(7):
		var u := (float(k_i) / 6.0) * 2.0 - 1.0
		var fx := gx + u * 3.45
		var center_boost := 1.0 + (1.0 - absf(u)) * 0.32
		_add_cylinder(metal_st, Vector3(fx, finial_y + 0.25 * center_boost, gz), 0.16, 0.32, 0.50 * center_boost, 8, COL_GOLD)
		_add_cylinder(metal_st, Vector3(fx, finial_y + 0.72 * center_boost, gz), 0.22, 0.26, 0.44 * center_boost, 8, COL_GOLD)
		_add_cylinder(metal_st, Vector3(fx, finial_y + 1.20 * center_boost, gz), 0.03, 0.20, 0.58 * center_boost, 8, COL_GOLD)

	# Flanking courtyard compound wall with stepped crenellations & teal stripe
	for side in [-1.0, 1.0]:
		var wall_x: float = gx + side * 19.5
		_add_box(matte_st, Vector3(wall_x, gy + 1.9, gz + 2.4), Vector3(16.0, 3.8, 1.8), COL_SANDSTONE)
		_add_box(matte_st, Vector3(wall_x, gy + 2.7, gz + 2.4), Vector3(16.1, 0.42, 1.95), COL_TEAL)
		_add_box(matte_st, Vector3(wall_x, gy + 3.9, gz + 2.4), Vector3(16.2, 0.38, 2.15), COL_SANDSTONE_LIGHT)
		# Merlons along wall top
		for m_i in range(6):
			var mx: float = wall_x + (float(m_i) - 2.5) * 2.5
			_add_box(matte_st, Vector3(mx, gy + 4.45, gz + 2.4), Vector3(1.1, 0.78, 1.4), COL_SANDSTONE_RED)

		# Side courtyard wing walls curving south
		var wing_x: float = gx + side * 26.8
		_add_box(matte_st, Vector3(wing_x, gy + 1.65, gz + 12.2), Vector3(1.6, 3.3, 19.8), COL_SANDSTONE_DARK)
		_add_box(matte_st, Vector3(wing_x, gy + 2.35, gz + 12.2), Vector3(1.75, 0.38, 19.8), COL_TEAL)

		# Flanking mini side-shrine towers (vimanas) for balanced majestic skyline
		_add_mini_shrine(matte_st, metal_st, Vector3(gx + side * 17.8, gy, gz + 0.6))


static func _add_mini_shrine(matte_st: SurfaceTool, metal_st: SurfaceTool, base: Vector3) -> void:
	var y := base.y
	_add_box(matte_st, Vector3(base.x, y + 2.8, base.z), Vector3(5.4, 5.6, 5.4), COL_SANDSTONE_RED)
	_add_box(matte_st, Vector3(base.x, y + 5.7, base.z), Vector3(6.0, 0.45, 6.0), COL_SANDSTONE_LIGHT)
	_add_box(matte_st, Vector3(base.x, y + 4.6, base.z), Vector3(5.6, 0.36, 5.6), COL_TEAL)
	y += 5.9
	_add_box(matte_st, Vector3(base.x, y + 1.1, base.z), Vector3(4.0, 2.2, 4.0), COL_SANDSTONE)
	_add_box(matte_st, Vector3(base.x, y + 2.25, base.z), Vector3(4.4, 0.34, 4.4), COL_OCHRE)
	y += 2.4
	_add_cylinder(matte_st, Vector3(base.x, y + 0.9, base.z), 0.75, 1.95, 1.8, 4, COL_SANDSTONE_RED, PI * 0.25)
	_add_cylinder(metal_st, Vector3(base.x, y + 2.35, base.z), 0.05, 0.36, 1.1, 8, COL_GOLD)


# ------------------------------------------------------------------------------
# Torches (6 grand standing braziers + 4 courtyard diyas) in batched draw calls
# ------------------------------------------------------------------------------

static func _build_torches_and_diyas(
	matte_st: SurfaceTool,
	metal_st: SurfaceTool,
	flames_st: SurfaceTool,
	res: BuildResult
) -> void:
	# 6 standing braziers at 0, 60, 120, 180, 240, 300 degrees (keeps N/S sightlines open!)
	# Only indices 1 (60°), 3 (180°), and 5 (300°) receive OmniLight3D nodes
	# -> 1 DirectionalLight3D + 3 OmniLight3D = 4 lights total in the entire scene!
	for i in range(TORCH_COUNT):
		var angle := float(i) * (TAU / float(TORCH_COUNT))
		var pos := Vector3(cos(angle) * TORCH_RING_RADIUS, 0.0, sin(angle) * TORCH_RING_RADIUS)
		_add_brazier(matte_st, metal_st, flames_st, pos, float(i) * 1.17, true)
		var flame_origin := pos + Vector3(0.0, 2.65, 0.0)
		res.torch_flame_positions.append(flame_origin)
		if i == 1 or i == 3 or i == 5:
			res.lit_torch_positions.append(flame_origin + Vector3(0.0, 0.35, 0.0))

	# 4 small low courtyard oil diyas flanking the N and S openings (emissive flame only, no light node)
	var diya_positions := [
		Vector3(-2.6, 0.0, -10.8),
		Vector3(2.6, 0.0, -10.8),
		Vector3(-2.6, 0.0, 10.8),
		Vector3(2.6, 0.0, 10.8),
	]
	for j in range(diya_positions.size()):
		_add_brazier(matte_st, metal_st, flames_st, diya_positions[j], float(j + 10) * 0.93, false)


static func _add_brazier(
	matte_st: SurfaceTool,
	metal_st: SurfaceTool,
	flames_st: SurfaceTool,
	base: Vector3,
	phase: float,
	tall: bool
) -> void:
	if tall:
		_add_cylinder(matte_st, base + Vector3(0, 0.22, 0), 0.56, 0.72, 0.44, 6, COL_SANDSTONE_DARK)
		_add_cylinder(matte_st, base + Vector3(0, 1.05, 0), 0.24, 0.34, 1.24, 6, COL_SANDSTONE)
		_add_cylinder(matte_st, base + Vector3(0, 1.72, 0), 0.36, 0.26, 0.22, 6, COL_TEAL)
		# Brass fire bowl
		_add_cylinder(metal_st, base + Vector3(0, 2.02, 0), 0.74, 0.34, 0.40, 8, COL_BRASS)
		_add_cylinder(metal_st, base + Vector3(0, 2.26, 0), 0.80, 0.72, 0.12, 8, COL_GOLD)
		# Ember bed
		_add_cylinder(matte_st, base + Vector3(0, 2.26, 0), 0.58, 0.66, 0.16, 6, COL_CHARCOAL)
		# Layered low-poly flame cones
		_add_flame_cone(flames_st, base + Vector3(0, 2.28, 0), 0.44, 1.18, phase)
		_add_flame_cone(flames_st, base + Vector3(0.16, 2.28, 0.10), 0.26, 0.76, phase + 1.4)
		_add_flame_cone(flames_st, base + Vector3(-0.15, 2.28, -0.10), 0.24, 0.68, phase + 2.9)
	else:
		_add_cylinder(matte_st, base + Vector3(0, 0.22, 0), 0.42, 0.50, 0.44, 6, COL_SANDSTONE_DARK)
		_add_cylinder(metal_st, base + Vector3(0, 0.52, 0), 0.40, 0.22, 0.20, 8, COL_BRASS)
		_add_flame_cone(flames_st, base + Vector3(0, 0.58, 0), 0.20, 0.58, phase)


static func _add_flame_cone(st: SurfaceTool, base_pos: Vector3, radius: float, height: float, phase: float) -> void:
	var segs := 6
	var apex := base_pos + Vector3(0.0, height, 0.0)
	var mid_h := height * 0.35
	var mid_r := radius * 0.82
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var b0 := base_pos + Vector3(cos(a0) * radius * 0.55, 0.0, sin(a0) * radius * 0.55)
		var b1 := base_pos + Vector3(cos(a1) * radius * 0.55, 0.0, sin(a1) * radius * 0.55)
		var m0 := base_pos + Vector3(cos(a0) * mid_r, mid_h, sin(a0) * mid_r)
		var m1 := base_pos + Vector3(cos(a1) * mid_r, mid_h, sin(a1) * mid_r)

		# Lower flared skirt
		_push_flame_tri(st, b0, m0, m1, phase, 0.0, 0.38, 0.38)
		_push_flame_tri(st, b0, m1, b1, phase, 0.0, 0.38, 0.0)
		# Upper tapering tip
		_push_flame_tri(st, m0, apex, m1, phase, 0.38, 1.0, 0.38)


static func _push_flame_tri(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3,
	phase: float, ha: float, hb: float, hc: float
) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n); st.set_uv(Vector2(phase, ha)); st.add_vertex(a)
	st.set_normal(n); st.set_uv(Vector2(phase, hb)); st.add_vertex(b)
	st.set_normal(n); st.set_uv(Vector2(phase, hc)); st.add_vertex(c)


# ------------------------------------------------------------------------------
# Stylized low-poly trees (faceted sphere canopies + stacked cone cypress trees)
# ------------------------------------------------------------------------------

static func _build_trees(st: SurfaceTool) -> void:
	# Broad-canopy neem / banyan-inspired low-poly sphere trees
	var canopy_trees := [
		Vector4(-16.2, -0.35, -13.5, 1.25),
		Vector4(16.2, -0.35, -13.5, 1.15),
		Vector4(-18.8, -0.35, -4.5, 1.30),
		Vector4(18.5, -0.35, -3.5, 1.20),
		Vector4(-17.4, -0.35, 9.5, 1.10),
		Vector4(17.6, -0.35, 10.2, 1.18),
		Vector4(-22.5, -0.42, -21.0, 1.40),
		Vector4(23.0, -0.42, -20.5, 1.35),
	]
	for t in canopy_trees:
		_add_canopy_tree(st, Vector3(t.x, t.y, t.z), t.w)

	# Tall stacked-cone Ashoka/temple cypress trees flanking causeway & shrine wings
	var cone_trees := [
		Vector4(-6.8, -0.35, -20.5, 1.15),
		Vector4(6.8, -0.35, -20.5, 1.10),
		Vector4(-11.2, -0.35, -22.8, 1.28),
		Vector4(11.2, -0.35, -22.8, 1.24),
		Vector4(-24.8, -0.42, -12.0, 1.18),
		Vector4(24.8, -0.42, -12.0, 1.22),
		Vector4(-12.5, -0.35, 15.8, 1.05),
		Vector4(12.5, -0.35, 15.8, 1.08),
	]
	for c in cone_trees:
		_add_cone_tree(st, Vector3(c.x, c.y, c.z), c.w)


static func _add_canopy_tree(st: SurfaceTool, base: Vector3, s: float) -> void:
	# Tapered trunk
	_add_cylinder(st, base + Vector3(0, 1.85 * s, 0), 0.30 * s, 0.56 * s, 3.7 * s, 6, COL_TRUNK)
	# Cluster of low-poly faceted spheres forming rich silhouette
	_add_lowpoly_sphere(st, base + Vector3(0.0, 4.35 * s, 0.0), 2.15 * s, 1.65 * s, COL_LEAF_A)
	_add_lowpoly_sphere(st, base + Vector3(1.25 * s, 3.85 * s, 0.65 * s), 1.45 * s, 1.20 * s, COL_LEAF_B)
	_add_lowpoly_sphere(st, base + Vector3(-1.15 * s, 3.95 * s, -0.55 * s), 1.55 * s, 1.25 * s, COL_LEAF_C)
	_add_lowpoly_sphere(st, base + Vector3(0.15 * s, 5.25 * s, -0.30 * s), 1.25 * s, 1.05 * s, COL_LEAF_B)


static func _add_cone_tree(st: SurfaceTool, base: Vector3, s: float) -> void:
	_add_cylinder(st, base + Vector3(0, 1.2 * s, 0), 0.22 * s, 0.36 * s, 2.4 * s, 6, COL_TRUNK)
	_add_cylinder(st, base + Vector3(0, 3.2 * s, 0), 0.35 * s, 1.75 * s, 3.2 * s, 6, COL_LEAF_C, 0.2)
	_add_cylinder(st, base + Vector3(0, 5.2 * s, 0), 0.25 * s, 1.38 * s, 2.9 * s, 6, COL_LEAF_A, 0.7)
	_add_cylinder(st, base + Vector3(0, 7.0 * s, 0), 0.04 * s, 0.96 * s, 2.6 * s, 6, COL_LEAF_B, 1.2)


# ------------------------------------------------------------------------------
# Distant Western Ghats mountain ring silhouette
# ------------------------------------------------------------------------------

static func _build_distant_mountains(st: SurfaceTool) -> void:
	var segs := 36
	var r_inner := 66.0
	var r_ridge := 92.0
	var r_outer := 124.0
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var h0 := _mountain_height(a0, i)
		var h1 := _mountain_height(a1, (i + 1) % segs)

		var in0 := Vector3(cos(a0) * r_inner, -0.6, sin(a0) * r_inner)
		var in1 := Vector3(cos(a1) * r_inner, -0.6, sin(a1) * r_inner)
		var rd0 := Vector3(cos(a0) * r_ridge, h0, sin(a0) * r_ridge)
		var rd1 := Vector3(cos(a1) * r_ridge, h1, sin(a1) * r_ridge)
		var ot0 := Vector3(cos(a0) * r_outer, -2.0, sin(a0) * r_outer)
		var ot1 := Vector3(cos(a1) * r_outer, -2.0, sin(a1) * r_outer)

		var col_front := COL_MTN_NEAR if (i % 2 == 0) else COL_MTN_PEAK
		# Front facing inner slope (toward courtyard)
		_add_flat_tri(st, in0, rd0, rd1, col_front)
		_add_flat_tri(st, in0, rd1, in1, COL_MTN_NEAR)
		# Back slope
		_add_flat_tri(st, rd0, ot0, ot1, COL_MTN_FAR)
		_add_flat_tri(st, rd0, ot1, rd1, COL_MTN_FAR)


static func _mountain_height(angle: float, idx: int) -> float:
	# Keep peaks slightly lower right behind the gopuram (-Z, angle ≈ -PI/2 / 1.5*PI)
	var north_dir := Vector2(0.0, -1.0)
	var d := Vector2(cos(angle), sin(angle))
	var north_align := maxf(0.0, d.dot(north_dir))
	var gopuram_dip := 1.0 - smoothstep(0.65, 0.98, north_align) * 0.48
	var wave := 20.0 + sin(angle * 3.0 + 0.4) * 8.5 + sin(angle * 7.0 + 1.3) * 6.5 + cos(float(idx) * 1.9) * 5.0
	return maxf(8.0, wave * gopuram_dip)


# ------------------------------------------------------------------------------
# Low-level flat-shaded primitive builders
# ------------------------------------------------------------------------------

static func _add_flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	# Godot front-face winding is clockwise when viewed from outside
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n); st.set_color(color); st.add_vertex(a)
	st.set_normal(n); st.set_color(color); st.add_vertex(b)
	st.set_normal(n); st.set_color(color); st.add_vertex(c)


static func _add_flat_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_add_flat_tri(st, a, b, c, color)
	_add_flat_tri(st, a, c, d, color)


static func _add_banner_tri(
	st: SurfaceTool,
	top0: Vector3, top1: Vector3, tip: Vector3,
	color: Color, seed_val: float
) -> void:
	var n := (tip - top0).cross(top1 - top0).normalized()
	st.set_normal(n); st.set_color(color); st.set_uv(Vector2(seed_val, 0.0)); st.add_vertex(top0)
	st.set_normal(n); st.set_color(color); st.set_uv(Vector2(seed_val, 0.0)); st.add_vertex(top1)
	st.set_normal(n); st.set_color(color); st.set_uv(Vector2(seed_val, 1.0)); st.add_vertex(tip)


static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	_add_rotated_box(st, center, size, 0.0, color)


static func _add_rotated_box(st: SurfaceTool, center: Vector3, size: Vector3, yaw: float, color: Color) -> void:
	var h := size * 0.5
	var xf := Transform3D(Basis(Vector3.UP, yaw), center)
	var v0 := xf * Vector3(-h.x, -h.y, -h.z)
	var v1 := xf * Vector3( h.x, -h.y, -h.z)
	var v2 := xf * Vector3( h.x, -h.y,  h.z)
	var v3 := xf * Vector3(-h.x, -h.y,  h.z)
	var v4 := xf * Vector3(-h.x,  h.y, -h.z)
	var v5 := xf * Vector3( h.x,  h.y, -h.z)
	var v6 := xf * Vector3( h.x,  h.y,  h.z)
	var v7 := xf * Vector3(-h.x,  h.y,  h.z)

	# Outward-facing clockwise quads
	_add_flat_quad(st, v7, v6, v2, v3, color) # +Z
	_add_flat_quad(st, v5, v4, v0, v1, color) # -Z
	_add_flat_quad(st, v6, v5, v1, v2, color) # +X
	_add_flat_quad(st, v4, v7, v3, v0, color) # -X
	_add_flat_quad(st, v4, v5, v6, v7, color.lightened(0.06)) # +Y
	_add_flat_quad(st, v3, v2, v1, v0, color.darkened(0.10)) # -Y


static func _add_cylinder(
	st: SurfaceTool,
	center: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	segs: int,
	color: Color,
	yaw: float = 0.0
) -> void:
	var hy := height * 0.5
	var top_c := center + Vector3(0.0, hy, 0.0)
	var bot_c := center - Vector3(0.0, hy, 0.0)
	for i in range(segs):
		var a0 := yaw + TAU * float(i) / float(segs)
		var a1 := yaw + TAU * float(i + 1) / float(segs)
		var t0 := top_c + Vector3(cos(a0) * top_r, 0.0, sin(a0) * top_r)
		var t1 := top_c + Vector3(cos(a1) * top_r, 0.0, sin(a1) * top_r)
		var b0 := bot_c + Vector3(cos(a0) * bot_r, 0.0, sin(a0) * bot_r)
		var b1 := bot_c + Vector3(cos(a1) * bot_r, 0.0, sin(a1) * bot_r)

		_add_flat_quad(st, t1, t0, b0, b1, color)
		if top_r > 0.001:
			_add_flat_tri(st, top_c, t0, t1, color.lightened(0.06))
		if bot_r > 0.001:
			_add_flat_tri(st, bot_c, b1, b0, color.darkened(0.10))


static func _add_cylinder_horizontal_x(
	st: SurfaceTool,
	center: Vector3,
	radius: float,
	length: float,
	segs: int,
	color: Color
) -> void:
	var hx := length * 0.5
	var left_c := center + Vector3(-hx, 0.0, 0.0)
	var right_c := center + Vector3(hx, 0.0, 0.0)
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var l0 := left_c + Vector3(0.0, sin(a0) * radius, cos(a0) * radius)
		var l1 := left_c + Vector3(0.0, sin(a1) * radius, cos(a1) * radius)
		var r0 := right_c + Vector3(0.0, sin(a0) * radius, cos(a0) * radius)
		var r1 := right_c + Vector3(0.0, sin(a1) * radius, cos(a1) * radius)
		_add_flat_quad(st, l1, r1, r0, l0, color)
		_add_flat_tri(st, left_c, l1, l0, color.darkened(0.06))
		_add_flat_tri(st, right_c, r0, r1, color.darkened(0.06))


static func _add_ring_band(
	st: SurfaceTool,
	inner_r: float,
	outer_r: float,
	y_bot: float,
	y_top: float,
	segs: int,
	color: Color
) -> void:
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var ca0 := cos(a0); var sa0 := sin(a0)
		var ca1 := cos(a1); var sa1 := sin(a1)

		var it0 := Vector3(ca0 * inner_r, y_top, sa0 * inner_r)
		var it1 := Vector3(ca1 * inner_r, y_top, sa1 * inner_r)
		var ot0 := Vector3(ca0 * outer_r, y_top, sa0 * outer_r)
		var ot1 := Vector3(ca1 * outer_r, y_top, sa1 * outer_r)
		var ib0 := Vector3(ca0 * inner_r, y_bot, sa0 * inner_r)
		var ib1 := Vector3(ca1 * inner_r, y_bot, sa1 * inner_r)
		var ob0 := Vector3(ca0 * outer_r, y_bot, sa0 * outer_r)
		var ob1 := Vector3(ca1 * outer_r, y_bot, sa1 * outer_r)

		# Top surface
		_add_flat_quad(st, it0, ot0, ot1, it1, color.lightened(0.04))
		# Outer wall
		_add_flat_quad(st, ot0, ob0, ob1, ot1, color)
		# Inner wall
		_add_flat_quad(st, it1, ib1, ib0, it0, color.darkened(0.06))


static func _add_lowpoly_sphere(
	st: SurfaceTool,
	center: Vector3,
	rx: float,
	ry: float,
	color: Color
) -> void:
	var rings := 5
	var segs := 8
	for r_i in range(rings):
		var p0 := -PI * 0.5 + PI * float(r_i) / float(rings)
		var p1 := -PI * 0.5 + PI * float(r_i + 1) / float(rings)
		var y0 := sin(p0) * ry
		var y1 := sin(p1) * ry
		var cr0 := cos(p0) * rx
		var cr1 := cos(p1) * rx
		for s_i in range(segs):
			var a0 := TAU * float(s_i) / float(segs)
			var a1 := TAU * float(s_i + 1) / float(segs)
			var v0 := center + Vector3(cos(a0) * cr0, y0, sin(a0) * cr0)
			var v1 := center + Vector3(cos(a1) * cr0, y0, sin(a1) * cr0)
			var v2 := center + Vector3(cos(a1) * cr1, y1, sin(a1) * cr1)
			var v3 := center + Vector3(cos(a0) * cr1, y1, sin(a0) * cr1)
			var shade := color.lightened(maxf(0.0, sin(p1) * 0.12)).darkened(maxf(0.0, -sin(p0) * 0.14))
			if r_i == 0:
				_add_flat_tri(st, v0, v2, v3, shade)
			elif r_i == rings - 1:
				_add_flat_tri(st, v0, v1, v2, shade)
			else:
				_add_flat_quad(st, v0, v1, v2, v3, shade)
