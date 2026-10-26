extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes  場景/home/HomePage.tscn") as PackedScene
	var home := packed.instantiate()
	root.add_child(home)
	await process_frame
	await process_frame
	await process_frame
	var hotspots := home.get_node("Background/RoomHotspots")
	var life_ui := home.get_node("RabbitLifeUI")
	var travel_ui := home.get_node("TravelPreparationUI")
	var building_ui := home.get_node("VillageBuildingUI")
	var economy_ui := home.get_node("VillageEconomyUI")
	var activity_ui := home.get_node("HomeActivityUI")
	_close_startup_windows(home, life_ui, building_ui, economy_ui, activity_ui, travel_ui)
	await process_frame
	await process_frame

	await _test_hotspot_shapes(hotspots, home)
	await _test_info_hotspots(hotspots)
	_test_food_and_backpack(hotspots, life_ui, travel_ui)
	await _test_garden(hotspots, building_ui)
	_test_door(hotspots, building_ui)
	_test_legacy_visibility(life_ui, building_ui, economy_ui, activity_ui)
	await _test_preserved_ui(home)

	if failures.is_empty():
		print("ROOM_HOTSPOT_INTEGRATION_TEST_OK")
		quit(0)
	else:
		for message: String in failures:
			push_error(message)
		quit(1)

func _close_startup_windows(home: Node, life_ui: Node, building_ui: Node, economy_ui: Node, activity_ui: Node, travel_ui: Node) -> void:
	for modal: Node in home.find_children(UIModalPresenter.MODAL_NODE_NAME, "Control", true, false):
		modal.queue_free()
	for window: Variant in [life_ui.inventory_window, life_ui.tendency_window, life_ui.album_window, travel_ui.window, building_ui.village_info_window, economy_ui.shop_window, economy_ui.cooking_window, economy_ui.food_window, economy_ui.picnic_window, economy_ui.collection_window, activity_ui.location_popup, activity_ui.growth_popup, activity_ui.album_window, home.diary_window, home.popup]:
		if window is CanvasItem:
			window.hide()

func _test_hotspot_shapes(hotspots: Node, home: Node) -> void:
	var ids := ["cave_bed", "water_basin", "small_garden", "food_bowl", "travel_bag", "door"]
	for id: String in ids:
		_expect(bool(hotspots.call("is_hotspot_ready", id)), "hotspot must be ready: " + id)
	var background := home.get_node("Background/Sprite2D") as Sprite2D
	_expect(is_equal_approx(background.scale.x, background.scale.y), "background must remain uniformly scaled")
	for viewport_size: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = viewport_size
		await process_frame
		for child: Node in hotspots.get_children():
			if child is Area2D:
				var point := (child as Area2D).global_position
				_expect(point.x >= 0.0 and point.x <= 1920.0 and point.y >= 0.0 and point.y <= 1080.0, "%s: hotspot outside design canvas: %s" % [viewport_size, child.name])

func _test_info_hotspots(hotspots: Node) -> void:
	var cave := hotspots.get_node("CaveBed") as Area2D
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	cave.input_event.emit(root, click, 0)
	_expect(hotspots.info_layer.get_node_or_null(UIModalPresenter.MODAL_NODE_NAME) != null, "CaveBed mouse event must open information")
	_expect(not bool(hotspots.call("activate_hotspot", "water_basin")), "open modal must block background hotspots")
	hotspots.call("close_hotspot_info")
	await process_frame
	_expect(bool(hotspots.call("activate_hotspot", "water_basin")), "WaterBasin must open information after close")
	hotspots.call("close_hotspot_info")
	await process_frame

func _test_food_and_backpack(hotspots: Node, life_ui: Node, travel_ui: Node) -> void:
	_expect(bool(hotspots.call("activate_hotspot", "food_bowl")), "FoodBowl must open existing food backpack")
	_expect((life_ui.inventory_window as Control).visible, "food backpack must be visible")
	_expect(str(life_ui.inventory_window.get_meta("category", "")) == "food", "FoodBowl must select food category")
	(life_ui.inventory_window as Control).hide()
	_expect(bool(hotspots.call("activate_hotspot", "travel_bag")), "TravelBag must open travel preparation")
	_expect((travel_ui.window as Control).visible, "travel preparation must be visible")
	_expect(not bool(hotspots.call("activate_hotspot", "door")), "travel preparation must block background hotspots")
	travel_ui.call("_open_inventory")
	_expect((life_ui.inventory_window as Control).visible, "general backpack must remain accessible")
	(life_ui.inventory_window as Control).hide()

func _test_garden(hotspots: Node, building_ui: Node) -> void:
	var player := hotspots.host.get_node("Background/Player") as RabbitCharacter
	var before := player.building_manager.get_building_state("carrot_farm")
	_expect(bool(hotspots.call("activate_hotspot", "small_garden")), "SmallGarden must open existing farm UI or locked information")
	_expect(player.building_manager.get_building_state("carrot_farm") == before, "SmallGarden must not bypass farm unlock state")
	_expect((building_ui.modal_layer as CanvasLayer).get_node_or_null(UIModalPresenter.MODAL_NODE_NAME) != null, "SmallGarden must open the existing farm modal")
	UIModalPresenter.close(building_ui.modal_layer)
	await process_frame

func _test_door(hotspots: Node, building_ui: Node) -> void:
	_expect(bool(hotspots.call("activate_hotspot", "door")), "Door must open village view")
	var minimal_ui: Node = hotspots.host.get_node("HomeMinimalUI")
	_expect(bool(hotspots.host.get_node("VillageView").active), "village view must be visible")
	_expect(not hotspots.room_active, "room hotspots must be inactive in village")
	_expect(bool(building_ui.call("open_village_info_from_hotspot")), "village information must remain accessible")
	(building_ui.village_info_window as Control).hide()
	minimal_ui.call("switch_to_page", "home")

func _test_legacy_visibility(life_ui: Node, building_ui: Node, economy_ui: Node, activity_ui: Node) -> void:
	_expect(not (life_ui.backpack_button as Button).visible, "old backpack shortcut must be hidden")
	_expect(not (building_ui.village_info_button as Button).visible, "old village shortcut must be hidden")
	_expect(bool(building_ui._hide_farm_shortcut), "old farm visual shortcut must be suppressed")
	_expect((economy_ui.food_shortcut_button as Button).visible, "multi-food entry must remain because it has additional uses")
	var home_map := (activity_ui.map_layer as CanvasLayer).get_node_or_null("HomeArea") as Button
	_expect(home_map == null or not home_map.visible, "duplicate home map shortcut must be hidden")

func _test_preserved_ui(home: Node) -> void:
	var diary_button := home.get_node("CanvasLayer/AUI/TopActions/DiaryButton") as Button
	diary_button.pressed.emit()
	await process_frame
	_expect(home.get_node("JournalBookUI").is_open(), "diary UI must remain usable")
	home.get_node("JournalBookUI").close_window()
	_expect(home.get_node_or_null("CanvasLayer/AUI/MainHUD") != null, "character status UI must remain")
	_expect(home.get_node_or_null("CanvasLayer/AUI/ActivityStatus") != null, "activity status UI must remain")

func _expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
