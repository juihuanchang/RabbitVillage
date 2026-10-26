extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_dir := OS.get_environment("RABBIT_TRAVEL_CAPTURE_DIR")
	if output_dir.is_empty():
		push_error("RABBIT_TRAVEL_CAPTURE_DIR is required")
		quit(1)
		return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	if player.inventory_manager.get_item_amount("bread") <= 0:
		player.inventory_manager.add_item("bread", 1, "capture_only", "travel_ui")
	var ui := home.get_node("TravelPreparationUI")
	ui.open_window()
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		for frame in 4: await process_frame
		var capture_path := output_dir.path_join("travel_preparation_%sx%s.png" % [dimensions.x, dimensions.y])
		var result := root.get_texture().get_image().save_png(capture_path)
		if result != OK:
			push_error("Capture failed: %s (%s)" % [capture_path, result])
			quit(1)
			return
		print(capture_path)
	quit(0)
