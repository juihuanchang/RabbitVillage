extends Node

@onready var host: Node = get_parent()
@onready var player: RabbitCharacter = host.get_node("Background/Player") as RabbitCharacter
@onready var background_sprite: Sprite2D = host.get_node("Background/Sprite2D") as Sprite2D
var layer: CanvasLayer
var menu_button: Button
var menu_panel: PanelContainer
var menu_title: Label
var menu_grid: GridContainer
var coin_label: Label
var active_menu := ""
var selected_page := "home"
var main_buttons: Dictionary = {}
var selection_lines: Dictionary = {}

func _ready() -> void:
	_create_ui()
	call_deferred("_hide_legacy_hud")
	player.currency_manager.currency_changed.connect(func(_old: int, _new: int, _source: String, _id: String) -> void: _refresh_currency())
	_refresh_currency()

func _create_ui() -> void:
	layer = CanvasLayer.new()
	layer.name = "MinimalHomeLayer"
	layer.layer = 55
	add_child(layer)
	coin_label = Label.new()
	coin_label.name = "CurrencyLabel"
	coin_label.position = Vector2(87, 28)
	coin_label.custom_minimum_size = Vector2(130, 36)
	coin_label.add_theme_font_size_override("font_size", 20)
	coin_label.add_theme_color_override("font_color", Color("#614c32"))
	layer.add_child(coin_label)
	_create_navigation()
	menu_panel = PanelContainer.new()
	menu_panel.name = "HomeFunctionMenu"
	menu_panel.position = Vector2(22, 110)
	menu_panel.custom_minimum_size = Vector2(505, 0)
	menu_panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9edee"), Color("#b9a37c"), 18, 2, 8))
	layer.add_child(menu_panel)
	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 15)
	menu_panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	menu_title = Label.new()
	menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_title.add_theme_font_size_override("font_size", 22)
	menu_title.add_theme_color_override("font_color", Color("#574936"))
	header.add_child(menu_title)
	var close := Button.new()
	close.text = "關閉"
	close.custom_minimum_size = Vector2(65, 34)
	_style_button(close)
	close.pressed.connect(close_menu)
	header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.name = "FunctionScroll"
	scroll.custom_minimum_size = Vector2(0, 205)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	menu_grid = GridContainer.new()
	menu_grid.columns = 2
	menu_grid.add_theme_constant_override("h_separation", 8)
	menu_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(menu_grid)
	close_menu()

func _create_navigation() -> void:
	# 三組圖文畫在 PNG 裡；所有座標使用原圖像素並掛在 Sprite2D 下，與底圖一起縮放、置中。
	var image_half := background_sprite.texture.get_size() * 0.5
	var navigation := Control.new()
	navigation.name = "BackgroundNavigation"
	navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_sprite.add_child(navigation)
	# 原圖已印有「小麥的家」綠線。用同張圖的乾淨牆面遮住，避免切頁後留兩條線。
	var clean_wall := AtlasTexture.new()
	clean_wall.atlas = background_sprite.texture
	clean_wall.region = Rect2(1214, 116, 82, 14)
	var baked_line_cover := TextureRect.new()
	baked_line_cover.name = "BakedHomeUnderlineCover"
	baked_line_cover.texture = clean_wall
	baked_line_cover.position = Vector2(1214, 93) - image_half
	baked_line_cover.size = Vector2(82, 14)
	baked_line_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(baked_line_cover)
	for spec: Array in [
		["home", Rect2(1202, 10, 106, 83), 1220],
		["village", Rect2(1320, 10, 103, 83), 1336],
		["diary", Rect2(1432, 10, 101, 83), 1448],
	]:
		var key: String = spec[0]
		var rect: Rect2 = spec[1]
		var underline := Panel.new()
		underline.name = "%sSelectedUnderline" % key.capitalize()
		underline.position = Vector2(float(spec[2]), 98) - image_half
		underline.size = Vector2(70, 4)
		underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line_style := StyleBoxFlat.new()
		line_style.bg_color = Color("#8ca575")
		line_style.set_corner_radius_all(2)
		underline.add_theme_stylebox_override("panel", line_style)
		navigation.add_child(underline)
		selection_lines[key] = underline
		var button := Button.new()
		button.name = "%sMainButton" % key
		button.position = rect.position - image_half
		button.size = rect.size
		button.custom_minimum_size = rect.size
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.pressed.connect(toggle_menu.bind(key))
		navigation.add_child(button)
		main_buttons[key] = button
	_update_selection()

func _update_selection() -> void:
	for key: String in selection_lines:
		(selection_lines[key] as Control).visible = key == selected_page

func _button(title: String, at: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = title
	button.position = at
	button.custom_minimum_size = dimensions
	button.size = dimensions
	_style_button(button)
	layer.add_child(button)
	return button

func _style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color("#fffaf0b8"), Color("#b7aa85"), 13, 1, 4))
	button.add_theme_stylebox_override("hover", UIStyleFactory.panel(Color("#f2e9d9e8"), Color("#8fa578"), 13, 1, 5))
	button.add_theme_color_override("font_color", Color("#476047"))
	button.add_theme_font_size_override("font_size", 20)

func switch_to_page(page: String) -> bool:
	if page != "home" and page != "village" and page != "forest": return false
	var village := host.get_node_or_null("VillageView")
	var forest := host.get_node_or_null("ForestView")
	var room := host.get_node_or_null("Background/RoomHotspots")
	if village == null or room == null: return false
	close_menu()
	var is_home := page == "home"
	background_sprite.visible = is_home
	if player != null and player.has_method("set_in_home_room"):
		player.call("set_in_home_room", is_home)
	room.call("set_room_active", is_home)
	village.call("set_page_active", page == "village")
	if forest != null and forest.has_method("set_page_active"):
		forest.call("set_page_active", page == "forest")
	coin_label.visible = is_home
	selected_page = page
	_update_selection()
	return true

