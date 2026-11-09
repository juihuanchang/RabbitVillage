extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for i in 5: await process_frame
	var minimal := home.get_node("HomeMinimalUI")
	var life := home.get_node("RabbitLifeUI")
	var economy := home.get_node("VillageEconomyUI")
	var building := home.get_node("VillageBuildingUI")
	var hotspots := home.get_node("Background/RoomHotspots")
	_expect(minimal.menu_button == null, "hamburger menu entry must be removed")
	_expect(not minimal.menu_panel.visible, "no main menu should be expanded at startup")
	_expect(not economy.hub.visible, "village life panel must not be permanent")
	_expect(not life.toolbar.visible and not life.needs_label.visible, "detailed status toolbar must be hidden")
	_expect(not building.visual_root.visible, "old large building sprites must be hidden")
	_expect(not (home.get_node("CanvasLayer/AUI/TopActions") as Control).visible, "old top buttons must be hidden")
	_expect(not (home.get_node("HUDMenuLayer/HUDToggleButton") as Control).visible, "old menu toggle must be hidden")
	_expect(not (home.get_node("HomeActivityUI").map_layer as CanvasLayer).visible, "floating location buttons must be hidden")
	_expect(not home.has_node("DeveloperTestPanel"), "Developer Test Panel must not exist in the formal home UI")
	minimal.call("toggle_menu", "home")
	_expect(minimal.menu_panel.visible and minimal.menu_grid.get_child_count() == 6, "home menu exposes existing functions")
	minimal.call("toggle_menu", "home")
	_expect(not minimal.menu_panel.visible, "home menu closes on second click")
	minimal.call("toggle_menu", "village")
	_expect(home.get_node("VillageView").active and not minimal.menu_panel.visible, "village button switches visual scene")
	_expect(not hotspots.room_active, "room hotspots are inactive in village")
	minimal.call("toggle_menu", "village")
	_expect(not minimal.menu_panel.visible and minimal.active_menu == "", "second village click keeps the removed village menu closed")
	minimal.call("toggle_menu", "village")
	_expect(not minimal.menu_panel.visible and minimal.active_menu == "", "village map remains the only village navigation surface")
	minimal.call("switch_to_page", "home")
	minimal.call("toggle_menu", "diary")
	_expect(home.get_node("JournalBookUI").is_open(), "diary button opens the book")
	_expect(not minimal.menu_panel.visible, "diary no longer opens the old submenu")
	home.get_node("JournalBookUI").close_window()
	minimal.call("toggle_menu", "home")
	minimal.call("toggle_menu", "village")
	_expect(home.get_node("VillageView").active and not minimal.menu_panel.visible, "switching from home menu opens village view")
	minimal.call("switch_to_page", "home")
	_expect(bool(hotspots.call("activate_hotspot", "door")), "door must open village view")
	_expect(home.get_node("VillageView").active, "door must select village view")
	minimal.call("switch_to_page", "home")
	for id: String in ["cave_bed", "water_basin", "small_garden", "food_bowl", "travel_bag", "door"]:
		_expect(bool(hotspots.call("is_hotspot_ready", id)), "hotspot must remain ready: " + id)
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = dimensions
		await process_frame
		var buttons: Array[Button] = []
		for key: String in ["home", "village", "diary"]: buttons.append(minimal.main_buttons[key])
		for index in range(buttons.size() - 1):
			_expect(not buttons[index].get_global_rect().intersects(buttons[index + 1].get_global_rect()), "main buttons must not overlap: %s" % dimensions)
		minimal.call("toggle_menu", "village")
		await process_frame
		_expect(home.get_node("VillageView").active and not minimal.menu_panel.visible, "village art opens at %s" % dimensions)
		minimal.call("toggle_menu", "village")
		_expect(not minimal.menu_panel.visible and minimal.active_menu == "", "removed village menu stays closed at %s" % dimensions)
		minimal.call("close_menu")
		minimal.call("switch_to_page", "home")
	if failures.is_empty():
		print("HOME_MINIMAL_UI_TEST_OK")
		quit(0)
	else:
		for message: String in failures: push_error(message)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
