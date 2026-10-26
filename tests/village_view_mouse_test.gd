extends SceneTree

var failures: Array[String] = []
var activated: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var village := home.get_node("VillageView")
	var navigation := home.get_node("HomeMinimalUI")
	var player_id := home.get_node("Background/Player").get_instance_id()
	village.hotspot_activated.connect(func(id: String) -> void: activated.append(id))
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		for frame in 3: await process_frame
		navigation.switch_to_page("village")
		for id: String in ["shop", "forest", "lake", "cafe", "garden", "village_info", "house"]:
			var area := village.hotspots[id] as Area2D
			var center := area.get_global_transform_with_canvas() * Vector2.ZERO
			var before := activated.size()
			await _click(center)
			_expect(activated.size() == before + 1 and activated.back() == id, "%s mouse click at %s for %s" % [id, dimensions, center])
			_close_windows(home)
			for frame in 2: await process_frame
			if id != "house":
				_expect(village.active, "village remains active after %s" % id)
		_expect(not village.active and navigation.selected_page == "home", "house returns home at %s" % dimensions)
		await _click_button(navigation.main_buttons["village"])
		_expect(village.active, "cottage navigation opens village at %s" % dimensions)
		await _click_button(village.navigation_buttons["home"])
		_expect(not village.active and navigation.selected_page == "home", "village navigation opens cottage at %s" % dimensions)
		await _click_button(navigation.main_buttons["village"])
		await _click_button(village.navigation_buttons["diary"])
		_expect(home.get_node("JournalBookUI").is_open(), "village navigation opens diary at %s" % dimensions)
		home.get_node("JournalBookUI").close_window()
		_expect(village.active and navigation.selected_page == "village", "diary returns to village at %s" % dimensions)
		await _click_button(village.navigation_buttons["system"])
		_expect(navigation.menu_panel.visible and navigation.active_menu == "system", "painted menu icon opens existing system menu at %s" % dimensions)
		navigation.close_menu()
		_expect(home.get_node("Background/Player").get_instance_id() == player_id, "navigation retains Player at %s" % dimensions)
	if failures.is_empty():
		print("VILLAGE_VIEW_MOUSE_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _click(point: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = point
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	await physics_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	release.pressed = false
	root.push_input(release, true)
	await process_frame
	await physics_frame

func _click_button(button: Button) -> void:
	await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))

func _close_windows(home: Node) -> void:
	home.get_node("VillageEconomyUI").call("_close_windows")
	home.get_node("HomeActivityUI").location_popup.hide()
	home.get_node("CanvasLayer/AUI/ActivityPopup").hide()
	var building := home.get_node("VillageBuildingUI")
	building.call("_close_modal")
	building.village_info_window.hide()
	if building.cafe_view != null: building.cafe_view.hide()

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
