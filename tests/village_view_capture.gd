extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_dir := OS.get_environment("RABBIT_VILLAGE_CAPTURE_DIR")
	if output_dir.is_empty():
		push_error("RABBIT_VILLAGE_CAPTURE_DIR is required")
		quit(1)
		return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	home.get_node("HomeMinimalUI").call("switch_to_page", "village")
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		for frame in 4: await process_frame
		var capture_path := output_dir.path_join("village_%sx%s.png" % [dimensions.x, dimensions.y])
		var result := root.get_texture().get_image().save_png(capture_path)
		if result != OK:
			push_error("Capture failed: %s (%s)" % [capture_path, result])
			quit(1)
			return
		print(capture_path)
	quit(0)
