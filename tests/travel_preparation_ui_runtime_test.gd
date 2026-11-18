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
	var expected_name := player.rabbit_data.rabbit_name
	if expected_name.strip_edges().is_empty() or expected_name.strip_edges().to_lower() == "amy":
		expected_name = "小麥"
	_expect(ui.frog_options.get_item_text(0) == expected_name.strip_edges(), "frog option displays the localized player name")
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
	_test_departure(player, ui)
	home.queue_free()
	await process_frame
	if failures.is_empty():
		print("TRAVEL_PREPARATION_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _test_departure(player: RabbitCharacter, ui: Node) -> void:
	player.inventory_manager.add_item("apple", 2, "test", "travel_ui_test")
	ui.open_window()
	for index in ui.food_options.item_count:
		if ui.food_options.get_item_metadata(index) == "apple":
			ui.food_options.select(index)
	var amount := player.get_item_amount("apple")
	var hunger := player.rabbit_data.hunger
	player.rabbit_data.hunger = 0
	ui.confirm_button.pressed.emit()
	_expect(ui.window.visible and ui.status_label.text == "太餓，無法出發", "blocked departure shows its reason")
	_expect(player.get_item_amount("apple") == amount, "blocked departure does not consume food")
	player.rabbit_data.hunger = maxi(hunger, 15)
	player.rabbit_data.energy = 100
	ui.confirm_button.pressed.emit()
	var active := player.activity_manager.get_current_activity()
	_expect(active != null and active.activity.activity_id in ["forest_walk", "forest_explore", "fishing"], "auto starts one of the three activities")
	_expect(not ui.window.visible, "successful departure closes preparation")
	_expect(player.get_item_amount("apple") == amount - 1, "departure uses one selected food")
	ui.open_window()
	ui.confirm_button.pressed.emit()
	_expect(ui.confirm_button.disabled and player.get_item_amount("apple") == amount - 1, "duplicate confirmation does not consume another food")
	if active == null: return
	var coins := player.get_coin_amount()
	active.ends_at = TimeManager.get_now() - 1.0
	_expect(player.activity_manager.check_for_completion(), "travel activity completes through the standard activity manager")
	_expect(player.get_coin_amount() > coins, "travel awards the selected activity's normal coins")
	_expect(player.get_item_amount("apple") == amount - 1, "activity completion does not consume food again")

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
