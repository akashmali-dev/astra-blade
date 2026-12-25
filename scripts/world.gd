extends "res://scripts/main.gd"
const Figure = preload("res://scripts/fighter.gd")
const KINDS = {
	"bandit": preload("res://scripts/enemy.gd"),
	"shield": preload("res://scripts/shield.gd"),
	"archer": preload("res://scripts/archer.gd"),
	"wolf": preload("res://scripts/wolf.gd"),
	"guardian": preload("res://scripts/guardian.gd"),
	"captain": preload("res://scripts/captain.gd"),
	"fortcaptain": preload("res://scripts/fort_captain.gd"),
	"cave_brute": preload("res://scripts/cave_brute.gd"),
	"palace_shield": preload("res://scripts/palace_shield.gd"),
	"palace_archer": preload("res://scripts/palace_archer.gd"),
	"vritra": preload("res://scripts/vritra.gd"),
}
const WorldGeo = preload("res://scripts/world_geometry.gd")
const CIRCLES = [[Vector3.ZERO, 10.5], [Vector3(0, 0, 30), 11.5], [Vector3(0, 0, 54), 8.5]]
const RECTS = [Rect2(-3, 8, 6, 14), Rect2(-3, 39, 6, 9)]
const NORTH = Rect2(-3, -18, 6, 9)
const SHRINES = [Vector3(0, 0, 58), Vector3(0, 0, 14), Vector3(-4, 0, -44), Vector3(0, 3.0, -100), Vector3(-4, 3.0, -167)]
const ELDER = Vector3(-4, 0, 51)
const SMITH = Vector3(6, 0, -51)
const CHEST = Vector3(-8, 0, 36)
const FORT = Vector3(0, 0, -50)
const CAVE = Vector3(0, 0, -82)
const CAVE_CHEST = Vector3(-6.8, 3.0, -104.5)
const VRITRA_ARENA = Vector3(0, 3.0, -190.0)
const ZONES = [
	{at = Vector3(0, 0, 30), spawns = [["wolf", Vector3(-6, 0, 32)], ["wolf", Vector3(6, 0, 34)], ["bandit", Vector3(-5, 0, 25)], ["archer", Vector3(6, 0, 25)], ["bandit", Vector3(4, 0, 30)], ["shield", Vector3(0, 0, 23)], ["wolf", Vector3(-7, 0, 28)], ["archer", Vector3(-2, 0, 21)]]},
	{at = Vector3.ZERO, spawns = [["guardian", Vector3(0, 0, -5)]]},
	{at = Vector3(0, 0, -50), spawns = [["fortcaptain", Vector3(0, 0, -58)], ["shield", Vector3(-2, 0, -41)], ["shield", Vector3(2, 0, -41)], ["bandit", Vector3(-3, 0, -51)], ["archer", Vector3(2, 0, -56)]]},
	{at = Vector3(0, 0, -82), spawns = [["captain", Vector3(0, 0, -85)], ["wolf", Vector3(-4, 0, -79)], ["wolf", Vector3(4, 0, -79)]]},
	{at = Vector3(0, 3, -118), spawns = [["cave_brute", Vector3(-3.5, 3, -106)], ["shield", Vector3(3.5, 3, -106)], ["archer", Vector3(4.5, 3, -110)], ["cave_brute", Vector3(-2.5, 3, -135)], ["archer", Vector3(3.0, 3, -137)]]},
	{at = Vector3(0, 3, -158), spawns = [["palace_shield", Vector3(-4.0, 3, -154)], ["palace_shield", Vector3(4.0, 3, -154)], ["palace_archer", Vector3(-6.0, 3, -162)], ["palace_archer", Vector3(6.0, 3, -162)]]},
	{at = Vector3(0, 3, -190), spawns = [["vritra", Vector3(0, 3, -196)]]},
]
var zones_on := true
var save_path := "user://astra_save.cfg"
var enemies: Array = []
var arrows: Array = []
var drops: Array = []
var killed := {}
var bandit
var coins := 0
var xp := 0
var level := 1
var stage := 0
var tier := 1
var bow := false
var ammo := 0
var boss_dead := false
var cave_chest := false
var boss_door_open := false
var vritra_dead := false
var relic_recovered := false
var play_time := 0.0
var deaths := 0
var ng_plus := 0
var _was_dead := false
var boss_line := ""
var boss_line_t := 0.0
var checkpoint: Vector3 = SHRINES[0]
var shrine := 0
var potion_chance := T.POTION_CHANCE
var difficulty := 0  # 0 Easy (default), 1 Normal, 2 Hard
var autosave := 10.0
var gate: MeshInstance3D
var _prop_mats := {}

