extends "res://scripts/main.gd"
const Figure = preload("res://scripts/fighter.gd")
const KINDS = {"bandit": preload("res://scripts/enemy.gd"), "shield": preload("res://scripts/shield.gd"), "archer": preload("res://scripts/archer.gd"), "wolf": preload("res://scripts/wolf.gd"), "guardian": preload("res://scripts/guardian.gd")}
const CIRCLES = [[Vector3.ZERO, 10.5], [Vector3(0, 0, 30), 11.5], [Vector3(0, 0, 54), 8.5]]
const RECTS = [Rect2(-3, 8, 6, 14), Rect2(-3, 39, 6, 9)]
const NORTH = Rect2(-3, -18, 6, 9)
const SHRINES = [Vector3(0, 0, 58), Vector3(0, 0, 14)]
const ELDER = Vector3(-4, 0, 51)
const ZONES = [
	{at = Vector3(0, 0, 30), spawns = [["wolf", Vector3(-6, 0, 32)], ["wolf", Vector3(6, 0, 34)], ["bandit", Vector3(-5, 0, 25)], ["archer", Vector3(6, 0, 25)], ["bandit", Vector3(4, 0, 30)], ["shield", Vector3(0, 0, 23)], ["wolf", Vector3(-7, 0, 28)], ["archer", Vector3(-2, 0, 21)]]},
	{at = Vector3.ZERO, spawns = [["guardian", Vector3(0, 0, -5)]]},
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
var boss_dead := false
var checkpoint: Vector3 = SHRINES[0]
var shrine := 0
var potion_chance := 0.25
var autosave := 10.0
var gate: MeshInstance3D

func _ready() -> void:
	super._ready()
	if zones_on:
		load_game()

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and hero:
		save_game()

func prop(mesh: Mesh, c: Color, at: Vector3) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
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
	add_child(n)

func build_arena() -> void:
	super.build_arena()
	for i in [1, 2]:
		var disc := CylinderMesh.new()
		disc.top_radius = CIRCLES[i][1] + 0.5
		disc.bottom_radius = disc.top_radius
		disc.height = 0.5
		prop(disc, Color(0.16, 0.26, 0.12) if i == 1 else Color(0.45, 0.32, 0.2), CIRCLES[i][0] + Vector3(0, -0.26, 0))
	for r in RECTS + [NORTH]:
		var strip := BoxMesh.new()
		strip.size = Vector3(r.size.x, 0.5, r.size.y)
		prop(strip, Color(0.4, 0.3, 0.22), Vector3(r.get_center().x, -0.255, r.get_center().y))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.2
	cone.height = 4.0
	cone.radial_segments = 8
	var trees: Array = []
	for i in 24:
		var p := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * 13.0
		if absf(p.x) > 4.0:
			trees.append(p + Vector3(0, 2, 30))
	batch(cone, Color(0.08, 0.22, 0.12), trees)
	var hut := BoxMesh.new()
	hut.size = Vector3(3, 2, 3)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.6, 1.4, 3.4)
	var huts := [Vector3(-10, 1, 50), Vector3(10, 1, 50), Vector3(-10, 1, 58), Vector3(10, 1, 58)]
	batch(hut, Color(0.7, 0.55, 0.35), huts)
	batch(roof, Color(0.55, 0.18, 0.1), huts.map(func(p): return p + Vector3(0, 1.7, 0)))
	var post := CylinderMesh.new()
	post.top_radius = 0.15
	post.bottom_radius = 0.4
	post.height = 1.4
	batch(post, Color(0.2, 0.9, 0.9), SHRINES.map(func(p): return p + Vector3(2.4, 0.7, 0)))
	var door := BoxMesh.new()
	door.size = Vector3(6.4, 3.0, 0.5)
	gate = prop(door, Color(0.3, 0.2, 0.12), Vector3(0, 1.5, -11))
	var elder = Figure.new()
	add_child(elder)
	elder.build(Color(0.9, 0.9, 0.85), Color(0.6, 0.5, 0.3), Color(0.5, 0.3, 0.1), false)
	elder.position = ELDER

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
		hero.max_hp = T.HERO_HP
	super.respawn()
	hero.potions = T.POTIONS
	bandit.visible = not zones_on
	if zones_on:
		bandit.go("dead")
		bandit.looted = true
		hero.position = checkpoint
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
	f.add_child(f.bar)
	f.home = at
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
		if f.kind == "guardian" and f.state != "dead":
			return f
	if not zones_on:
		return enemy
	return enemy if enemy.state != "dead" else null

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
	if f == hero and f.position.y < 1.0:
		for o in enemies:
			var d: Vector3 = p - o.flat(o.position)
			if o.state != "dead" and d.length() < o.radius:
				p = o.flat(o.position) + d.normalized() * o.radius
	f.position = Vector3(p.x, f.position.y, p.z)

