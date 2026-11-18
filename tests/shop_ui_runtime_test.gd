extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 6: await process_frame
	# An isolated save can show the daily shop notice before map input is available.
	for attempt in 10:
		var notices := home.find_children(UIModalPresenter.MODAL_NODE_NAME, "Control", true, false)
		if notices.is_empty(): break
		var buttons := notices[0].find_children("*", "Button", true, false)
		if buttons.is_empty(): break
		(buttons.back() as Button).pressed.emit()
		for frame in 3: await process_frame
	var ui := home.get_node("VillageEconomyUI")
	ui.call("_open_shop")
	for frame in 3: await process_frame
	_expect(ui.shop_window.visible, "shop opens from the shared entry")
	_expect(ui.shop_artwork_root != null, "artwork root exists")
	_expect(ui.shop_artwork_root.get_node_or_null("ShopArtwork") is TextureRect, "PNG is the shop shell")
	_expect(ui.shop_artwork_root.get_node_or_null("CloseShop") is Button, "transparent close hit area exists")
	_expect(ui.shop_artwork_root.get_node_or_null("Purchase") is Button, "transparent purchase hit area exists")
	var direct_panels := 0
	for child in ui.shop_window.get_children():
		if child is PanelContainer: direct_panels += 1
	_expect(direct_panels == 0, "shop contains no PanelContainer shell")
	_expect(ui.shop_list.get_child_count() > 0, "daily product list is populated")
	if not ui.shop_product_rows.is_empty():
		var product_id := str(ui.shop_product_rows.keys()[0])
		var row := ui.shop_product_rows[product_id] as Control
		_expect(row.get_node_or_null("ProductIcon") is TextureRect, "product row owns its icon")
		_expect(row.get_node_or_null("CoinIcon") is TextureRect, "product row owns its coin icon")
		_expect(row.get_node_or_null("HitArea") is Button, "product row owns its hit area")
		_expect(row.get_node_or_null("ProductInfoHitArea") is Button, "product row owns its introduction hit area")
		ui.call("_select_product", product_id)
		_expect(ui.shop_selection_overlay.get_parent() == row, "selection follows the selected row")
		_expect(ui.shop_detail_title.text != "選擇今日商品", "detail updates after selection")
		var maximum := int(ui.call("_maximum_purchase_quantity"))
		for repeat in 8: ui.call("_change_quantity", 1)
		_expect(int(ui.purchase_quantity) <= maxi(1, maximum), "quantity respects stock, coins, and the core limit")
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720)]:
		DisplayServer.window_set_size(dimensions)
		root.size = dimensions
		ui.call("_fit_shop_artwork")
		for frame in 2: await process_frame
		var art_rect: Rect2 = ui.shop_artwork_root.get_global_rect()
		var logical_size: Vector2 = ui.shop_window.size
		_expect(art_rect.position.x >= -1.0 and art_rect.position.y >= -1.0, "art remains on screen at %s" % dimensions)
		_expect(art_rect.end.x <= logical_size.x + 1.0 and art_rect.end.y <= logical_size.y + 1.0, "art fits viewport at %s" % dimensions)
	ui.shop_window.hide()
	_expect(home.get_node("VillageView").activate_hotspot("shop") == false, "hidden village hotspot remains blocked while in the cottage")
	home.get_node("HomeMinimalUI").switch_to_page("village")
	_expect(home.get_node("VillageView").activate_hotspot("shop"), "village hotspot opens the shop")
	_expect(ui.shop_window.visible, "village entry uses the same shop window")
	if failures.is_empty():
		print("SHOP_UI_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
