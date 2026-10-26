extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	var ui := home.get_node("TravelPreparationUI")
	_expect(player.is_developer_test_mode(), "UI test uses DEV mode")
	_expect(ui.open_window(), "travel preparation opens")
	_expect(ui.window.visible, "window is visible")
	_expect(ui.artwork_root.get_node("Artwork").texture != null, "PNG artwork is loaded")
	_expect(ui.frog_options.item_count == 1, "single current character is offered")
	_expect(str(ui.frog_options.get_item_metadata(0)) == "amy", "frog option stores the internal id")
	_expect(ui.frog_options.get_item_text(0) == player.rabbit_data.rabbit_name, "frog option displays the player name")
	var expected_destinations := {"auto": "自動", "forest": "森林", "lake": "湖邊"}
	for index in ui.destination_options.item_count:
		var id := str(ui.destination_options.get_item_metadata(index))
		_expect(expected_destinations.get(id, "") == ui.destination_options.get_item_text(index), "destination keeps id and Chinese label: " + id)
	_expect(ui.item_options.item_count == 1 and str(ui.item_options.get_item_metadata(0)) == "none", "travel item only offers none")
	for index in ui.food_options.item_count:
		var id := str(ui.food_options.get_item_metadata(index))
		_expect(player.inventory_manager.get_item_amount(id) > 0, "food option is owned: " + id)
	var manager := player.travel_manager
	var old_active: Variant = manager._active_travel
	var old_history: Array[TravelHistoryEntry] = manager._history.duplicate()
	manager._active_travel = ActiveTravelData.new()
	ui._refresh()
	_expect(ui.frog_options.disabled and ui.destination_options.disabled and ui.food_options.disabled and ui.item_options.disabled and ui.confirm_button.disabled, "active travel locks all preparation controls")
	manager._active_travel = null
	var pending := TravelHistoryEntry.new()
	pending.travel_id = "ui_pending_test"
	pending.settlement_state = TravelHistoryEntry.SETTLEMENT_PENDING
	manager._history = [pending]
	ui._refresh()
	_expect(ui.status_label.text == "已完成待結算", "pending settlement is shown")
	_expect(ui.confirm_button.disabled, "pending settlement blocks confirmation")
	manager._history = old_history
	manager._active_travel = old_active
	ui._refresh()
	ui.close_window()
	_expect(not ui.window.visible, "window closes")
	if failures.is_empty():
		print("TRAVEL_PREPARATION_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
