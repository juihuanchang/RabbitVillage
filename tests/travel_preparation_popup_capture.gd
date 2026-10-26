extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_path := OS.get_environment("RABBIT_TRAVEL_POPUP_CAPTURE")
	if output_path.is_empty():
		quit(1)
		return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	if player.inventory_manager.get_item_amount("bread") <= 0:
		player.inventory_manager.add_item("bread", 1, "popup_capture", "travel_ui")
	var ui := home.get_node("TravelPreparationUI")
	ui.open_window()
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	for frame in 4: await process_frame
	ui.destination_options.show_popup()
	for frame in 4: await process_frame
	var result := root.get_texture().get_image().save_png(output_path)
	print(output_path)
	quit(0 if result == OK else 1)
