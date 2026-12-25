extends "res://scripts/world.gd"
const Ui = preload("res://scripts/ui.gd")
const PALACE_PILLARS = [
	Vector3(-9.2, 0, -152.0), Vector3(9.2, 0, -152.0),
	Vector3(-9.2, 0, -160.0), Vector3(9.2, 0, -160.0),
	Vector3(-9.2, 0, -168.0), Vector3(9.2, 0, -168.0),
]
var ui
var shots: Array = []
var boss_waves: Array = []
var rocks: Node3D
var lid: MeshInstance3D
var cave_lid: MeshInstance3D
var boss_door: MeshInstance3D
var relic: MeshInstance3D
var relic_pos := Vector3(0, 3.0, -193.0)
var cave_lights: Array[OmniLight3D] = []
var palace_lights: Array[OmniLight3D] = []
var light_burst: MeshInstance3D
var cinematic_t := 0.0
var cinematic_flash := 0.0
var _zone_mood := -1  # 0 outdoor sunset, 1 dark cave, 2 dark palace
var _relic_bob := 0.0

func _ready() -> void:
	super._ready()
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	ui = Ui.new()
	ui.world = self
	layer.add_child(ui)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func cube(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func build_arena() -> void:
	super.build_arena()
	# Analytic collision for Fort market stalls (geometry is merged in WorldGeometryBuilder)
	pillars.append_array([Vector3(-6, 0, -47), Vector3(-6, 0, -54), Vector3(6, 0, -45)])
	# Lohar Kaka (dynamic NPC figure)
	var smith = Figure.new()
	add_child(smith)
	smith.build(Color(0.35, 0.18, 0.1), Color(0.2, 0.2, 0.2), Color(0.5, 0.5, 0.55), false)
	smith.position = SMITH
	# Rocks blocking Mountain Cave entrance until Captain Kaal ("3:0") falls
	rocks = Node3D.new()
	add_child(rocks)
	var stone := mat_of(Color(0.42, 0.37, 0.34))
	var ball := SphereMesh.new()
	ball.radius = 1.2
	ball.height = 2.2
	ball.radial_segments = 8
	ball.rings = 4
	for at in [Vector3(-1.5, 4, -91), Vector3(1.4, 4, -91), Vector3(0, 5.6, -91.3)]:
		var r := MeshInstance3D.new()
		r.mesh = ball
		r.material_override = stone
		r.position = at
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rocks.add_child(r)
	# Forest bow chest lid (base is merged in WorldGeometryBuilder)
	lid = prop(cube(1.3, 0.25, 0.9), Color(1.0, 0.75, 0.2), CHEST + Vector3(0, 0.82, 0), false, 0.4)
	# Cave treasure chest lid (base is merged in WorldGeometryBuilder)
	cave_lid = prop(cube(1.3, 0.25, 0.9), Color(1.0, 0.62, 0.15), CAVE_CHEST + Vector3(0, 0.82, 0), false, 0.6)
	# Dark Palace Boss Door barrier at z = -172.0 (drops once palace guards defeated)
	boss_door = prop(cube(7.4, 5.6, 0.8), Color(0.26, 0.10, 0.42), Vector3(0, 5.8, -172.0), false, 0.9)
	# Astra Relic orb (appears after Asura King Vritra is defeated)
	var orb := SphereMesh.new()
	orb.radius = 0.55
	orb.height = 1.1
	orb.radial_segments = 10
	orb.rings = 6
	relic = prop(orb, Color(0.2, 0.98, 0.95), relic_pos + Vector3(0, 1.3, 0), false, 3.8)
	relic.visible = false
	# Expanding light burst mesh for Vritra death cinematic
	var burst_s := SphereMesh.new()
	burst_s.radius = 1.0
	burst_s.height = 2.0
	burst_s.radial_segments = 12
	burst_s.rings = 6
	var burst_m := StandardMaterial3D.new()
	burst_m.albedo_color = Color(0.95, 0.98, 1.0, 0.75)
	burst_m.emission_enabled = true
	burst_m.emission = Color(0.45, 0.95, 1.0)
	burst_m.emission_energy_multiplier = 4.0
	burst_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light_burst = MeshInstance3D.new()
	light_burst.mesh = burst_s
	light_burst.material_override = burst_m
	light_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light_burst.visible = false
	add_child(light_burst)
	# Zone-gated OmniLights (max 2 active per interior zone -> always <= 4 total lights!)
	for pos_c in [Vector3(0, 6.2, -104.0), Vector3(0, 5.2, -121.0)]:
		var l := OmniLight3D.new()
		l.position = pos_c
		l.light_color = Color(1.0, 0.48, 0.14)
		l.light_energy = 3.6
		l.omni_range = 20.0
		l.omni_attenuation = 1.15
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		cave_lights.append(l)
	for pos_p in [Vector3(0, 7.6, -158.0), Vector3(0, 8.0, -190.0)]:
		var l := OmniLight3D.new()
		l.position = pos_p
		l.light_color = Color(0.68, 0.30, 1.0) if pos_p.z < -170.0 else Color(0.18, 0.88, 0.86)
		l.light_energy = 4.2
		l.omni_range = 24.0
		l.omni_attenuation = 1.1
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		palace_lights.append(l)

func mat_of(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func ground(p: Vector3) -> float:
	if p.z < -113.0 and p.z > -129.0 and absf(p.x) > 1.85:
		return 1.6  # Lava surface below bridge
	return super.ground(p)

func clamp_area(p: Vector3) -> Vector3:
	var best: Vector3 = super.clamp_area(p)
	if not boss_dead:
		return best
	var flat_p := Vector3(p.x, 0, p.z)
	var options: Array = [
		Vector3(clampf(p.x, -2.6, 2.6), 0, clampf(p.z, -40.0, -9.0)),
		Vector3(FORT.x, 0, FORT.z) + (flat_p - Vector3(FORT.x, 0, FORT.z)).limit_length(11.0),
		Vector3(clampf(p.x, -3.0, 3.0), 0, clampf(p.z, -76.0, -59.0)),
		Vector3(CAVE.x, 0, CAVE.z) + (flat_p - Vector3(CAVE.x, 0, CAVE.z)).limit_length(8.5),
	]
	if killed.has("3:0"):
		# Mountain Cave Interior (entry tunnel, chamber, lava pit cavern, exit landing)
		options.append(Vector3(clampf(p.x, -2.6, 2.6), 0, clampf(p.z, -98.0, -89.0)))
		options.append(Vector3(clampf(p.x, -8.2, 8.2), 0, clampf(p.z, -113.0, -96.5)))
		options.append(Vector3(clampf(p.x, -7.0, 7.0), 0, clampf(p.z, -129.5, -112.5)))
		options.append(Vector3(clampf(p.x, -7.5, 7.5), 0, clampf(p.z, -144.5, -129.0)))
		options.append(Vector3(clampf(p.x, -2.8, 2.8), 0, clampf(p.z, -149.0, -143.5)))
		# Dark Palace Courtyard
		options.append(Vector3(clampf(p.x, -11.5, 11.5), 0, clampf(p.z, -171.2, -147.0)))
		if boss_door_open:
			# Boss Door passage + Vritra Throne Arena
			options.append(Vector3(clampf(p.x, -3.2, 3.2), 0, clampf(p.z, -178.0, -170.5)))
			var arena_flat := Vector3(VRITRA_ARENA.x, 0, VRITRA_ARENA.z)
			options.append(arena_flat + (flat_p - arena_flat).limit_length(13.4))
	for q in options:
		if q.distance_to(flat_p) < best.distance_to(flat_p):
			best = q
	return best

func collide(f) -> void:
	super.collide(f)
	# Keep enemies from walking off the lava bridge
	if f != hero and f.position.z < -113.0 and f.position.z > -129.0:
		f.position.x = clampf(f.position.x, -1.6, 1.6)
	# Dark Palace colonnade pillar collision
	if f.position.z < -146.0 and f.position.z > -172.0:
		var p := Vector3(f.position.x, 0, f.position.z)
		for cp in PALACE_PILLARS:
			if p.distance_to(cp) < 1.35:
				p = cp + (p - cp).normalized() * 1.35
		f.position.x = p.x
		f.position.z = p.z

func update_gate() -> void:
	super.update_gate()
	if rocks:
		rocks.visible = not killed.has("3:0")
	if boss_door:
		boss_door.position.y = -3.0 if boss_door_open else 5.8
	if relic:
		relic.visible = vritra_dead and not relic_recovered
		relic.position = relic_pos + Vector3(0, 1.3, 0)
	if cave_lid:
		cave_lid.visible = not cave_chest

func update_zones() -> void:
	for f in enemies.duplicate():
		if f.spawn_id == "" and f.state != "dead" and hero.flat(hero.position - f.position).length() > T.DESPAWN_DIST:
			despawn(f)
	super.update_zones()

func clear_enemies() -> void:
	super.clear_enemies()
	for s in shots + boss_waves:
		s[0].queue_free()
	shots.clear()
	boss_waves.clear()
	if light_burst:
		light_burst.visible = false
	cinematic_t = 0.0
	cinematic_flash = 0.0

func paint() -> void:
	var c: Color = T.TIER_COLORS[tier - 1]
	hero.blade_mat.albedo_color = c
	hero.blade_mat.emission = c
	hero.blade_mat.emission_energy_multiplier = 0.9 + tier * 0.6

func resolve(a, foe, atk: Dictionary, src = null) -> String:
	if a == hero and not atk.has("arrow"):
		var mult: float = (1.0 + (tier - 1) * T.TIER_BONUS) * T.DIFF_SWORD_DMG[difficulty]
		if mult != 1.0:
			atk = atk.duplicate()
			atk.dmg *= mult
	elif a != hero:
		var mult: float = diff_dmg()
		if easy_assist() and a.kind in ["guardian", "captain", "vritra"] and atk.get("kind", "") in ["slam", "dash"]:
			mult *= T.EASY_BOSS_SPECIAL_DMG
		if mult != 1.0:
			atk = atk.duplicate()
			atk.dmg *= mult
	return super.resolve(a, foe, atk, src)

func buy_upgrade() -> bool:
	if tier >= 5 or coins < T.UPGRADE_COST[tier - 1]:
		return false
	coins -= T.UPGRADE_COST[tier - 1]
	tier += 1
	paint()
	save_game()
	return true

func buy_potion() -> bool:
	if hero.potions >= potion_cap() or coins < T.POTION_COST:
		return false
	coins -= T.POTION_COST
	hero.potions += 1
	save_game()
	return true

func npc_near() -> String:
	if hero.state == "dead":
		return ""
	if hero.flat(hero.position - ELDER).length() < 3.0:
		return "elder"
	if hero.flat(hero.position - SMITH).length() < 3.0:
		return "smith"
	return ""

func talk_done(who: String) -> void:
	if who == "smith":
		ui.shop = true
	elif stage == 0:
		stage = 1
		save_game()
	elif stage == 8 and relic_recovered:
		stage = 9
		ui.ending = true
		save_game()

func script_for(who: String) -> Array:
	if who == "smith":
		if stage >= 6:
			return ["You cleared the mountain path, Veer! No small feat.", "Dark steel awaits inside the cave and Vritra's palace.", "Bring coins if you want that blade singing through shadow."]
		if stage >= 5:
			return ["Now that is a blade worth the name.", "Captain Kaal waits for you to swing, then strikes back.", "Break his guard with a heavy blow, Veer."]
		return ["Ha! Veer, is it? Lohar Kaka, at your service.", "Bring me coins and I will give that blade a fiercer temper.", "Potions too. Heroes bleed more than they admit."]
	match stage:
		0:
			return ["Veer! The Asura King Vritra came in the night.", "He stole our village Astra. Without its light the wells turn bitter.", "His hirelings hold the forest. Drive them out, every one."]
		1:
			return ["The forest still crawls with Vritra's hirelings.", "An old shrine chest there keeps a hunter's bow.", "Clear them all, then we will speak of the temple."]
		2:
			return ["The forest breathes again.", "Vritra's word has woken the Stone Guardian at the temple.", "Run from its red circle, then strike."]
		6:
			return ["Captain Kaal has fallen, and the mountain cave lies open.", "Mind the lava bridge deep within, and claim the cave's shrine.", "Beyond lies Vritra's Dark Palace."]
		7:
			return ["You stand at the threshold of the Dark Palace.", "Break Vritra's guard with a heavy strike when his blade glows blue.", "Recover our Astra Relic and bring it home!"]
		8:
			return ["You have returned, Veer! And the Astra shines bright again!", "Asura King Vritra's shadow lifts from our valley.", "The wells run sweet, and the people sing your name.", "Rest, hero. Our village will remember this dawn forever."]
		9:
			return ["Peace holds across the valley, Veer.", "Thank you for bringing the Astra home."]
	return ["The temple gate stands open.", "Vritra's captains rule the fort and the mountain path.", "Find Lohar Kaka in the Fort Town. No smith knows steel better."]

func objective() -> Vector3:
	if stage == 1:
		for i in ZONES[0].spawns.size():
			if not killed.has("0:%d" % i):
				return ZONES[0].spawns[i][1]
	if stage == 6:
		if hero.position.z > -96.0:
			return Vector3(0, 3.0, -96.0)
		if hero.position.z > -129.0:
			return Vector3(0, 3.0, -129.0)
		return Vector3(0, 3.0, -146.0)
	if stage == 7:
		if palace_left() > 0:
			for i in ZONES[5].spawns.size():
				if not killed.has("5:%d" % i):
					return ZONES[5].spawns[i][1]
		if vritra_dead and not relic_recovered:
			return relic_pos
		if hero.position.z > -172.0:
			return Vector3(0, 3.0, -172.0)
		for f in enemies:
			if f.kind == "vritra" and f.state != "dead":
				return f.position
		return VRITRA_ARENA
	return [ELDER, ELDER, Vector3(0, 0, -5), Vector3(0, 0, -56), SMITH, CAVE, Vector3(0, 3.0, -146.0), VRITRA_ARENA, ELDER, ELDER][clampi(stage, 0, 9)]

func zone_name() -> String:
	var z: float = hero.position.z
	if z > 42.0:
		return "VILLAGE"
	if z > 16.0:
		return "FOREST"
	if z > -24.0:
		return "TEMPLE"
	if z > -62.0:
		return "FORT TOWN"
	if z > -92.0:
		return "MOUNTAIN PATH"
	if z > -145.0:
		return "MOUNTAIN CAVE"
	if z > -172.0:
		return "DARK PALACE"
	return "VRITRA'S THRONE"

func cam_forward() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD

func aim_face() -> void:
	for f in by_distance():
		var d: Vector3 = hero.flat(f.position - hero.position)
		if f.state != "dead" and d.length() < T.AIM_RANGE and cam_forward().dot(d.normalized()) > 0.5:
			hero.face(f.position)
			return
	hero.face(hero.position + cam_forward())

func shoot() -> void:
	if ammo <= 0:
		return
	ammo -= 1
	var n := prop(cube(0.08, 0.08, 0.8), Color(0.6, 0.95, 1.0), hero.position + Vector3(0, 1.2, 0), false, 1.8)
	n.rotation.y = hero.rotation.y
	shots.append([n, 1.2])

func spawn_boss_wave(boss, atk: Dictionary) -> void:
	var n := prop(cube(3.2, 0.35, 0.45), Color(0.75, 0.22, 1.0), boss.position + Vector3(0, 0.85, 0), false, 4.0)
	n.rotation.y = boss.rotation.y
	boss_waves.append([n, 1.6, boss, atk])

func lava_respawn() -> void:
	var lava_dmg: float = T.LAVA_DMG * (0.6 if difficulty == 0 else (1.0 if difficulty == 1 else 1.3))
	var spawn_at: Vector3 = SHRINES[3] + Vector3(0, 0, -2.6)
	hero.hp = maxf(1.0, hero.hp - lava_dmg)
	hero.position = spawn_at
	hero.vy = 0.0
	hero.push = Vector3.ZERO
	hero.hurt_invuln = T.SPAWN_PROTECT
	hero.go("idle")
	pivot = spawn_at + Vector3(0, 1.4, 0)
	number(hero.position + Vector3(0, 2.0, 0), "LAVA! -%d HP" % int(round(lava_dmg)), Color(1.0, 0.35, 0.08))

func start_new_game_plus() -> void:
	if ui:
		ui.ending = false
		ui.npc = ""
		ui.shop = false
	super.start_new_game_plus()

func tick(dt: float) -> void:
	if ui and ui.modal():
		return
	# Vritra death cinematic slow-mo + expanding light burst
	if cinematic_t > 0.0:
		cinematic_t = maxf(0.0, cinematic_t - dt)
		cinematic_flash = maxf(0.0, cinematic_flash - dt * 0.55)
		if light_burst and light_burst.visible:
			var grow: float = 1.0 + (2.6 - cinematic_t) * 6.5
			light_burst.scale = Vector3.ONE * grow
		if cinematic_t <= 0.0:
			Engine.time_scale = 1.0
			if light_burst:
				light_burst.visible = false
	var frozen := freeze > 0.0
	super.tick(dt)
	if frozen:
		return
	# Lava bridge hazard check
	if hero.state != "dead" and hero.position.z < -112.5 and hero.position.z > -129.5 and absf(hero.position.x) > 1.85 and hero.position.y <= 2.35:
		lava_respawn()
	# Hero arrow projectiles
	for s in shots.duplicate():
		var n: MeshInstance3D = s[0]
		n.position -= n.transform.basis.z * T.ARROW_SPEED * 1.8 * dt
		s[1] -= dt
		var used := false
		for f in enemies:
			if f.state != "dead" and f.flat(f.position - n.position).length() < f.radius:
				resolve(hero, f, T.HERO_ARROW, n.position + n.transform.basis.z)
				used = true
				break
		if used or s[1] <= 0.0:
			n.queue_free()
			shots.erase(s)
	# Vritra Astra wave projectiles (dodgeable by sidestep, dodge i-frames, or jump!)
	for w in boss_waves.duplicate():
		var n: MeshInstance3D = w[0]
		n.position -= n.transform.basis.z * T.BOSS_WAVE_SPEED * dt
		w[1] -= dt
		var gone: bool = w[1] <= 0.0 or not is_instance_valid(w[2])
		if not gone and hero.state != "dead" and hero.flat(hero.position - n.position).length() < 1.6 and (hero.position.y - ground(hero.position)) < 1.1:
			gone = resolve(w[2], hero, w[3], n.position + n.transform.basis.z) != "dodged"
		if gone:
			n.queue_free()
			boss_waves.erase(w)
	# Forest bow chest
	if not bow and hero.state != "dead" and hero.flat(hero.position - CHEST).length() < 1.8:
		bow = true
		ammo = 10
		number(CHEST + Vector3(0, 1.5, 0), "BOW FOUND", Color.GOLD)
		save_game()
	lid.visible = not bow
	# Cave treasure chest
	if not cave_chest and hero.state != "dead" and hero.position.distance_to(CAVE_CHEST) < 2.2:
		cave_chest = true
		coins += T.CAVE_CHEST_COINS
		ammo = mini(T.MAX_ARROWS, ammo + T.CAVE_CHEST_ARROWS)
		hero.potions = potion_cap()
		number(CAVE_CHEST + Vector3(0, 1.8, 0), "TREASURE! +%dg" % T.CAVE_CHEST_COINS, Color.GOLD)
		save_game()
	cave_lid.visible = not cave_chest
	# Astra Relic pickup after Vritra falls
	if relic:
		relic.visible = vritra_dead and not relic_recovered
		if relic.visible:
			_relic_bob += dt * 3.0
			relic.position = relic_pos + Vector3(0, 1.3 + sin(_relic_bob) * 0.25, 0)
			if hero.state != "dead" and hero.flat(hero.position - relic_pos).length() < 2.6:
				relic_recovered = true
				relic.visible = false
				if stage < 8:
					stage = 8
				number(hero.position + Vector3(0, 2.2, 0), "ASTRA RELIC RECOVERED!", Color(0.2, 1.0, 0.95))
				show_boss_line("Astra Relic recovered! Return to Elder Rishi Dev.", 4.5)
				save_game()

func on_death(f) -> void:
	super.on_death(f)
	if bow:
		drop(f.position + Vector3(-0.8, 0, 0), "arrow", 5 if f.kind in ["archer", "palace_archer"] else 2)
	if f.kind == "captain":
		update_gate()
		drop(Vector3(0, ground(CAVE), -86), "coin", 150)
		save_game()
	if f.kind == "vritra":
		relic_pos = Vector3(clampf(f.position.x, -8.0, 8.0), 3.0, clampf(f.position.z, -198.0, -182.0))
		cinematic_t = 2.6
		cinematic_flash = 0.85
		if light_burst:
			light_burst.position = f.position + Vector3(0, 1.8, 0)
			light_burst.scale = Vector3.ONE
			light_burst.visible = true
		if auto:
			Engine.time_scale = 0.35
		show_boss_line("ASURA KING VRITRA DEFEATED — CLAIM THE ASTRA RELIC!", 5.0)
		update_gate()
		save_game()

func _update_atmosphere() -> void:
	var z: float = hero.position.z
	var mood := 0 if z > -92.0 else (1 if z > -145.0 else 2)
	if mood == _zone_mood:
		return
	_zone_mood = mood
	for l in cave_lights:
		l.visible = mood == 1
	for l in palace_lights:
		l.visible = mood == 2
	if arena_node and arena_node.has_method("set_torch_lights"):
		arena_node.set_torch_lights((0 if q_tier == 0 else (1 if q_tier <= 2 else 3)) if mood == 0 else 0)
	if world_env:
		if mood == 0:
			world_env.ambient_light_color = Color(0.38, 0.27, 0.44)
			world_env.ambient_light_energy = 0.42
			world_env.fog_light_color = Color(0.70, 0.34, 0.28)
			world_env.fog_density = 0.010
			if sun:
				sun.light_energy = 1.05
		elif mood == 1:
			world_env.ambient_light_color = Color(0.28, 0.16, 0.12)
			world_env.ambient_light_energy = 0.32
			world_env.fog_light_color = Color(0.18, 0.09, 0.06)
			world_env.fog_density = 0.024
			if sun:
				sun.light_energy = 0.14
		else:
			world_env.ambient_light_color = Color(0.24, 0.14, 0.36)
			world_env.ambient_light_energy = 0.38
			world_env.fog_light_color = Color(0.14, 0.08, 0.22)
			world_env.fog_density = 0.016
			if sun:
				sun.light_energy = 0.28

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if auto:
		_update_atmosphere()
	var floor_y := ground(cam.position)
	if auto and floor_y > 0.0:
		cam.position.y = maxf(cam.position.y, floor_y + 0.6)
		cam.look_at(pivot)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.echo:
		return
	if ui.ending:
		if e.pressed and e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_N]:
			start_new_game_plus()
		elif e.pressed and e.physical_keycode == KEY_ESCAPE:
			ui.ending = false
		return
	if ui.modal():
		if e.pressed and e.physical_keycode == KEY_T and ui.npc != "":
			ui.advance()
		elif e.pressed and e.physical_keycode == KEY_ESCAPE:
			ui.shop = false
	elif e.physical_keycode == KEY_F:
		if e.pressed:
			hero.press("aim")
		else:
			hero.release("aim")
	elif e.physical_keycode == KEY_T:
		if e.pressed and npc_near() != "":
			ui.open_talk(npc_near())
	else:
		super._unhandled_key_input(e)
