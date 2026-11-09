extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var navigation := home.get_node("HomeMinimalUI")
	var village_view := home.get_node("VillageView")
	_check(navigation.selected_page == "home", "home must be selected initially")
	_check(not navigation.menu_panel.visible, "menu must be closed initially")
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = dimensions
		for frame in 3: await process_frame
		navigation.call("switch_to_page", "home")
		navigation.call("close_menu")

		await _click(navigation.main_buttons["home"])
		_check(navigation.active_menu == "home" and navigation.menu_panel.visible, "selected home opens its menu at %s" % dimensions)
		await _click(navigation.main_buttons["home"])
		_check(not navigation.menu_panel.visible, "second home click closes its menu at %s" % dimensions)

		await _click(navigation.main_buttons["village"])
		_check(navigation.selected_page == "village", "village click selects village at %s" % dimensions)
		_check(village_view.active, "village click activates VillageView at %s" % dimensions)
		_check(navigation.active_menu == "" and not navigation.menu_panel.visible, "first village click switches page without opening a menu at %s" % dimensions)
		await _click(village_view.navigation_buttons["village"])
		_check(navigation.active_menu == "" and not navigation.menu_panel.visible, "selected village stays on the map without opening the removed menu at %s" % dimensions)
		navigation.call("toggle_menu", "village")
		_check(navigation.active_menu == "" and not navigation.menu_panel.visible, "repeated village clicks keep the removed menu closed at %s" % dimensions)

		var book := home.get_node("JournalBookUI")
		await _click(village_view.navigation_buttons["diary"])
		_check(book.is_open(), "diary click opens the book at %s" % dimensions)
		_check(navigation.selected_page == "diary", "diary click selects diary at %s" % dimensions)
		var visible_count := 0
		for line: Control in navigation.selection_lines.values():
			if line.visible: visible_count += 1
		_check(visible_count == 1, "exactly one underline at %s" % dimensions)
		await _click(book.book.get_node("CloseBook"))
		_check(not book.is_open(), "book close button works at %s" % dimensions)
		_check(navigation.selected_page == book.return_page, "closing diary restores its return page at %s" % dimensions)
	if failures.is_empty():
		print("HOME_NAVIGATION_CLICK_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _click(button: Button) -> void:
	var click_position := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = click_position
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = click_position
	release.pressed = false
	root.push_input(release, true)
	await process_frame

func _check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
