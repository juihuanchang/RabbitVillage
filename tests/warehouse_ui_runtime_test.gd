extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	var ui := home.get_node("RabbitLifeUI")
	player.inventory_manager.add_item("small_stone", 6, "forest_explore", "warehouse_test")
	player.inventory_manager.add_item("lettuce", 1, "farm_harvest", "warehouse_test")
	var before := player.inventory_manager.to_dict()
	_expect(ui.open_backpack_from_hotspot(false), "travel/general backpack entry opens warehouse")
	_expect(not ui.selected_item_id.is_empty(), "warehouse opens with a selected item")
	ui._show_category("food")
	_expect(ui.inventory_title.visible and ui.inventory_title.text == "倉庫・食物", "food tab updates the warehouse heading")
	_expect(ui.inventory_item_buttons.has("small_rice_ball"), "food category keeps the small rice ball")
	for id in ["carrot", "apple", "berry_juice"]:
		_expect(ui.inventory_item_buttons.has(id) == (player.get_item_amount(id) > 0), id + " appears only when owned")
	ui._select_item("small_rice_ball")
	_expect(ui.detail_amount.text == "持有：%d" % player.get_item_amount("small_rice_ball"), "detail uses current amount")
	_expect(ui.detail_total.text == "累積取得：%d" % player.inventory_manager.get_total_obtained("small_rice_ball"), "detail uses total obtained")
	ui._show_category("material")
	var material_ids: Array[String] = ["leaf", "twig", "small_stone", "driftwood"]
	for index in material_ids.size():
		var id: String = material_ids[index]
		_expect(ui.inventory_item_buttons.has(id), "material category contains " + id)
		var row: Control = ui.inventory_item_buttons[id].get_parent() as Control
		var icon := row.get_node("ItemIcon") as TextureRect
		_expect(icon.texture != null, id + " row has its watercolor icon")
		_expect(row.get_node_or_null("ItemName") is Label, id + " row has independent name label")
		_expect(row.get_node_or_null("ItemAmount") is Label, id + " row has independent amount label")
		_expect(row.get_node_or_null("RowBackground") is Panel, id + " row owns its background")
		_expect(row.get_node_or_null("SelectionOverlay") is Panel, id + " row owns its selection overlay")
		ui._select_item(id)
		_expect(ui.item_selection_overlay.visible, id + " uses the single selection overlay")
		_expect(ui.item_selection_overlay.get_parent() == row and ui.item_selection_overlay.position == Vector2.ZERO, id + " selection scrolls with its item row")
		_expect(ui.detail_title.text == ui.ITEM_NAMES[id], id + " updates right-side title")
		_expect(ui.detail_icon.texture == icon.texture, id + " updates right-side artwork")
		if id == "small_stone":
			_expect(ui.detail_first.text.contains("森林探索"), "known source is displayed")
	var scroll := ui.inventory_artwork_root.get_node("InventoryScroll") as ScrollContainer
	var selected_row := ui.item_selection_overlay.get_parent() as Control
	await process_frame
	var row_y_before := selected_row.global_position.y
	var name_offset_before := (selected_row.get_node("ItemName") as Label).global_position.y - row_y_before
	scroll.scroll_vertical = 7
	await process_frame
	var row_y_after := selected_row.global_position.y
	var name_offset_after := (selected_row.get_node("ItemName") as Label).global_position.y - row_y_after
	_expect(row_y_after < row_y_before, "scrolling moves the complete selected item row")
	_expect(is_equal_approx(name_offset_after, name_offset_before), "name remains aligned inside the scrolling row")
	_expect(ui.item_selection_overlay.get_parent() == selected_row, "selection remains attached while scrolling")
	_expect(ui.detail_icon is TextureRect and ui.detail_title_decoration is ColorRect, "detail layout reserves icon and title decoration")
	_expect(ui.category_selection_overlay.visible and ui.category_selection_overlay.position == Vector2(278, 211), "material uses the shared dynamic category highlight")
	ui._show_category("memory")
	_expect(ui.inventory_title.visible and ui.inventory_title.text == "倉庫・紀念品", "memory tab updates the heading")
	_expect(ui.category_selection_overlay.visible and ui.category_selection_overlay.position == Vector2(489, 211), "memory uses the same shared dynamic category highlight")
	_expect(ui.inventory_item_buttons.is_empty(), "memory category does not invent inventory souvenirs")
	_expect(player.inventory_manager.to_dict() == before, "browsing warehouse does not change inventory")
	ui.inventory_window.hide()
	_expect(ui.open_backpack_from_hotspot(true), "food bowl entry opens warehouse")
	_expect(ui._current_category() == "food" and ui.selected_item_id == "small_rice_ball", "food bowl selects small rice ball")
	_test_food_acquisition(player, ui)
	await process_frame
	for modal: CanvasItem in home.find_children(UIModalPresenter.MODAL_NODE_NAME, "ColorRect", true, false):
		modal.hide()
	ui.open_backpack_from_hotspot(false)
	await process_frame
	await _click(ui.inventory_tabs["memory"])
	_expect(ui._current_category() == "memory", "mouse click opens the keepsake tab")
	await _click(ui.inventory_tabs["material"])
	await _click(ui.inventory_item_buttons["small_stone"])
	_expect(ui.selected_item_id == "small_stone", "mouse click selects the stone")
	var close := ui.inventory_artwork_root.get_node("CloseWarehouse") as Button
	await _click(close)
	_expect(not ui.inventory_window.visible, "mouse click closes the warehouse")
	home.queue_free()
	await process_frame
	if failures.is_empty():
		print("WAREHOUSE_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _test_food_acquisition(player: RabbitCharacter, ui: Node) -> void:
	var cycle := FarmCycleData.new()
	cycle.farm_cycle_id = "warehouse_test_%s" % TimeManager.get_now()
	cycle.ready_at = TimeManager.get_now() - 1.0
	cycle.started_at = cycle.ready_at - 1.0
	player.farm_manager.farm.plot_cycles[0] = cycle.to_dict()
	_expect(player.farm_manager.harvest_plot(0) != null, "test crop is harvested")
	_expect_food_row(player, ui, "carrot", "胡蘿蔔")

	player.currency_manager.add_coins(100, "test", "warehouse_test")
	player.shop_manager.refresh_product_unlocks(60)
	for id in ["apple", "berry_juice"]:
		if not player.daily_shop_manager.has_offer(id):
			var offer := DailyShopOfferData.new()
			offer.product_id = id
			offer.day_key = player.daily_shop_manager.state.day_key
			player.daily_shop_manager.state.daily_offers.append(offer.to_dict())
		player.daily_shop_manager.state.daily_purchase_amounts.erase(id)
		_expect(player.shop_manager.purchase(id, 1).success, id + " is purchased from the shop")
		_expect_food_row(player, ui, id, "蘋果" if id == "apple" else "莓果汁")
	var amount := player.get_item_amount("berry_juice")
	if amount > 0:
		player.inventory_manager.remove_item("berry_juice", amount, "test", "warehouse_test")
	_expect(not ui.inventory_item_buttons.has("berry_juice"), "food disappears when its amount reaches zero")

func _expect_food_row(player: RabbitCharacter, ui: Node, id: String, title: String) -> void:
	var button := ui.inventory_item_buttons.get(id) as Button
	_expect(button != null, id + " appears in the open food list")
	if button == null:
		return
	var row := button.get_parent()
	_expect(row.get_node("ItemName").text == title, id + " shows its localized name")
	_expect(row.get_node("ItemAmount").text == "×%d" % player.get_item_amount(id), id + " shows the current quantity")

func _expect(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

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
