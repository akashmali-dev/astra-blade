extends SceneTree
func _init() -> void:
	call_deferred("_cap")
func _cap() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 90:
		await process_frame
	# pose: hero mid-arena facing enemy, camera behind
	main.hero.position = Vector3(0, 0, 3)
	main.enemy.position = Vector3(0, 0, -3)
	main.yaw = 0.0
	main.pitch = -0.32
	main.pivot = Vector3(0, 1.4, 3)
	for i in 30:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://screenshot-merged.png"))
	print("DRAW_CALLS=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("TRIS=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit(0)
