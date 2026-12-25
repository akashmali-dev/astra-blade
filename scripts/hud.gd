extends Control
const T = preload("res://scripts/tuning.gd")
const BUTTONS = {"attack": Vector2(-130, -130), "heavy": Vector2(-300, -100), "block": Vector2(-100, -300), "dodge": Vector2(-270, -260), "jump": Vector2(-460, -90), "skill": Vector2(-240, -430), "potion": Vector2(-420, -260)}
const R = 74.0
var world
var stick := Vector2.ZERO
var stick_id := -1
var stick_from := Vector2.ZERO
var look_id := -1
var held := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func spot(k: String) -> Vector2:
	return get_viewport_rect().size + BUTTONS[k]

func respawn_rect() -> Rect2:
	return Rect2(get_viewport_rect().size * 0.5 - Vector2(150, 50), Vector2(300, 100))

func over() -> bool:
	return world.hero.state == "dead" or (not world.zones_on and world.enemy.state == "dead")

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if over() and respawn_rect().has_point(e.position):
				world.respawn()
				return
			for k in BUTTONS:
				if e.position.distance_to(spot(k)) <= R:
					held[e.index] = k
					world.hero.press(k)
					return
			if e.position.x < get_viewport_rect().size.x * 0.5:
				if stick_id < 0:
					stick_id = e.index
					stick_from = e.position
			elif look_id < 0:
				look_id = e.index
		else:
			if held.has(e.index):
				world.hero.release(held[e.index])
				held.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			if e.index == look_id:
				look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			stick = ((e.position - stick_from) / 90.0).limit_length()
		elif e.index == look_id:
			world.yaw -= e.relative.x * T.ORBIT_SENS
			world.pitch = clampf(world.pitch - e.relative.y * T.ORBIT_SENS, -1.0, -0.1)

var _redraw_t := 0.0
func _process(dt: float) -> void:
	_redraw_t += dt
	if _redraw_t >= 0.05:  # 20Hz HUD redraw, input unaffected
		_redraw_t = 0.0
		queue_redraw()

func label(at: Vector2, text: String, size_px: int, c := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, at - Vector2(200, -size_px * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, 400, size_px, c)

func meter(y: float, v: float, c: Color) -> void:
	draw_rect(Rect2(30, y, 360, 22), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(30, y, 360 * v, 22), c)

func _draw() -> void:
	var h = world.hero
	var w := get_viewport_rect().size
	meter(24, h.hp / h.max_hp, Color(0.9, 0.2, 0.2))
	meter(54, h.energy / T.ENERGY_MAX, Color(0.1, 0.8, 1.0))
	label(Vector2(w.x - 100, 235), "FPS %d Q%d" % [Engine.get_frames_per_second(), world.q_tier], 22)
	# Antigravity-style boss bar (visual only; Sonnet input logic unchanged)
	var foe = world.hud_target()
	if foe:
		draw_rect(Rect2(w.x * 0.5 - 260, 14, 520, 30), Color(0.05, 0.04, 0.08, 0.75))
		draw_rect(Rect2(w.x * 0.5 - 254, 20, 508 * clampf(foe.hp / foe.max_hp, 0.0, 1.0), 18), Color(0.85, 0.15, 0.12))
		label(Vector2(w.x * 0.5, 62), "%s %d / %d" % [foe.title, ceili(foe.hp), int(foe.max_hp)], 22)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(30, 106), "Lv %d   XP %d   Coins %d" % [world.level, world.xp, world.coins], HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_string(font, Vector2(30, 134), world.quest_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.GOLD)
	# Minimap (live hero/enemy dots)
	var mc := Vector2(w.x - 110, 130)
	draw_circle(mc, 78, Color(0.08, 0.11, 0.15, 0.82))
	draw_arc(mc, 78, 0, TAU, 48, Color(0.94, 0.77, 0.34, 0.92), 2.5)
	var centre: Vector3 = world.hero.position if absf(world.hero.position.z) > 11.0 else Vector3.ZERO
	if centre == Vector3.ZERO:
		for i in 8:
			var ang := (float(i) + 0.5) * TAU / 8.0
			draw_circle(mc + Vector2(cos(ang), sin(ang)) * 62, 3, Color(0.84, 0.67, 0.46))
	var me: Vector3 = world.hero.position - centre
	draw_circle(mc + Vector2(me.x, me.z) * 5.6, 5, Color(0.98, 0.82, 0.30))
	for other in world.live():
		var off := Vector2(other.position.x - centre.x, other.position.z - centre.z) * 5.6
		if off.length() < 74.0:
			draw_circle(mc + off, 5, Color(0.90, 0.20, 0.18))
	label(mc + Vector2(0, -84), "N", 16, Color(1, 0.88, 0.52))
	if h.hits > 1:
		label(Vector2(w.x * 0.5, 100), "%d COMBO" % h.hits, 44, Color.GOLD)
	for k in BUTTONS:
		var ready_skill: bool = k == "skill" and h.energy >= T.ENERGY_MAX
		draw_circle(spot(k), R, Color(0.1, 0.8, 1.0, 0.6) if ready_skill else Color(0, 0, 0, 0.35))
		label(spot(k), k.to_upper() + (" %d" % h.potions if k == "potion" else ""), 24)
	var base := stick_from if stick_id >= 0 else Vector2(170, w.y - 170)
	draw_circle(base, 90, Color(1, 1, 1, 0.15))
	draw_circle(base + stick * 90, 40, Color(1, 1, 1, 0.4))
	if over():
		draw_rect(respawn_rect(), Color(0.1, 0.1, 0.1, 0.85))
		label(w * 0.5, "RESPAWN", 36)
