extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 6:
		await process_frame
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
	_expect(building.farm_main_status != null and not building.farm_main_status.text.is_empty(), "carrot plot shows a runtime status")
	for crop_id: String in ["Lettuce", "Tomato", "Carrot", "Mushroom", "Strawberry"]:
		_expect(building.farm_seed_panel.has_node("%sSeedCard" % crop_id), "%s seed card exists" % crop_id)
	for plot_number in range(1, 4):
		_expect(building.farm_artwork_root.has_node("Plot%dHitArea" % plot_number), "garden plot %d has a click area" % plot_number)
	_expect(building.farm_crop_images.size() == 3, "garden has one carrot visual per plot")
	for plot_index in 3:
		_expect(is_equal_approx(building.farm_crop_images[plot_index].position.x, [258.0, 623.0, 978.0][plot_index]), "carrot artwork aligns with plot %d" % (plot_index + 1))
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = dimensions
		await process_frame
		building.call("_layout_farm_window")
		var rect: Rect2 = building.farm_artwork_root.get_global_rect()
		_expect(rect.position.x >= -1.0 and rect.position.y >= -1.0, "garden stays centered at %s" % dimensions)
		_expect(rect.end.x <= dimensions.x + 1.0 and rect.end.y <= dimensions.y + 1.0, "garden stays inside viewport at %s (rect=%s)" % [dimensions, rect])
	building.call("_close_farm_window")
	_expect(not building.farm_window.visible, "return action closes the garden")
	_expect((home_ui.get("coin_label") as CanvasItem).visible, "home currency HUD returns after closing the garden")
	building.open_farm_from_hotspot()
	building.call("_on_carrot_seed_pressed")
	_expect(player.farm_manager.get_plot_state(1) == FarmState.GROWING, "first seed can be planted before unlocking the garden")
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
