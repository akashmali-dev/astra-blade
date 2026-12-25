class_name MinimapWidget
extends Control

## Circular temple courtyard minimap mock with static dots for the 8 pillars,
## gopuram gateway marker, mock player center dot, and mock boss dot.

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.45

	# Outer shadow and obsidian disc
	draw_circle(c + Vector2(0, 3), r + 3.0, Color(0, 0, 0, 0.40))
	draw_circle(c, r, Color(0.08, 0.11, 0.15, 0.82))

	# Courtyard floor disc & subtle rangoli ring inside minimap
	draw_circle(c, r * 0.76, Color(0.14, 0.28, 0.30, 0.85))
	draw_arc(c, r * 0.52, 0.0, TAU, 36, Color(0.92, 0.56, 0.18, 0.48), 1.6, false)
	draw_arc(c, r * 0.26, 0.0, TAU, 28, Color(0.95, 0.84, 0.52, 0.38), 1.2, false)

	# North temple gopuram bar marker
	var gop_rect := Rect2(c.x - r * 0.28, c.y - r * 0.86, r * 0.56, r * 0.14)
	draw_rect(gop_rect, Color(0.94, 0.54, 0.16, 0.95), true)
	draw_rect(gop_rect, Color(0.98, 0.84, 0.44, 0.95), false, 1.2)

	# 8 static pillar dots around the arena perimeter
	for i in range(8):
		var angle := (float(i) + 0.5) * (TAU / 8.0)
		var pt := c + Vector2(cos(angle), sin(angle)) * (r * 0.66)
		draw_circle(pt, 3.0, Color(0.84, 0.67, 0.46, 0.95))
		draw_arc(pt, 3.0, 0.0, TAU, 12, Color(0.16, 0.70, 0.68, 0.9), 1.0, false)

	# 3 lit torch ember dots (120° triangle matching scene lights)
	for angle_deg in [60.0, 180.0, 300.0]:
		var a := deg_to_rad(angle_deg)
		var pt := c + Vector2(cos(a), sin(a)) * (r * 0.56)
		draw_circle(pt, 2.4, Color(1.0, 0.62, 0.20, 0.95))

	# Static mock boss dot (north side of courtyard)
	var boss_pt := c + Vector2(0.0, -r * 0.36)
	draw_circle(boss_pt, 5.2, Color(0.90, 0.20, 0.18, 1.0))
	draw_arc(boss_pt, 5.2, 0.0, TAU, 16, Color(1.0, 0.84, 0.46, 0.95), 1.4, false)

	# Static mock player dot (center)
	var player_pt := c + Vector2(0.0, r * 0.10)
	draw_circle(player_pt, 4.6, Color(0.98, 0.82, 0.30, 1.0))
	draw_arc(player_pt, 4.6, 0.0, TAU, 16, Color.WHITE, 1.4, false)

	# Ornate gold/teal outer compass ring
	draw_arc(c, r, 0.0, TAU, 48, Color(0.94, 0.77, 0.34, 0.92), 2.8, false)
	draw_arc(c, r - 3.5, 0.0, TAU, 44, Color(0.18, 0.68, 0.66, 0.62), 1.4, false)

	# Crisp compass "N" badge centered on north rim
	draw_circle(Vector2(c.x, c.y - r), 8.5, Color(0.08, 0.10, 0.14, 0.96))
	draw_arc(Vector2(c.x, c.y - r), 8.5, 0.0, TAU, 16, Color(0.94, 0.77, 0.34, 0.92), 1.4, false)
	var font := ThemeDB.fallback_font
	var n_size := font.get_string_size("N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
	draw_string(font, Vector2(c.x - n_size.x * 0.5, c.y - r + 4.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.88, 0.52, 1.0))
