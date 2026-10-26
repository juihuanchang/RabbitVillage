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
	var before := player.inventory_manager.to_dict()
	_expect(ui.open_backpack_from_hotspot(false), "travel/general backpack entry opens warehouse")
	ui._show_category("food")
	_expect(ui.inventory_item_buttons.size() == 1 and ui.inventory_item_buttons.has("small_rice_ball"), "food category only shows small rice ball")
	ui._select_item("small_rice_ball")
	_expect(ui.detail_amount.text == "持有：%d" % player.get_item_amount("small_rice_ball"), "detail uses current amount")
	_expect(ui.detail_total.text == "累積取得：%d" % player.inventory_manager.get_total_obtained("small_rice_ball"), "detail uses total obtained")
	ui._show_category("material")
	var material_ids: Array[String] = ["leaf", "twig", "small_stone", "driftwood"]
	for index in material_ids.size():
		var id: String = material_ids[index]
		_expect(ui.inventory_item_buttons.has(id), "material category contains " + id)
		var row: Control = ui.inventory_item_buttons[id].get_parent() as Control
		_expect(row.get_node_or_null("ItemIcon") is TextureRect, id + " row reserves icon TextureRect")
		_expect(row.get_node_or_null("ItemName") is Label, id + " row has independent name label")
		_expect(row.get_node_or_null("ItemAmount") is Label, id + " row has independent amount label")
		_expect(row.get_node_or_null("RowBackground") is Panel, id + " row owns its background")
		_expect(row.get_node_or_null("SelectionOverlay") is Panel, id + " row owns its selection overlay")
		ui._select_item(id)
		_expect(ui.item_selection_overlay.visible, id + " uses the single selection overlay")
		_expect(ui.item_selection_overlay.get_parent() == row and ui.item_selection_overlay.position == Vector2.ZERO, id + " selection scrolls with its item row")
		_expect(ui.detail_title.text == ui.ITEM_NAMES[id], id + " updates right-side title")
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
	_expect(ui.category_selection_overlay.visible and ui.category_selection_overlay.position == Vector2(489, 211), "memory uses the same shared dynamic category highlight")
	_expect(ui.inventory_item_buttons.is_empty(), "memory category does not invent inventory souvenirs")
	_expect(player.inventory_manager.to_dict() == before, "browsing warehouse does not change inventory")
	ui.inventory_window.hide()
	_expect(ui.open_backpack_from_hotspot(true), "food bowl entry opens warehouse")
	_expect(ui._current_category() == "food" and ui.selected_item_id == "small_rice_ball", "food bowl selects small rice ball")
	home.queue_free()
	await process_frame
	if failures.is_empty():
		print("WAREHOUSE_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
