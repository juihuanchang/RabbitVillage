extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes  場景/home/HomePage.tscn") as PackedScene
	var home := packed.instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var row := home.get_node("CanvasLayer/AUI/TopActions") as HBoxContainer
	var navigation := home.get_node("HomeMinimalUI")
	for viewport_size: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		root.size = viewport_size
		await process_frame
		await process_frame
		_expect(not row.is_visible_in_tree(), "%s: legacy TopActions must remain hidden" % viewport_size)
		_expect(navigation.main_buttons.size() == 3, "%s: new navigation must contain exactly three buttons" % viewport_size)
		for key: String in ["home", "village", "diary"]:
			_expect(navigation.main_buttons.has(key), "%s: new navigation must contain %s" % [viewport_size, key])
		var buttons: Array[Button] = []
		for key: String in ["home", "village", "diary"]:
			if navigation.main_buttons.has(key):
				var button := navigation.main_buttons[key] as Button
				buttons.append(button)
				_expect(button.flat, "%s: %s navigation button must be transparent" % [viewport_size, key])
				_expect(button.focus_mode == Control.FOCUS_NONE, "%s: %s navigation button must not show focus styling" % [viewport_size, key])
		for index: int in range(buttons.size()):
			for other_index: int in range(index + 1, buttons.size()):
				_expect(not buttons[index].get_global_rect().intersects(buttons[other_index].get_global_rect()), "%s: new navigation buttons must not overlap" % viewport_size)
		var visible_underlines := 0
		for line: Control in navigation.selection_lines.values():
			if line.visible: visible_underlines += 1
		_expect(visible_underlines == 1, "%s: exactly one navigation underline must be visible" % viewport_size)
	navigation.call("switch_to_page", "home")
	(navigation.main_buttons["diary"] as Button).pressed.emit()
	await process_frame
	_expect(home.get_node("JournalBookUI").is_open(), "new diary navigation button must open JournalBookUI")
	if failures.is_empty():
		print("HOME_TOP_ACTIONS_LAYOUT_TEST_OK")
		quit(0)
	else:
		for message: String in failures:
			push_error(message)
		quit(1)

func _expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
