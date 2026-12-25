extends Control
const T = preload("res://scripts/tuning.gd")
var world
var npc := ""
var lines: Array = []
var line := 0
var shop := false
var ending := false
var redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func modal() -> bool:
	return npc != "" or shop or ending

func open_talk(who: String) -> void:
	npc = who
	lines = world.script_for(who)
	line = 0

func advance() -> void:
	line += 1
	if line >= lines.size():
		var who := npc
		npc = ""
		world.talk_done(who)

func panel() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 340, s.y - 300, 680, 280)

func row(i: int) -> Rect2:
	return Rect2(panel().position + Vector2(30, 56 + i * 72), Vector2(620, 62))

func ending_panel() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x * 0.5 - 370, s.y * 0.5 - 245, 740, 490)

func ng_rect() -> Rect2:
	var p := ending_panel()
	return Rect2(p.position + Vector2(95, 348), Vector2(550, 62))

func cont_rect() -> Rect2:
	var p := ending_panel()
	return Rect2(p.position + Vector2(170, 420), Vector2(400, 50))

func talk_spot() -> Vector2:
	var s := get_viewport_rect().size
	return Vector2(s.x * 0.5, s.y - 90)

func format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	var mins := total / 60
	var rem := total % 60
	return "%02d:%02d" % [mins, rem]

func tap(p: Vector2) -> bool:
	if ending:
		if ng_rect().has_point(p):
			world.start_new_game_plus()
		elif cont_rect().has_point(p):
			ending = false
		return true
	if npc != "":
		advance()
		return true
	if shop:
		if row(0).has_point(p):
			world.buy_upgrade()
		elif row(1).has_point(p):
			world.buy_potion()
		elif row(2).has_point(p):
			shop = false
		return true
	if world.npc_near() != "" and p.distance_to(talk_spot()) <= 60.0:
		open_talk(world.npc_near())
		return true
	return false

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed:
		if tap(e.position):
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and modal():
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	redraw += dt
	if redraw >= 0.05:
		redraw = 0.0
		queue_redraw()

func text(at: Vector2, s: String, size_px: int, c := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, at - Vector2(330, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 660, size_px, c)

func _draw() -> void:
	var s := get_viewport_rect().size
	text(Vector2(s.x - 110, 266), world.zone_name(), 20, Color.GOLD)
	if world.stage < 9 and not ending:
		var d: Vector3 = Basis(Vector3.UP, -world.yaw) * (world.objective() - world.hero.position)
		var dir := Vector2(d.x, d.z).normalized()
		if dir != Vector2.ZERO:
			var c := Vector2(s.x * 0.5, 160)
			var side := dir.orthogonal() * 14.0
			draw_colored_polygon(PackedVector2Array([c + dir * 28.0, c - dir * 10.0 + side, c - dir * 10.0 - side]), Color.GOLD)
			text(c + Vector2(0, 50), "%d m" % int(Vector2(d.x, d.z).length()), 18)
	if not modal():
		if world.npc_near() != "":
			draw_circle(talk_spot(), 60, Color(0.1, 0.4, 0.5, 0.85))
			text(talk_spot() + Vector2(0, 8), "TALK", 24)
		return
	if ending:
		var ep := ending_panel()
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.01, 0.05, 0.72))
		draw_rect(ep.grow(4), Color(0.95, 0.74, 0.24, 0.95))
		draw_rect(ep, Color(0.06, 0.04, 0.12, 0.97))
		var cx := ep.position.x + ep.size.x * 0.5
		var title_txt := "VICTORY — THE ASTRA RETURNS" if world.ng_plus == 0 else "VICTORY — NEW GAME+ %d CLEARED" % world.ng_plus
		text(Vector2(cx, ep.position.y + 52), title_txt, 30, Color.GOLD)
		text(Vector2(cx, ep.position.y + 88), "Asura King Vritra has fallen. Peace returns to the valley.", 20, Color(0.86, 0.94, 0.98))
		draw_rect(Rect2(ep.position + Vector2(70, 112), Vector2(600, 168)), Color(0.12, 0.08, 0.20, 0.9))
		text(Vector2(cx, ep.position.y + 150), "TIME   %s     •     LEVEL   %d" % [format_time(world.play_time), world.level], 24, Color.WHITE)
		text(Vector2(cx, ep.position.y + 196), "COINS   %d     •     DEATHS   %d" % [world.coins, world.deaths], 24, Color.WHITE)
		text(Vector2(cx, ep.position.y + 242), "SWORD TIER   %d     •     %s" % [world.tier, T.DIFF_NAMES[world.difficulty]], 22, Color(0.55, 0.95, 0.92))
		text(Vector2(cx, ep.position.y + 318), "Credits: Astra — Built by Akash & Team  •  Godot 4.8", 18, Color(0.8, 0.76, 0.88))
		draw_rect(ng_rect(), Color(0.32, 0.16, 0.56))
		text(ng_rect().get_center() + Vector2(0, 8), "NEW GAME+  (Keep Tier/Lv, Enemies +30%)", 22, Color.GOLD)
		draw_rect(cont_rect(), Color(0.18, 0.14, 0.24))
		text(cont_rect().get_center() + Vector2(0, 7), "CONTINUE EXPLORING", 20, Color.WHITE)
		return
	var p := panel()
	draw_rect(p, Color(0.06, 0.04, 0.08, 0.94))
	var mid := p.position + Vector2(340, 36)
	if npc != "":
		text(mid, "Elder Rishi Dev" if npc == "elder" else "Lohar Kaka", 26, Color.GOLD)
		draw_multiline_string(ThemeDB.fallback_font, p.position + Vector2(30, 100), lines[line], HORIZONTAL_ALIGNMENT_CENTER, 620, 26)
		text(p.position + Vector2(340, 255), "tap to continue", 18, Color.GRAY)
		return
	text(mid, "LOHAR KAKA'S FORGE   (coins %d)" % world.coins, 24, Color.GOLD)
	var up: String = "SWORD IS AT TIER 5" if world.tier >= 5 else "UPGRADE SWORD TO TIER %d  -  %d coins" % [world.tier + 1, T.UPGRADE_COST[world.tier - 1]]
	var labels := [up, "BUY POTION  -  %d coins   (%d/%d)" % [T.POTION_COST, world.hero.potions, world.potion_cap()], "CLOSE"]
	for i in 3:
		draw_rect(row(i), Color(0.25, 0.18, 0.12))
		text(row(i).get_center() + Vector2(0, 8), labels[i], 24)