func spawn_arrow(a) -> void:
	var n := prop(a.box(0.08, 0.08, 0.8), Color(1.0, 0.85, 0.3), a.position + Vector3(0, 1.1, 0))
	n.rotation.y = a.rotation.y
	arrows.append([n, 2.0, a])

func summon(boss) -> void:
	for x in [-3.0, 3.0]:
		if live().size() < T.MAX_ACTIVE:
			spawn("bandit", boss.position + Vector3(x, 0, 2))

func drop(at: Vector3, what: String, amount: int) -> void:
	var s := SphereMesh.new()
	s.radius = 0.22
	s.height = 0.44
	s.radial_segments = 8
	s.rings = 4
	drops.append([prop(s, Color.GOLD if what == "coin" else Color(0.9, 0.1, 0.3), at + Vector3(0, 0.4, 0)), what, amount])

func gain_xp(n: int) -> void:
	xp += n
	while xp >= level * T.XP_PER_LEVEL:
		xp -= level * T.XP_PER_LEVEL
		level += 1
		hero.max_hp = T.HERO_HP + (level - 1) * 10.0
		if hero.state != "dead":
			hero.hp = hero.max_hp
		number(hero.position + Vector3(0, 1.8, 0), "LEVEL UP", Color.GREEN)

func on_death(f) -> void:
	f.looted = true
	if f.spawn_id != "":
		killed[f.spawn_id] = true
	gain_xp(f.xp)
	drop(f.position, "coin", f.coins)
	if f.kind == "guardian" or randf() < potion_chance:
		drop(f.position + Vector3(0.8, 0, 0), "potion", 1)
	if f.kind == "guardian":
		boss_dead = true
		update_gate()
		save_game()

func update_gate() -> void:
	gate.position.y = -6.0 if boss_dead else 1.5

func tick(dt: float) -> void:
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
		if not gone and hero.flat(hero.position - n.position).length() < 0.6 and hero.position.y < 1.2:
			gone = resolve(a[2], hero, T.BOW_ATK, n.position + n.transform.basis.z) != "dodged"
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
		return
	for d in drops.duplicate():
		if hero.flat(hero.position - d[0].position).length() < 1.3:
			if d[1] == "coin":
				coins += d[2]
			else:
				hero.potions = mini(T.POTIONS, hero.potions + d[2])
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
			elif d < T.SPAWN_DIST and active < T.MAX_ACTIVE and not killed.has(id) and not (s[0] == "guardian" and boss_dead):
				spawn(s[0], s[1], id)
				active += 1

func forest_left() -> int:
	var n := 0
	for i in ZONES[0].spawns.size():
		if not killed.has("0:%d" % i):
			n += 1
	return n

func quest_text() -> String:
	var total: int = ZONES[0].spawns.size()
	return ["Quest 1: Reach the village elder", "Quest 2: Clear the forest %d/%d" % [total - forest_left(), total], "Quest 3: Defeat the Stone Guardian", "All quests complete"][stage]

func progress(dt: float) -> void:
	var before := stage
	if stage == 0 and hero.position.distance_to(ELDER) < 3.0:
		stage = 1
	if stage == 1 and forest_left() == 0:
		stage = 2
	if stage == 2 and boss_dead:
		stage = 3
	var at_shrine := -1
	for i in SHRINES.size():
		if hero.position.distance_to(SHRINES[i]) < 2.0:
			at_shrine = i
	var rest := at_shrine >= 0 and at_shrine != shrine
	shrine = at_shrine
	if rest:
		checkpoint = SHRINES[at_shrine]
		hero.hp = hero.max_hp
		hero.potions = T.POTIONS
		number(hero.position + Vector3(0, 1.8, 0), "CHECKPOINT", Color.CYAN)
	autosave -= dt
	if rest or stage != before or autosave <= 0.0:
		autosave = 10.0
		save_game()

func save_game() -> void:
	if not zones_on or hero.state == "dead":
		return
	var c := ConfigFile.new()
	c.set_value("save", "data", {pos = hero.position, hp = hero.hp, coins = coins, potions = hero.potions, xp = xp, level = level, stage = stage, boss = boss_dead, checkpoint = checkpoint, killed = killed})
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
	clear_enemies()
	hero.max_hp = T.HERO_HP + (level - 1) * 10.0
	hero.hp = clampf(d.hp, 1.0, hero.max_hp)
	hero.potions = d.potions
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
	if e.physical_keycode == KEY_E:
		if e.pressed:
			hero.press("potion")
	elif e.physical_keycode == KEY_R:
		if e.pressed and hud.over():
			respawn()
	else:
		super._unhandled_key_input(e)