func _ready() -> void:
	super._ready()
	var loaded := zones_on and load_game()
	if not loaded:
		apply_hero_difficulty(true)

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and hero:
		save_game()

func prop(mesh: Mesh, c: Color, at: Vector3, cast_shadow := false, glow := 0.0) -> MeshInstance3D:
	var key := Vector4(c.r, c.g, c.b, glow)
	if not _prop_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_prop_mats[key] = m
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = _prop_mats[key]
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func batch(mesh: Mesh, c: Color, spots: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func build_arena() -> void:
	super.build_arena()
	# Merged static geometry for Village, Forest, Fort, Mountain, Cave & Dark Palace (3 DC!)
	var built := WorldGeo.build_all(SHRINES, FORT, CAVE, SMITH, CHEST, CAVE_CHEST)
	var ext_mi := MeshInstance3D.new()
	ext_mi.name = "WorldExteriorMatte"
	ext_mi.mesh = built.exterior_mesh
	var vcol_mat := StandardMaterial3D.new()
	vcol_mat.vertex_color_use_as_albedo = true
	vcol_mat.roughness = 0.88
	ext_mi.material_override = vcol_mat
	ext_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(ext_mi)

	var int_mi := MeshInstance3D.new()
	int_mi.name = "CavePalaceMatte"
	int_mi.mesh = built.interior_mesh
	var int_mat := StandardMaterial3D.new()
	int_mat.vertex_color_use_as_albedo = true
	int_mat.roughness = 0.84
	int_mi.material_override = int_mat
	int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(int_mi)

	var em_mi := MeshInstance3D.new()
	em_mi.name = "WorldEmissive"
	em_mi.mesh = built.emissive_mesh
	var em_mat := StandardMaterial3D.new()
	em_mat.vertex_color_use_as_albedo = true
	em_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em_mi.material_override = em_mat
	em_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(em_mi)

	var door := BoxMesh.new()
	door.size = Vector3(6.4, 3.0, 0.5)
	gate = prop(door, Color(0.3, 0.2, 0.12), Vector3(0, 1.5, -11), true)
	var elder = Figure.new()
	add_child(elder)
	elder.build(Color(0.9, 0.9, 0.85), Color(0.6, 0.5, 0.3), Color(0.5, 0.3, 0.1), false)
	elder.position = ELDER

func ng_mult() -> float:
	return 1.0 + T.NG_PLUS_SCALE * float(ng_plus)

func diff_dmg() -> float:
	return T.DIFF_DMG[difficulty] * ng_mult()

func diff_hp() -> float:
	return T.DIFF_HP[difficulty] * ng_mult()

func easy_assist() -> bool:
	return difficulty == 0

func enemy_speed_mult() -> float:
	return T.DIFF_SPEED[difficulty]

func enemy_cooldown_mult() -> float:
	return T.DIFF_COOLDOWN[difficulty]

func enemy_windup_bonus() -> float:
	return T.DIFF_WINDUP[difficulty]

func energy_gain() -> float:
	return T.ENERGY_PER_HIT * T.DIFF_ENERGY[difficulty]

func hurt_invuln_time() -> float:
	return T.DIFF_HURT_INVULN[difficulty]

func lock_range() -> float:
	return T.DIFF_LOCK_RANGE[difficulty]

func potion_cap() -> int:
	return T.DIFF_POTION_CAP[difficulty]

func potion_heal() -> float:
	return T.DIFF_POTION_HEAL[difficulty]

func hero_max_hp() -> float:
	return (T.HERO_HP + (level - 1) * 10.0) * T.DIFF_HERO_HP[difficulty]

func apply_hero_difficulty(full := false) -> void:
	var ratio := 1.0 if full or hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
	hero.max_hp = hero_max_hp()
	hero.hp = hero.max_hp * ratio
	hero.potions = mini(hero.potions, potion_cap())

func cycle_difficulty() -> void:
	difficulty = (difficulty + 1) % 3
	apply_hero_difficulty()
	for f in enemies:
		if f.base_max_hp > 0.0 and f.state != "dead":
			var ratio: float = f.hp / f.max_hp
			f.max_hp = f.base_max_hp * diff_hp()
			f.hp = f.max_hp * ratio
	number(hero.position + Vector3(0, 1.8, 0), T.DIFF_NAMES[difficulty], Color.CYAN)
	save_game()

func respawn() -> void:
	if bandit == null:
		bandit = enemy
		bandit.bar = bar
	clear_enemies()
	if not zones_on:
		level = 1
		xp = 0
		coins = 0
		boss_dead = false
		hero.max_hp = hero_max_hp()
		tier = 1
		bow = false
		ammo = 0
		paint()
	super.respawn()
	_was_dead = false
	boss_line_t = 0.0
	Engine.time_scale = 1.0
	hero.potions = potion_cap()
	bandit.visible = not zones_on
	if zones_on:
		bandit.go("dead")
		bandit.looted = true
		hero.position = checkpoint
		hero.hurt_invuln = T.SPAWN_PROTECT  # coins/quest/killed kept on death
		save_game()
		pivot = checkpoint + Vector3(0, 1.4, 0)
	else:
		enemies.append(bandit)
	update_gate()

func clear_enemies() -> void:
	for f in enemies:
		if f != bandit:
			f.queue_free()
	enemies.clear()
	enemy = bandit
	for a in arrows + drops:
		a[0].queue_free()
	arrows.clear()
	drops.clear()

func spawn(kind: String, at: Vector3, id := ""):
	var f = KINDS[kind].new()
	f.world = self
	add_child(f)
	f.kind = kind
	f.spawn_id = id
	f.setup()
	f.bar = MeshInstance3D.new()
	f.bar.mesh = bar.mesh
	f.bar.material_override = bar.material_override
	f.bar.position.y = f.bar_y
	f.bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(f.bar)
	f.home = at
	f.base_max_hp = f.max_hp
	f.max_hp = f.base_max_hp * diff_hp()
	f.revive()
	f.position = at
	enemies.append(f)
	return f

func despawn(f) -> void:
	enemies.erase(f)
	if enemy == f:
		enemy = bandit
	if f != bandit:
		f.queue_free()

func live() -> Array:
	return enemies.filter(func(f): return f.state != "dead")

func by_distance() -> Array:
	var l := enemies.duplicate()
	l.sort_custom(func(a, b): return a.position.distance_squared_to(hero.position) < b.position.distance_squared_to(hero.position))
	return l

func hud_target():
	for f in enemies:
		if f.kind == "vritra" and f.state != "dead" and f.position.distance_to(hero.position) < 28.0:
			return f
	for f in enemies:
		if f.kind in ["guardian", "fortcaptain", "captain"] and f.state != "dead" and f.position.distance_to(hero.position) < 22.0:
			return f
	if not zones_on:
		return enemy
	return enemy if enemy.state != "dead" else null

func paint() -> void:
	pass

func ground(p: Vector3) -> float:
	return clampf((-62.0 - p.z) / 4.0, 0.0, 3.0)

func pickup(what: String, n: int) -> void:
	if what == "coin":
		coins += n
	elif what == "arrow":
		ammo = mini(T.MAX_ARROWS, ammo + n)
	else:
		hero.potions = mini(potion_cap(), hero.potions + n)

func clamp_area(p: Vector3) -> Vector3:
	var options: Array = []
	for c in CIRCLES:
		options.append(c[0] + (p - c[0]).limit_length(c[1]))
	for r in RECTS + ([NORTH] if boss_dead else []):
		options.append(Vector3(clampf(p.x, r.position.x, r.end.x), 0, clampf(p.z, r.position.y, r.end.y)))
	var best: Vector3 = options[0]
	for q in options:
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best

func collide(f) -> void:
	var p: Vector3 = clamp_area(f.flat(f.position))
	for c in pillars:
		if p.distance_to(c) < 0.9:
			p = c + (p - c).normalized() * 0.9
	if f == hero and f.position.y - ground(f.position) < 1.0:
		for o in enemies:
			var d: Vector3 = p - o.flat(o.position)
			if o.state != "dead" and d.length() < o.radius:
				p = o.flat(o.position) + d.normalized() * o.radius
	f.position = Vector3(p.x, f.position.y, p.z)

func spawn_arrow(a) -> void:
	var n := prop(a.box(0.08, 0.08, 0.8), Color(1.0, 0.85, 0.3), a.position + Vector3(0, 1.1, 0), false, 1.2)
	n.rotation.y = a.rotation.y
	arrows.append([n, 2.0, a])

func summon(boss) -> void:
	for x in [-3.0, 3.0]:
		if live().size() < T.MAX_ACTIVE:
			spawn("bandit", boss.position + Vector3(x, 0, 2))

func summon_palace(boss) -> void:
	var picks := ["palace_shield", "palace_archer"]
	for i in picks.size():
		if live().size() < T.MAX_ACTIVE:
			var x := -3.5 if i == 0 else 3.5
			spawn(picks[i], boss.position + Vector3(x, 0, 3.0))

func show_boss_line(line: String, dur := 4.0) -> void:
	boss_line = line
	boss_line_t = dur

func drop(at: Vector3, what: String, amount: int) -> void:
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	s.radial_segments = 8
	s.rings = 4
	drops.append([prop(s, Color.GOLD if what == "coin" else (Color(0.55, 0.35, 0.15) if what == "arrow" else Color(0.9, 0.1, 0.3)), at + Vector3(0, 0.4, 0), false, 0.5), what, amount])

func gain_xp(n: int) -> void:
	xp += n
	while xp >= level * T.XP_PER_LEVEL:
		xp -= level * T.XP_PER_LEVEL
		level += 1
		hero.max_hp = hero_max_hp()
		if hero.state != "dead":
			hero.hp = hero.max_hp
		number(hero.position + Vector3(0, 1.8, 0), "LEVEL UP", Color.GREEN)

func on_death(f) -> void:
	f.looted = true
	if f.spawn_id != "":
		killed[f.spawn_id] = true
	gain_xp(f.xp)
	drop(f.position, "coin", f.coins)
	if f.kind in ["guardian", "captain", "fortcaptain", "vritra"] or randf() < potion_chance:
		drop(f.position + Vector3(0.8, 0, 0), "potion", 1)
	if f.kind == "guardian":
		boss_dead = true
		update_gate()
		save_game()
	if f.kind == "vritra":
		vritra_dead = true
		save_game()

func update_gate() -> void:
	gate.position.y = -6.0 if boss_dead else 1.5

func tick(dt: float) -> void:
	if boss_line_t > 0.0:
		boss_line_t = maxf(0.0, boss_line_t - dt)
	for f in fx.duplicate():
		f[1] -= dt
		f[0].position.y += f[2] * dt
		if f[1] <= 0.0:
			f[0].queue_free()
			fx.erase(f)
	if freeze > 0.0:
		freeze -= dt
		return
	for f in by_distance():
		if f.state != "dead":
			enemy = f
			break
	if hero.state != "dead":
		play_time += dt
	hero.sim(dt)
	for f in enemies.duplicate():
		f.sim(dt)
	for w in waves.duplicate():
		var n: MeshInstance3D = w[0]
		n.position -= n.transform.basis.z * T.WAVE_SPEED * dt
		w[1] -= dt
		var used := false
		for f in enemies:
			if f.state != "dead" and f.flat(f.position - n.position).length() < 1.2:
				resolve(hero, f, T.SKILL, n.position + n.transform.basis.z)
				used = true
				break
		if used or w[1] <= 0.0:
			n.queue_free()
			waves.erase(w)
	for a in arrows.duplicate():
		var n: MeshInstance3D = a[0]
		n.position -= n.transform.basis.z * T.ARROW_SPEED * dt
		a[1] -= dt
		var gone: bool = a[1] <= 0.0 or not is_instance_valid(a[2])
		if not gone and hero.flat(hero.position - n.position).length() < 0.6 and hero.position.y - ground(hero.position) < 1.2:
			gone = resolve(a[2], hero, T.BOW_ATK if a[2].kind != "palace_archer" else T.PALACE_BOW_ATK, n.position + n.transform.basis.z) != "dodged"
		if gone:
			n.queue_free()
			arrows.erase(a)
	for f in enemies.duplicate():
		f.bar.scale.x = maxf(0.001, f.hp / f.max_hp)
		f.bar.visible = f.state != "dead"
		if f.state == "dead":
			if not f.looted:
				on_death(f)
			elif zones_on and f.t > 2.0:
				despawn(f)
	if hero.state == "dead":
		if not _was_dead:
			deaths += 1
			_was_dead = true
		return
	_was_dead = false
	for d in drops.duplicate():
		if hero.flat(hero.position - d[0].position).length() < 1.3:
			pickup(d[1], d[2])
			d[0].queue_free()
			drops.erase(d)
	if zones_on:
		update_zones()
		progress(dt)

func update_zones() -> void:
	var active := live().size()
	for zi in ZONES.size():
		var z: Dictionary = ZONES[zi]
		var d: float = hero.flat(hero.position - z.at).length()
		for i in z.spawns.size():
			var id := "%d:%d" % [zi, i]
			var s: Array = z.spawns[i]
			var found = null
			for f in enemies:
				if f.spawn_id == id:
					found = f
			if found:
				if d > T.DESPAWN_DIST and found.state != "dead":
					despawn(found)
					active -= 1
			elif d < T.SPAWN_DIST and active < T.MAX_ACTIVE and not killed.has(id) and not (s[0] == "guardian" and boss_dead) and not (s[0] == "vritra" and vritra_dead):
				spawn(s[0], s[1], id)
				active += 1

func forest_left() -> int:
	var n := 0
	for i in ZONES[0].spawns.size():
		if not killed.has("0:%d" % i):
			n += 1
	return n

func palace_left() -> int:
	var n := 0
	for i in ZONES[5].spawns.size():
		if not killed.has("5:%d" % i):
			n += 1
	return n

func quest_text() -> String:
	var total: int = ZONES[0].spawns.size()
	if stage == 7 and palace_left() > 0:
		var ptot: int = ZONES[5].spawns.size()
		return "Quest 8: Dark Palace guards %d/%d" % [ptot - palace_left(), ptot]
	var labels := [
		"Quest 1: Talk to Elder Rishi Dev",
		"Quest 2: Clear the forest %d/%d" % [total - forest_left(), total],
		"Quest 3: Defeat the Stone Guardian",
		"Quest 4: Defeat the Fort Captain",
		"Quest 5: Upgrade your sword at Lohar Kaka",
		"Quest 6: Defeat Captain Kaal",
		"Quest 7: Cross the Mountain Cave",
		"Quest 8: Defeat Asura King Vritra",
		"Quest 9: Return the Astra Relic to Rishi Dev",
		"All quests complete",
	]
	return labels[clampi(stage, 0, labels.size() - 1)]

func progress(dt: float) -> void:
	var before := stage
	if stage == 1 and forest_left() == 0:
		stage = 2
	if stage == 2 and boss_dead:
		stage = 3
	if stage == 3 and killed.has("2:0"):
		stage = 4
	if stage == 4 and tier >= 2:
		stage = 5
	if stage == 5 and killed.has("3:0"):
		stage = 6
	if stage == 6 and hero.position.z <= -144.0:
		stage = 7
	if palace_left() == 0 and not boss_door_open:
		boss_door_open = true
		update_gate()
		number(hero.position + Vector3(0, 2.0, 0), "BOSS DOOR OPEN", Color(0.2, 0.95, 0.9))
	if stage == 7 and vritra_dead and relic_recovered:
		stage = 8
	var at_shrine := -1
	for i in SHRINES.size():
		if hero.position.distance_to(SHRINES[i]) < 2.0:
			at_shrine = i
	var rest := at_shrine >= 0 and at_shrine != shrine
	shrine = at_shrine
	if at_shrine >= 0:
		checkpoint = SHRINES[at_shrine]
		if hero.hp < hero.max_hp or hero.potions < potion_cap():
			hero.hp = hero.max_hp
			hero.potions = potion_cap()
			rest = true
			number(hero.position + Vector3(0, 1.8, 0), "CHECKPOINT", Color.CYAN)
	autosave -= dt
	if rest or stage != before or autosave <= 0.0:
		autosave = 10.0
		save_game()

func start_new_game_plus() -> void:
	ng_plus += 1
	stage = 0
	killed = {}
	boss_dead = false
	cave_chest = false
	boss_door_open = false
	vritra_dead = false
	relic_recovered = false
	play_time = 0.0
	deaths = 0
	_was_dead = false
	boss_line = ""
	boss_line_t = 0.0
	checkpoint = SHRINES[0]
	shrine = 0
	Engine.time_scale = 1.0
	clear_enemies()
	hero.max_hp = hero_max_hp()
	hero.potions = potion_cap()
	hero.revive()
	hero.position = SHRINES[0]
	hero.hurt_invuln = T.SPAWN_PROTECT
	pivot = SHRINES[0] + Vector3(0, 1.4, 0)
	update_gate()
	paint()
	number(hero.position + Vector3(0, 2.0, 0), "NEW GAME+ %d" % ng_plus, Color.GOLD)
	save_game()

func save_game() -> void:
	if not zones_on or hero.state == "dead":
		return
	var c := ConfigFile.new()
	c.set_value("save", "data", {
		pos = hero.position,
		hp = hero.hp,
		coins = coins,
		potions = hero.potions,
		xp = xp,
		level = level,
		stage = stage,
		boss = boss_dead,
		checkpoint = checkpoint,
		killed = killed,
		tier = tier,
		bow = bow,
		ammo = ammo,
		difficulty = difficulty,
		hero_max = hero.max_hp,
		play_time = play_time,
		deaths = deaths,
		ng_plus = ng_plus,
		cave_chest = cave_chest,
		boss_door_open = boss_door_open,
		vritra_dead = vritra_dead,
		relic_recovered = relic_recovered,
	})
	c.save(save_path)

func load_game() -> bool:
	var c := ConfigFile.new()
	if c.load(save_path) != OK:
		return false
	var d: Dictionary = c.get_value("save", "data", {})
	if not d.has("pos"):
		return false
	coins = d.coins
	xp = d.xp
	level = d.level
	stage = d.stage
	boss_dead = d.boss
	checkpoint = d.checkpoint
	killed = d.killed
	tier = clampi(d.get("tier", 1), 1, 5)
	difficulty = clampi(d.get("difficulty", 0), 0, 2)
	bow = d.get("bow", false)
	ammo = d.get("ammo", 0)
	play_time = float(d.get("play_time", 0.0))
	deaths = int(d.get("deaths", 0))
	ng_plus = int(d.get("ng_plus", 0))
	cave_chest = bool(d.get("cave_chest", false))
	boss_door_open = bool(d.get("boss_door_open", false))
	vritra_dead = bool(d.get("vritra_dead", false))
	relic_recovered = bool(d.get("relic_recovered", false))
	_was_dead = false
	paint()
	clear_enemies()
	hero.max_hp = hero_max_hp()
	# Save migration: pre-balance2 saves have no hero_max and Easy hero HP was unscaled.
	var saved_max: float = d.get("hero_max", T.HERO_HP + (level - 1) * 10.0)
	hero.hp = clampf(d.hp * hero.max_hp / maxf(1.0, saved_max), 1.0, hero.max_hp)
	hero.potions = mini(int(d.potions), potion_cap())
	hero.position = d.pos
	pivot = hero.position + Vector3(0, 1.4, 0)
	update_gate()
	return true

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if auto and absf(hero.position.z) > 9.0:
		cam.position = pivot + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, T.CAM_DIST)
		cam.position.y = maxf(cam.position.y, 0.6)
		cam.look_at(pivot)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.echo:
		return
	if e.physical_keycode == KEY_T:
		if e.pressed:
			cycle_difficulty()
	elif e.physical_keycode == KEY_E:
		if e.pressed:
			hero.press("potion")
	elif e.physical_keycode == KEY_R:
		if e.pressed and hud.over():
			respawn()
	else:
		super._unhandled_key_input(e)
