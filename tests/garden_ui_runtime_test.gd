extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var test_data_dir := OS.get_environment("GARDEN_TEST_APPDATA").replace("\\", "/")
	if not test_data_dir.is_empty() and not OS.get_user_data_dir().begins_with(test_data_dir + "/"):
		push_error("Garden test requires isolated save storage")
		quit(1)
		return
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 6:
		await process_frame
	await _dismiss_messages(home)
	var player := home.get_node("Background/Player") as RabbitCharacter
	var building := home.get_node("VillageBuildingUI")
	var previous_record: Dictionary = player.village_data.building_records.get("carrot_farm", {}).duplicate(true)
	player.village_data.building_records.erase("carrot_farm")
	_expect(building.open_farm_from_hotspot(), "small garden opens before construction")
	_expect(building.farm_window != null and building.farm_window.visible, "garden window is visible")
	var home_ui := home.get_node("HomeMinimalUI")
	_expect(not (home_ui.get("coin_label") as CanvasItem).visible, "home currency HUD is hidden over the garden")
	_expect(building.farm_artwork_root != null, "garden uses an ArtworkRoot")
	_expect(building.farm_seed_panel != null and building.farm_seed_panel.visible, "complete seed selection panel is visible")
	_expect(building.farm_plot_statuses.size() == 3, "each plot has a visible status badge")
	for crop_id: String in ["Lettuce", "Tomato", "Carrot", "Mushroom", "Strawberry"]:
		_expect(building.farm_seed_panel.has_node("%sSeedCard" % crop_id), "%s seed card exists" % crop_id)
	for plot_number in range(1, 4):
		_expect(building.farm_artwork_root.has_node("Plot%dHitArea" % plot_number), "garden plot %d has a click area" % plot_number)
	_expect(building.farm_crop_images.size() == 3, "garden has one crop visual per plot")
	_expect(building.farm_crop_textures.size() == 5, "all crop artwork loads")
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = dimensions
		await process_frame
		building.call("_layout_farm_window")
		var rect: Rect2 = building.farm_artwork_root.get_global_rect()
		_expect(rect.position.x >= -1.0 and rect.position.y >= -1.0, "garden stays centered at %s" % dimensions)
		var viewport_size := root.get_visible_rect().size
		_expect(rect.end.x <= viewport_size.x + 1.0 and rect.end.y <= viewport_size.y + 1.0, "garden stays inside viewport at %s (rect=%s)" % [dimensions, rect])
		_expect(rect.get_center().distance_to(viewport_size * 0.5) < 1.0, "garden fills the centered canvas at %s" % dimensions)
	building.call("_close_farm_window")
	_expect(not building.farm_window.visible, "return action closes the garden")
	_expect((home_ui.get("coin_label") as CanvasItem).visible, "home currency HUD returns after closing the garden")
	building.open_farm_from_hotspot()
	var seed_tab: Button = building.farm_artwork_root.get_node("SeedTab")
	await _click(seed_tab)
	_expect(not building.farm_seed_panel.visible, "seed tab hides the seed panel")
	await _click(seed_tab)
	_expect(building.farm_seed_panel.visible, "seed tab opens the seed panel")
	var crops := ["lettuce", "tomato", "mushroom"]
	for index in crops.size():
		var crop_id: String = crops[index]
		await _click(building.farm_seed_cards[crop_id])
		_expect(building.farm_selected_seed == crop_id, "seed card selects " + crop_id)
		_expect(player.farm_manager.get_plot_crop_id(index).is_empty(), "selecting a seed does not plant it")
		await _click(building.farm_artwork_root.get_node("Plot%dHitArea" % (index + 1)))
		_expect(player.farm_manager.get_plot_state(index) == FarmState.GROWING, "clicked empty plot starts to grow")
		_expect(player.farm_manager.get_plot_crop_id(index) == crop_id, "each plot stores its own crop")
		_expect(building.farm_crop_images[index].visible, "planted crop is visible")
		_expect(building.farm_plot_statuses[index].text.contains("生長中"), "growth countdown is visible")
		var saved_plot: Dictionary = player.village_data.farm.plot_cycles[index]
		_expect(FarmCycleData.from_dict(saved_plot).crop_id == crop_id, "save round trip preserves crop")
		await _dismiss_messages(home)
	var mushrooms_before := player.get_item_amount("mushroom")
	player.farm_manager.farm.plot_cycles[2]["ready_at"] = TimeManager.get_now() - 1.0
	building.call("_refresh_farm_window")
	_expect(building.farm_plot_statuses[2].text.contains("收成"), "mature plot shows the harvest action")
	var capture_path := OS.get_environment("GARDEN_TEST_CAPTURE")
	if not capture_path.is_empty():
		await RenderingServer.frame_post_draw
		var capture_result := root.get_texture().get_image().save_png(capture_path)
		_expect(capture_result == OK, "garden preview can be captured")
	var shovel: Button = building.farm_artwork_root.get_node("GardenShovel")
	await _click(shovel)
	await _click(building.farm_plot_statuses[2])
	_expect(player.farm_manager.get_plot_state(2) == FarmState.READY, "shovel protects mature crops")
	await _click(shovel)
	await _click(building.farm_plot_statuses[2])
	_expect(player.get_item_amount("mushroom") > mushrooms_before, "harvesting adds the right item to inventory")
	_expect(player.farm_manager.get_plot_state(2) == FarmState.IDLE, "harvest frees the plot")
	await _dismiss_messages(home)
	await _click(shovel)
	_expect(shovel.button_pressed, "shovel can be selected")
	_expect(building.farm_plot_statuses[0].text.contains("挖除"), "selected shovel shows digging action")
	await _click(building.farm_plot_statuses[0])
	await _click_shovel_confirmation(building.modal_layer, false)
	_expect(player.farm_manager.get_plot_crop_id(0) == "lettuce", "cancel keeps the growing crop")
	await _click(building.farm_plot_statuses[0])
	await _click_shovel_confirmation(building.modal_layer, true)
	_expect(player.farm_manager.get_plot_state(0) == FarmState.IDLE, "confirm clears the plot")
	_expect(player.village_data.farm.plot_cycles[0].is_empty(), "cleared plot is saved")
	_expect(not shovel.button_pressed, "shovel resets after digging")
	await _click(building.farm_seed_cards["carrot"])
	await _click(building.farm_plot_statuses[0])
	_expect(player.farm_manager.get_plot_crop_id(0) == "carrot", "cleared plot can be planted again")
	await _click(building.farm_artwork_root.get_node("ReturnToVillage"))
	_expect(not building.farm_window.visible and home_ui.selected_page == "village", "return button opens village page")
	if previous_record.is_empty():
		player.village_data.building_records.erase("carrot_farm")
	else:
		player.village_data.building_records["carrot_farm"] = previous_record
	home.queue_free()
	await process_frame
	if failures.is_empty():
		print("GARDEN_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func _click_shovel_confirmation(layer: CanvasLayer, confirm: bool) -> void:
	var modal := layer.get_node_or_null(UIModalPresenter.MODAL_NODE_NAME)
	_expect(modal != null, "digging a plot asks for confirmation")
	if modal == null:
		return
	var buttons := modal.find_children("*", "Button", true, false)
	_expect(buttons.size() == 2, "digging confirmation has two choices")
	if buttons.size() == 2:
		await _click(buttons[1 if confirm else 0])
		await process_frame

func _dismiss_messages(home: Node) -> void:
	for attempt in 8:
		var messages := home.find_children(UIModalPresenter.MODAL_NODE_NAME, "ColorRect", true, false)
		if messages.is_empty():
			return
		var message: Node = messages.back()
		var buttons := message.find_children("*", "Button", true, false)
		if buttons.is_empty():
			return
		await _click(buttons.back())
		await process_frame
