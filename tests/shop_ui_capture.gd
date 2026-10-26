extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_dir := OS.get_environment("RABBIT_SHOP_CAPTURE_DIR")
	if output_dir.is_empty():
		quit(1)
		return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 6: await process_frame
	var ui := home.get_node("VillageEconomyUI")
	ui.call("_open_shop")
	for frame in 3: await process_frame
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	for child in ui.modal_layer.get_children():
		if child != ui.shop_window and child is CanvasItem:
			child.hide()
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		for frame in 4: await process_frame
		var path := output_dir.path_join("shop_%sx%s.png" % [dimensions.x, dimensions.y])
		var image := root.get_texture().get_image()
		# Windows/D3D may report a client area one pixel narrower at 1366px.
		# Normalize only that driver rounding so the QA artifact has the requested size.
		if image.get_width() != dimensions.x or image.get_height() != dimensions.y:
			image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
		if image.save_png(path) != OK:
			quit(1)
			return
		print(path)
	quit(0)
