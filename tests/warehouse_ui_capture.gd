extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_dir := OS.get_environment("RABBIT_WAREHOUSE_CAPTURE_DIR")
	if output_dir.is_empty(): quit(1); return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	var ui := home.get_node("RabbitLifeUI")
	if OS.get_environment("RABBIT_WAREHOUSE_CAPTURE_FIXTURE") == "1":
		var materials := {"leaf": 6, "twig": 16, "small_stone": 6, "driftwood": 5}
		for item_id: String in materials:
			var source := "fishing" if item_id == "driftwood" else "forest_explore"
			player.inventory_manager.add_item(item_id, materials[item_id], source, "warehouse_capture")
	if player.inventory_manager.get_item_amount("small_rice_ball") <= 0:
		player.inventory_manager.add_item("small_rice_ball", 3, "capture_only", "warehouse_ui")
	ui.open_backpack_from_hotspot(false)
	var category := OS.get_environment("RABBIT_WAREHOUSE_CAPTURE_CATEGORY")
	if category.is_empty(): category = "material"
	ui._show_category(category)
	if category == "material": ui._select_item("small_stone")
	for frame in 4: await process_frame
	for child in ui.modal_layer.get_children():
		if child != ui.inventory_window and child is CanvasItem:
			child.hide()
	for modal: CanvasItem in home.find_children(UIModalPresenter.MODAL_NODE_NAME, "ColorRect", true, false):
		modal.hide()
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		for frame in 4: await process_frame
		var path := output_dir.path_join("warehouse_%sx%s.png" % [dimensions.x, dimensions.y])
		if root.get_texture().get_image().save_png(path) != OK: quit(1); return
		print(path)
	quit(0)