func toggle_menu(which: String) -> void:
	if which == "diary":
		var book := host.get_node_or_null("JournalBookUI")
		if book != null and book.call("is_open"):
			book.call("close_window")
		else:
			if book != null: book.set("return_page", selected_page)
			selected_page = "diary"
			_update_selection()
			close_menu()
			host.call("_open_diary")
		return
	if (which == "home" or which == "village" or which == "forest") and selected_page != which:
		switch_to_page(which)
		return
	# 村莊與森林功能改由地圖上的對應地點直接進入，不再顯示舊的彈出選單。
	if which == "village" or which == "forest":
		close_menu()
		return
	if active_menu == which:
		close_menu()
		return
	active_menu = which
	menu_title.text = {"home": "小屋", "village": "村莊", "diary": "日記", "system": "系統選單"}.get(which, "選單")
	for child: Node in menu_grid.get_children():
		menu_grid.remove_child(child)
		child.queue_free()
	match which:
		"home": _populate_home()
		"village": _populate_village()
		"diary": _populate_diary()
		"system": _populate_system()
	menu_panel.show()

func close_menu() -> void:
	active_menu = ""
	if menu_panel != null: menu_panel.hide()

func open_village_menu() -> bool:
	return switch_to_page("village")

func _entry(title: String, action: Callable, enabled := true) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(220, 44)
	button.disabled = not enabled
	_style_button(button)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(func() -> void:
		close_menu()
		action.call()
	)
	menu_grid.add_child(button)

func _populate_home() -> void:
	var life := host.get_node("RabbitLifeUI")
	_entry("小麥狀態", func(): host.call("_toggle_main_hud"))
	_entry("生活傾向", func(): life.call("_open_tendency"))
	_entry("成長相簿", func(): life.call("_open_album"))
	_entry("一般背包", func(): life.call("open_backpack_from_hotspot", false))
	_entry("食物與餵食", func(): host.get_node("VillageEconomyUI").call("open_food_from_hotspot"))
	_entry("旅行準備", func(): host.get_node("TravelPreparationUI").call("open_window"))

func _populate_village() -> void:
	var economy := host.get_node("VillageEconomyUI")
	var activity := host.get_node("HomeActivityUI")
	var building := host.get_node("VillageBuildingUI")
	_entry("村莊資訊", func(): building.call("open_village_info_from_hotspot"))
	_entry("村莊小店", func(): economy.call("_open_shop"))
	_entry("森林", func(): activity.call("_open_location", "forest"))
	_entry("湖邊", func(): activity.call("_open_location", "lake"))
	_entry("咖啡廳", func(): building.call("_open_cafe"))
	_entry("小休息亭", func(): building.call("_open_rest_popup"), player.building_manager.is_building_completed("rest_pavilion"))
	_entry("公告欄", func(): building.call("_open_notice_popup"), player.building_manager.is_building_completed("notice_board"))
	_entry("建築／村莊發展", func(): building.call("_toggle_build_mode"))
	_entry("野餐區", func(): economy.call("_open_picnic"))
	_entry("料理（舊功能）", func(): economy.call("_open_cooking"))

func _populate_diary() -> void:
	var life := host.get_node("RabbitLifeUI")
	_entry("小麥的日記", func(): host.call("_open_diary"))
	_entry("生活履歷", func(): life.call("_open_life_resume"))
	_entry("照片／成長相簿", func(): life.call("_open_album"))
	_entry("回憶收藏", func(): host.get_node("VillageEconomyUI").call("_open_collection"))

func _populate_system() -> void:
	_entry("小麥狀態", func(): host.call("_toggle_main_hud"))
	_entry("返回小屋", func(): switch_to_page("home"), selected_page != "home")
	_entry("村莊資訊", func(): host.get_node("VillageBuildingUI").call("open_village_info_from_hotspot"))
	_entry("小麥的日記", func(): toggle_menu("diary"))
	_entry("立即存檔", func():
		player.save_now()
		host.call("_show_toast", "已儲存遊戲進度")
	)

func _refresh_currency() -> void:
	coin_label.text = "🪙 %d" % player.get_coin_amount()

func _hide_legacy_hud() -> void:
	(host.get_node("CanvasLayer/AUI/TopActions") as Control).hide()
	if player.activity_manager.active_activity == null:
		(host.get_node("CanvasLayer/AUI/ActivityStatus") as Control).hide()
	var life := host.get_node("RabbitLifeUI")
	if life.toolbar != null: life.toolbar.hide()
	if life.needs_label != null: life.needs_label.hide()
	var economy := host.get_node("VillageEconomyUI")
	if economy.hub != null: economy.hub.hide()
	var activity := host.get_node("HomeActivityUI")
	if activity.map_layer != null: activity.map_layer.hide()
	var building := host.get_node("VillageBuildingUI")
	if building.visual_root != null: building.visual_root.hide()
	if building.carrot_label != null: building.carrot_label.get_parent().hide()
	if building.construction_status_label != null: building.construction_status_label.get_parent().hide()
	if building.toolbar != null and not building.build_mode: building.toolbar.hide()
	(host.get_node("HUDMenuLayer/HUDToggleButton") as Control).hide()
	var shortcut: Node = life.inventory_window.get_node_or_null("CookingShortcut") if life.inventory_window != null else null
	if shortcut is Button: shortcut.hide()
