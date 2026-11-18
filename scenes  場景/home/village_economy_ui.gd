extends Node

const SHOP_ARTWORK := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/shop_ui.png")
const SHOP_APPLE_ART := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/shop_apple.png")
const SHOP_CARROT_ART := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_crop_carrot.png")
const SHOP_ARTWORK_SIZE := Vector2(1448, 1086)
const SHOP_DISPLAY_SCALE := 0.92

const PRODUCT_ORDER := ["apple", "bread", "berry_juice", "small_snack"]
const PRODUCT_DATA := {
	"apple": {"name": "蘋果", "description": "清脆多汁的紅蘋果。", "price": 6, "stock": 3, "effect": "飢餓 +10　心情 +2"},
	"bread": {"name": "麵包", "description": "剛出爐、帶著溫暖香氣的麵包。", "price": 10, "stock": 2, "effect": "飢餓 +18　體力 +3"},
	"berry_juice": {"name": "莓果汁", "description": "酸甜莓果調成的清爽果汁。", "price": 14, "stock": 2, "effect": "體力 +5　心情 +6"},
	"small_snack": {"name": "小點心", "description": "適合帶去野餐的小份點心。", "price": 8, "stock": 3, "effect": "飢餓 +8　心情 +3"}
}
const RECIPE_ORDER := ["recipe_carrot_sandwich", "recipe_forest_salad", "recipe_berry_toast", "recipe_picnic_snack"]
const RECIPE_DATA := {
	"recipe_carrot_sandwich": {"name": "胡蘿蔔三明治", "result": "carrot_sandwich", "ingredients": {"carrot": 1, "bread": 1}},
	"recipe_forest_salad": {"name": "森林沙拉", "result": "forest_salad", "ingredients": {"leaf": 2, "apple": 1}},
	"recipe_berry_toast": {"name": "莓果吐司", "result": "berry_toast", "ingredients": {"bread": 1, "berry_juice": 1}},
	"recipe_picnic_snack": {"name": "野餐小點", "result": "picnic_snack", "ingredients": {"small_snack": 1, "apple": 1}}
}
const ITEM_NAMES := {
	"carrot": "胡蘿蔔", "leaf": "葉子", "twig": "小樹枝", "small_stone": "小石頭", "driftwood": "漂流木",
	"apple": "蘋果", "bread": "麵包", "berry_juice": "莓果汁", "small_snack": "小點心",
	"carrot_sandwich": "胡蘿蔔三明治", "forest_salad": "森林沙拉", "berry_toast": "莓果吐司", "picnic_snack": "野餐小點"
}
const FOOD_IDS := ["carrot", "apple", "bread", "berry_juice", "small_snack", "carrot_sandwich", "forest_salad", "berry_toast", "picnic_snack"]
const FOOD_EFFECTS := {
	"carrot": "飢餓 +8", "apple": "飢餓 +10　心情 +2", "bread": "飢餓 +18　體力 +3",
	"berry_juice": "體力 +5　心情 +6", "small_snack": "飢餓 +8　心情 +3",
	"carrot_sandwich": "飢餓 +25　體力 +5", "forest_salad": "飢餓 +15　心情 +8",
	"berry_toast": "飢餓 +20　心情 +10", "picnic_snack": "飢餓 +18　體力 +6　心情 +8"
}
const FAILURE_TEXT := {
	"not_enough_coins": "金幣好像不太夠。", "daily_limit_reached": "今天已經買很多了。",
	"product_locked": "這個商品還沒有開放。", "not_available_today": "今天沒有販售這個商品。",
	"not_enough_ingredients": "材料好像不太夠。", "recipe_locked": "還沒有想到這道料理。",
	"daily_limit": "今天已經在野餐區待很久了。", "cooldown": "先休息一下再來吧。"
}
const PREVIEW_PRODUCT_UNLOCKS := {"apple": true, "bread": true, "berry_juice": false, "small_snack": true}
const PREVIEW_RECIPE_UNLOCKS := {"recipe_carrot_sandwich": true, "recipe_forest_salad": true, "recipe_berry_toast": false, "recipe_picnic_snack": false}

var player: Node
var layer: CanvasLayer
var modal_layer: CanvasLayer
var hub: PanelContainer
var food_shortcut_button: Button
var shop_window: Control
var shop_artwork_root: Control
var cooking_window: Control
var food_window: Control
var picnic_window: Control
var collection_window: Control
var shop_list: VBoxContainer
var shop_detail_title: Label
var shop_buy_button: Button
var shop_buy_tab: Button
var shop_sell_tab: Button
var shop_sale_labels: Array[Label] = []
var shop_quantity_label: Label
var shop_coin_label: Label
var shop_detail_icon: TextureRect
var shop_detail_price: Label
var shop_detail_intro_hint: Label
var shop_selection_overlay: Panel
var shop_minus_button: Button
var shop_plus_button: Button
var shop_product_rows: Dictionary = {}
var cooking_list: VBoxContainer
var recipe_title: Label
var recipe_body: Label
var cook_button: Button
var food_list: VBoxContainer
var food_title: Label
var food_body: Label
var food_use_button: Button
var picnic_body: Label
var picnic_food_list: VBoxContainer
var collection_body: Label
var selected_product := ""
var selected_recipe := ""
var selected_food := ""
var purchase_quantity := 1
var shop_selling := false
var modal_queue: Array[Dictionary] = []
var modal_busy := false
var _show_scheduled := false

func _ready() -> void:
	player = get_parent().get_node_or_null("Background/Player")
	if player == null:
		push_error("VillageEconomyUI 找不到 Background/Player")
		return
	_create_layers()
	_create_hub()
	_create_shop_window()
	_create_cooking_window()
	_create_food_window()
	_create_picnic_window()
	_create_collection_window()
	_connect_runtime_signals()
	_refresh_all()
	call_deferred("_attach_backpack_cooking_button")

func _create_layers() -> void:
	layer = CanvasLayer.new()
	layer.name = "VillageEconomyHUDLayer"
	layer.layer = 27
	add_child(layer)
	modal_layer = CanvasLayer.new()
	modal_layer.name = "VillageEconomyModalLayer"
	modal_layer.layer = 110
	add_child(modal_layer)

func _create_hub() -> void:
	hub = PanelContainer.new()
	hub.position = Vector2(1570, 605)
	hub.size = Vector2(320, 435)
	hub.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff8e9ee"), Color("#a97946"), 22, 2, 10))
	layer.add_child(hub)
	var box := _margin_vbox(hub, 18)
	var title := _label("村莊生活", 24, Color("#59402c"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var shop := _button("🏪  村莊小店")
	shop.pressed.connect(_open_shop)
	box.add_child(shop)
	var cooking := _button("🍳  料理")
	cooking.pressed.connect(_open_cooking)
	box.add_child(cooking)
	food_shortcut_button = _button("🍎  食物")
	food_shortcut_button.name = "FoodButton"
	food_shortcut_button.pressed.connect(_open_food)
	box.add_child(food_shortcut_button)
	var picnic := _button("🧺  野餐區")
	picnic.pressed.connect(_open_picnic)
	box.add_child(picnic)
	var collection := _button("📒  生活收藏")
	collection.pressed.connect(_open_collection)
	box.add_child(collection)

func _create_shop_window() -> void:
	shop_window = _window_root("ShopWindow")
	shop_artwork_root = Control.new()
	shop_artwork_root.name = "ArtworkRoot"
	shop_artwork_root.size = SHOP_ARTWORK_SIZE
	shop_artwork_root.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_window.add_child(shop_artwork_root)
	var artwork := TextureRect.new()
	artwork.name = "ShopArtwork"
	artwork.texture = SHOP_ARTWORK
	artwork.size = SHOP_ARTWORK_SIZE
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_artwork_root.add_child(artwork)
	shop_coin_label = _shop_label("0", 30, Rect2(986, 145, 160, 70), HORIZONTAL_ALIGNMENT_LEFT)
	var close := _shop_hit_area("CloseShop", Rect2(1230, 125, 170, 105), "關閉")
	close.pressed.connect(func() -> void: shop_window.hide())
	shop_buy_tab = _shop_mode_tab("購買", Rect2(1052, 151, 80, 50), false)
	shop_sell_tab = _shop_mode_tab("販賣", Rect2(1140, 151, 80, 50), true)
	_shop_sale_label("可販賣物品", 25, Rect2(122, 231, 430, 42), Color("#f8ece4"), Color("#4b2c20"))
	_shop_sale_label("選擇要販賣的物品", 38, Rect2(794, 298, 555, 61), Color("#f9ede5"), Color("#4b2c20"), HORIZONTAL_ALIGNMENT_LEFT)
	var scroll := ScrollContainer.new()
	scroll.name = "ProductScroll"
	scroll.position = Vector2(62, 290)
	scroll.size = Vector2(603, 712)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	shop_artwork_root.add_child(scroll)
	var scrollbar := scroll.get_v_scroll_bar()
	for style_name: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		scrollbar.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	shop_list = VBoxContainer.new()
	shop_list.name = "ProductList"
	shop_list.custom_minimum_size = Vector2(585, 0)
	shop_list.add_theme_constant_override("separation", 12)
	scroll.add_child(shop_list)
	shop_selection_overlay = Panel.new()
	shop_selection_overlay.name = "SelectionOverlay"
	shop_selection_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_selection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = Color("#dce9bd70")
	selected_style.border_color = Color("#80965c99")
	selected_style.set_border_width_all(2)
	selected_style.set_corner_radius_all(24)
	shop_selection_overlay.add_theme_stylebox_override("panel", selected_style)
	shop_selection_overlay.hide()
	shop_artwork_root.add_child(shop_selection_overlay)
	var showcase := Panel.new()
	showcase.name = "DetailShowcaseBackground"
	showcase.position = Vector2(755, 405)
	showcase.size = Vector2(600, 245)
	showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var showcase_style := StyleBoxFlat.new()
	showcase_style.bg_color = Color("#e7edcf80")
	showcase_style.set_corner_radius_all(30)
	showcase.add_theme_stylebox_override("panel", showcase_style)
	shop_artwork_root.add_child(showcase)
	shop_detail_icon = TextureRect.new()
	shop_detail_icon.name = "DetailIcon"
	shop_detail_icon.position = Vector2(870, 405)
	shop_detail_icon.size = Vector2(370, 225)
	shop_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shop_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_artwork_root.add_child(shop_detail_icon)
	shop_detail_title = _shop_label("選擇今日商品", 39, Rect2(785, 720, 205, 62), HORIZONTAL_ALIGNMENT_RIGHT)
	shop_detail_price = _shop_label("", 31, Rect2(1085, 722, 145, 62), HORIZONTAL_ALIGNMENT_LEFT)
	shop_quantity_label = _shop_label("1", 34, Rect2(958, 836, 160, 76), HORIZONTAL_ALIGNMENT_CENTER)
	shop_minus_button = _shop_hit_area("DecreaseQuantity", Rect2(868, 827, 86, 94), "減少數量")
	shop_minus_button.pressed.connect(func() -> void: _change_quantity(-1))
	shop_plus_button = _shop_hit_area("IncreaseQuantity", Rect2(1110, 827, 91, 94), "增加數量")
	shop_plus_button.pressed.connect(func() -> void: _change_quantity(1))
	shop_buy_button = _shop_hit_area("Purchase", Rect2(720, 925, 645, 105), "購買")
	shop_buy_button.disabled = true
	shop_buy_button.pressed.connect(_confirm_shop_transaction)
	_shop_sale_label("販賣", 42, Rect2(962, 948, 151, 63), Color("#526a4a"), Color("#fffaf0"))
	get_viewport().size_changed.connect(_fit_shop_artwork)
	_fit_shop_artwork()

func _create_cooking_window() -> void:
	cooking_window = _window_root("CookingWindow")
	var card := _card(cooking_window, Vector2(345, 115), Vector2(1230, 840))
	var layout := _margin_vbox(card, 28)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := _label("料理", 34, Color("#5b3f2a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_close_button(cooking_window))
	var subtitle := _label("用背包裡的食材，替 小麥 準備簡單料理。", 20, Color("#665442"))
	layout.add_child(subtitle)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 24)
	layout.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 0)
	columns.add_child(scroll)
	cooking_list = VBoxContainer.new()
	cooking_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cooking_list.add_theme_constant_override("separation", 10)
	scroll.add_child(cooking_list)
	var detail := PanelContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#f5ecd7"), Color("#d1b784"), 18, 1))
	columns.add_child(detail)
	var detail_box := _margin_vbox(detail, 24)
	recipe_title = _label("選擇一道料理", 28, Color("#59402c"))
	detail_box.add_child(recipe_title)
	recipe_body = _label("尚未選擇食譜。", 20, Color("#51483d"))
	recipe_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box.add_child(recipe_body)
	cook_button = _button("製作")
	cook_button.disabled = true
	cook_button.pressed.connect(_cook_selected)
	detail_box.add_child(cook_button)

func _create_picnic_window() -> void:
	picnic_window = _window_root("PicnicWindow")
	var card := _card(picnic_window, Vector2(455, 120), Vector2(1010, 820))
	var layout := _margin_vbox(card, 30)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := _label("野餐區", 34, Color("#435c37"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_close_button(picnic_window))
	picnic_body = _label("小麥 想在這裡做什麼？", 22, Color("#51483d"))
	picnic_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(picnic_body)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	layout.add_child(actions)
	for spec in [["休息一下", "picnic_rest"], ["吃點東西", "picnic_eat"], ["看看周圍", "picnic_relax"]]:
		var button := _button(spec[0])
		button.pressed.connect(_start_picnic_activity.bind(spec[1]))
		actions.add_child(button)
	var picnic_food_heading := _label("可帶去野餐的食物", 23, Color("#435c37"))
	layout.add_child(picnic_food_heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	picnic_food_list = VBoxContainer.new()
	picnic_food_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picnic_food_list.add_theme_constant_override("separation", 8)
	scroll.add_child(picnic_food_list)

func _create_food_window() -> void:
	food_window = _window_root("FoodWindow")
	var card := _card(food_window, Vector2(430, 130), Vector2(1060, 800))
	var layout := _margin_vbox(card, 28)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var heading := _label("食物", 34, Color("#5b3f2a"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	header.add_child(_close_button(food_window))
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 22)
	layout.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 0)
	columns.add_child(scroll)
	food_list = VBoxContainer.new()
	food_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	food_list.add_theme_constant_override("separation", 8)
	scroll.add_child(food_list)
	var detail := PanelContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#f5ecd7"), Color("#d1b784"), 18, 1))
	columns.add_child(detail)
	var detail_box := _margin_vbox(detail, 24)
	food_title = _label("選擇食物", 28, Color("#59402c"))
	detail_box.add_child(food_title)
	food_body = _label("目前收集到的食物都會顯示在這裡。", 20, Color("#51483d"))
	food_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	food_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box.add_child(food_body)
	food_use_button = _button("給 小麥 吃")
	food_use_button.disabled = true
	food_use_button.pressed.connect(_use_selected_food)
	detail_box.add_child(food_use_button)

func _create_collection_window() -> void:
	collection_window = _window_root("LifeCollectionWindow")
	var card := _card(collection_window, Vector2(540, 190), Vector2(840, 660))
	var layout := _margin_vbox(card, 30)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := _label("生活收藏", 32, Color("#5b3f2a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_close_button(collection_window))
	collection_body = _label("", 21, Color("#51483d"))
	collection_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	collection_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(collection_body)

func _build_product_row(product_id: String) -> void:
	var unlocked := shop_selling or _is_product_unlocked(product_id)
	var remaining := _item_amount(product_id) if shop_selling else _daily_remaining(product_id)
	var row := Control.new()
	row.name = "ProductRow_%s" % product_id
	row.custom_minimum_size = Vector2(585, 142)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	shop_list.add_child(row)
	shop_product_rows[product_id] = row
	var card := Panel.new()
	card.name = "CardBackground"
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#fff8e9e8")
	card_style.border_color = Color("#dfa36a")
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(24)
	card_style.shadow_color = Color("#76502a22")
	card_style.shadow_size = 5
	card.add_theme_stylebox_override("panel", card_style)
	row.add_child(card)
	var icon := TextureRect.new()
	icon.name = "ProductIcon"
	icon.position = Vector2(18, 12)
	icon.size = Vector2(108, 112)
	icon.texture = _shop_item_art(product_id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var name_text := str(ITEM_NAMES[product_id]) if unlocked else "？？？"
	var name_label := _row_label(name_text, 30, Rect2(142, 18, 280, 48), HORIZONTAL_ALIGNMENT_LEFT)
	row.add_child(name_label)
	var coin_icon := TextureRect.new()
	coin_icon.name = "CoinIcon"
	coin_icon.texture = _shop_coin_texture()
	coin_icon.material = _shop_coin_material()
	coin_icon.position = Vector2(142, 58)
	coin_icon.size = Vector2(43, 43)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_icon.visible = unlocked
	row.add_child(coin_icon)
	var price_label := _row_label(str(_unit_price(product_id)) if unlocked else "", 27, Rect2(220, 90, 90, 38), HORIZONTAL_ALIGNMENT_LEFT)
	row.add_child(price_label)
	var remaining_text := "好像還沒有進貨。" if not unlocked else ("今日售完" if remaining <= 0 else "剩餘 %d" % remaining)
	if shop_selling:
		remaining_text = "持有 %d" % remaining
	var intro_label := _row_label("介紹", 22, Rect2(430, 20, 105, 38), HORIZONTAL_ALIGNMENT_CENTER)
	intro_label.add_theme_color_override("font_color", Color("#477445"))
	row.add_child(intro_label)
	var remaining_label := _row_label(remaining_text, 23, Rect2(400, 72, 145, 42), HORIZONTAL_ALIGNMENT_CENTER)
	remaining_label.add_theme_color_override("font_color", Color("#765f4d"))
	row.add_child(remaining_label)
	var click := _transparent_button_for_parent(row, "選擇%s" % name_text)
	click.disabled = not unlocked
	click.pressed.connect(_select_product.bind(product_id))
	var info_hit := Button.new()
	info_hit.name = "ProductInfoHitArea"
	info_hit.position = Vector2(420, 12)
	info_hit.size = Vector2(125, 52)
	info_hit.flat = true
	info_hit.focus_mode = Control.FOCUS_NONE
	info_hit.tooltip_text = "查看%s介紹" % name_text
	info_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		info_hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	info_hit.disabled = not unlocked
	info_hit.pressed.connect(_select_product.bind(product_id))
	row.add_child(info_hit)

func _row_label(text: String, font_size: int, rect: Rect2, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#4b2c20"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _transparent_button_for_parent(parent: Control, tooltip: String) -> Button:
	var button := Button.new()
	button.name = "HitArea"
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.tooltip_text = tooltip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(button)
	return button

func _shop_coin_texture() -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = SHOP_ARTWORK
	texture.region = Rect2(922, 132, 76, 76)
	return texture

func _shop_coin_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float hi = (c.r+c.g+c.b)/3.0; float lo = min(c.r,min(c.g,c.b)); float saturation = max(c.r,max(c.g,c.b))-lo; float keep = max(smoothstep(0.10,0.22,saturation), 1.0-smoothstep(0.45,0.78,hi)); c.a *= keep; COLOR = c; }"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _clear_product_detail() -> void:
	shop_detail_icon.texture = null
	shop_detail_title.text = ""
	shop_detail_price.text = ""
	shop_quantity_label.text = "1"
	shop_minus_button.disabled = true
	shop_plus_button.disabled = true
	shop_buy_button.disabled = true

func _maximum_purchase_quantity() -> int:
	if selected_product.is_empty():
		return 0
	var unit := _unit_price(selected_product)
	if unit <= 0:
		return 0
	return mini(3, mini(_daily_remaining(selected_product), _coin_amount() / unit))

func _maximum_shop_quantity() -> int:
	return _item_amount(selected_product) if shop_selling else _maximum_purchase_quantity()

func _shop_item_art(item_id: String) -> Texture2D:
	match item_id:
		"apple": return SHOP_APPLE_ART
		"carrot": return SHOP_CARROT_ART
		_: return null

func _shop_label(text: String, font_size: int, rect: Rect2, alignment: HorizontalAlignment) -> Label:
	var label := _label(text, font_size, Color("#4b2c20"))
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_artwork_root.add_child(label)
	return label

func _shop_hit_area(node_name: String, rect: Rect2, tooltip: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	shop_artwork_root.add_child(button)
	return button

func _shop_mode_tab(title: String, rect: Rect2, selling: bool) -> Button:
	var button := _shop_hit_area(title, rect, title)
	button.text = title
	button.flat = false
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 25)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("#40573e"))
	button.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color("#fff8e9"), Color("#c8a77d"), 14, 2))
	button.add_theme_stylebox_override("hover", UIStyleFactory.panel(Color("#fff1d9"), Color("#c8a77d"), 14, 2))
	button.add_theme_stylebox_override("pressed", UIStyleFactory.panel(Color("#dce9bd"), Color("#80965c"), 14, 2))
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
	button.pressed.connect(_set_shop_selling.bind(selling))
	return button

func _shop_sale_label(title: String, font_size: int, rect: Rect2, background: Color, ink: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var label := _shop_label(title, font_size, rect, alignment)
	label.add_theme_stylebox_override("normal", UIStyleFactory.panel(background, Color.TRANSPARENT, 7, 0))
	label.add_theme_color_override("font_color", ink)
	label.hide()
	shop_sale_labels.append(label)

func _fit_shop_artwork() -> void:
	if shop_artwork_root == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := minf(viewport_size.x / SHOP_ARTWORK_SIZE.x, viewport_size.y / SHOP_ARTWORK_SIZE.y) * SHOP_DISPLAY_SCALE
	shop_artwork_root.scale = Vector2.ONE * factor
	shop_artwork_root.position = (viewport_size - SHOP_ARTWORK_SIZE * factor) * 0.5

func _open_shop() -> void:
	_close_windows()
	shop_window.show()
	_fit_shop_artwork()
	_set_shop_selling(false)

func _set_shop_selling(selling: bool) -> void:
	if shop_selling != selling:
		selected_product = ""
	shop_selling = selling
	shop_buy_tab.set_pressed_no_signal(not selling)
	shop_sell_tab.set_pressed_no_signal(selling)
	shop_buy_button.tooltip_text = "販賣" if selling else "購買"
	for label in shop_sale_labels:
		label.visible = selling
	_refresh_shop()

func _refresh_shop() -> void:
	shop_coin_label.text = str(_coin_amount())
	if shop_selection_overlay.get_parent() != shop_artwork_root:
		shop_selection_overlay.reparent(shop_artwork_root)
	shop_selection_overlay.hide()
	for child in shop_list.get_children():
		shop_list.remove_child(child)
		child.queue_free()
	shop_product_rows.clear()
	var products: Array = ShopManager.SALE_PRICES.keys() if shop_selling else _today_product_ids()
	if products.is_empty():
		selected_product = ""
		var empty := _label("好像還沒有開始營業。", 25, Color("#665442"))
		empty.custom_minimum_size = Vector2(585, 100)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		shop_list.add_child(empty)
		_clear_product_detail()
		return
	for product_id: String in products:
		_build_product_row(product_id)
	if not products.has(selected_product) or (not shop_selling and not _is_product_unlocked(selected_product)):
		selected_product = ""
		for product_id: String in products:
			if shop_selling or _is_product_unlocked(product_id):
				selected_product = product_id
				break
	if selected_product.is_empty():
		_clear_product_detail()
	else:
		_select_product(selected_product)

func _select_product(product_id: String) -> void:
	selected_product = product_id
	purchase_quantity = 1
	var row := shop_product_rows.get(product_id) as Control
	if row != null:
		shop_selection_overlay.reparent(row)
		row.move_child(shop_selection_overlay, 0)
		shop_selection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shop_selection_overlay.show()
	_update_product_detail()

func _change_quantity(delta: int) -> void:
	var maximum := _maximum_shop_quantity()
	if maximum < 1:
		purchase_quantity = 1
	else:
		purchase_quantity = clampi(purchase_quantity + delta, 1, maximum)
	_update_product_detail()

func _update_product_detail() -> void:
	if selected_product.is_empty():
		return
	var unit := _unit_price(selected_product)
	var maximum := _maximum_shop_quantity()
	if maximum > 0:
		purchase_quantity = mini(purchase_quantity, maximum)
	else:
		purchase_quantity = 1
	shop_detail_title.text = str(ITEM_NAMES[selected_product])
	shop_detail_icon.texture = _shop_item_art(selected_product)
	shop_detail_price.text = str(unit)
	shop_quantity_label.text = "0" if shop_selling and maximum == 0 else str(purchase_quantity)
	shop_minus_button.disabled = purchase_quantity <= 1 or maximum < 1
	shop_plus_button.disabled = maximum < 1 or purchase_quantity >= maximum
	shop_buy_button.disabled = maximum < 1 or purchase_quantity > maximum

func _confirm_shop_transaction() -> void:
	if selected_product.is_empty() or shop_buy_button.disabled:
		return
	var item_name := str(ITEM_NAMES[selected_product])
	var total := _unit_price(selected_product) * purchase_quantity
	if shop_selling:
		_enqueue_modal("確認販賣", "要販賣：\n\n%s ×%d\n\n可獲得：\n🪙 %d" % [item_name, purchase_quantity, total], 55, _sell_selected.bind(selected_product, purchase_quantity))
	else:
		_enqueue_modal("確認購買", "要購買：\n\n%s ×%d\n\n總共需要：\n🪙 %d" % [item_name, purchase_quantity, total], 55, _purchase_selected.bind(selected_product, purchase_quantity))

func _sell_selected(item_id: String, quantity: int) -> void:
	var manager := _manager("shop_manager") as ShopManager
	if manager == null or not manager.sell(item_id, quantity):
		_enqueue_modal("無法販賣", "背包裡沒有足夠的物品可販賣。", 80)
		_refresh_shop()
		return
	var coins := int(ShopManager.SALE_PRICES[item_id]) * quantity
	_enqueue_modal("賣出了！", "%s ×%d\n\n獲得 %d 金幣" % [ITEM_NAMES[item_id], quantity, coins], 65)
	_refresh_shop()

func _purchase_selected(product_id: String, quantity: int) -> void:
	var manager := _manager("shop_manager")
	if manager == null or not manager.has_method("purchase"):
		_enqueue_modal("商店尚未開放", "目前無法完成交易，請稍後再試。", 80)
		return
	var coin_before := _coin_amount()
	var result: Variant = manager.call("purchase", product_id, quantity)
	if not _result_success(result):
		_enqueue_modal("沒有買到", FAILURE_TEXT.get(_result_reason(result), "現在沒有辦法購買。"), 80)
		return
	var product_name: String = str(ITEM_NAMES[product_id])
	_enqueue_modal("買到了！", "%s ×%d\n\n🪙 %d → %d" % [product_name, quantity, coin_before, _coin_amount()], 65)
	_refresh_shop()

func _open_cooking() -> void:
	_close_windows()
	cooking_window.show()
	_refresh_cooking()

func _refresh_cooking() -> void:
	_clear(cooking_list)
	for recipe_id in RECIPE_ORDER:
		var unlocked := _is_recipe_unlocked(recipe_id)
		var data: Dictionary = RECIPE_DATA[recipe_id]
		var text := "？？？\n還沒有想到這道料理。" if not unlocked else str(data.name)
		var button := _button(text)
		button.custom_minimum_size = Vector2(450, 68)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not unlocked
		button.pressed.connect(_select_recipe.bind(recipe_id))
		cooking_list.add_child(button)

func _select_recipe(recipe_id: String) -> void:
	selected_recipe = recipe_id
	var data: Dictionary = RECIPE_DATA[recipe_id]
	var lines: Array[String] = ["需要：", ""]
	for item_id: String in data.ingredients:
		lines.append("%s　%d / %d" % [ITEM_NAMES.get(item_id, item_id), _item_amount(item_id), int(data.ingredients[item_id])])
	lines.append("")
	lines.append("完成後：")
	lines.append("%s ×1" % ITEM_NAMES.get(data.result, data.result))
	recipe_title.text = str(data.name)
	recipe_body.text = "\n".join(lines)
	cook_button.disabled = false

func _cook_selected() -> void:
	if selected_recipe.is_empty():
		return
	var manager := _manager("cooking_manager")
	if manager == null or not manager.has_method("cook"):
		_enqueue_modal("料理尚未開放", "目前無法製作料理，請稍後再試。", 80)
		return
	if manager.has_method("can_cook"):
		var check: Variant = manager.call("can_cook", selected_recipe)
		if not _result_success(check):
			_enqueue_modal("還不能製作", FAILURE_TEXT.get(_result_reason(check), "材料好像不太夠。"), 80)
			return
	var result: Variant = manager.call("cook", selected_recipe)
	if not _result_success(result):
		_enqueue_modal("沒有完成", FAILURE_TEXT.get(_result_reason(result), "材料好像不太夠。"), 80)
		return
	var recipe: Dictionary = RECIPE_DATA[selected_recipe]
	var first := bool(_value(result, "is_first_cook", _value(result, "is_first_discovery", false)))
	var body := "%s ×1" % ITEM_NAMES.get(recipe.result, recipe.result)
	if first:
		body += "\n\n發現新料理！"
	_enqueue_modal("做好了！", body, 70)
	_refresh_cooking()

func _open_picnic() -> void:
	_close_windows()
	picnic_window.show()
	_refresh_picnic_foods()

func _open_food() -> void:
	_close_windows()
	food_window.show()
	_refresh_foods()

func open_food_from_hotspot() -> bool:
	if food_window == null:
		return false
	_open_food()
	return food_window.visible

func hide_food_shortcut() -> void:
	if food_shortcut_button != null:
		food_shortcut_button.hide()

func _refresh_foods() -> void:
	_clear(food_list)
	for food_id in FOOD_IDS:
		var amount := _item_amount(food_id)
		var button := _button("%s　×%d" % [ITEM_NAMES.get(food_id, food_id), amount])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = amount <= 0
		button.pressed.connect(_select_food.bind(food_id))
		food_list.add_child(button)

func _select_food(food_id: String) -> void:
	selected_food = food_id
	food_title.text = str(ITEM_NAMES.get(food_id, food_id))
	food_body.text = "持有：%d\n\n效果：\n%s" % [_item_amount(food_id), FOOD_EFFECTS.get(food_id, "由 FoodManager 提供效果")]
	food_use_button.disabled = _item_amount(food_id) <= 0

func _use_selected_food() -> void:
	if selected_food.is_empty():
		return
	var manager := _manager("food_manager")
	var result: Variant
	if manager != null and manager.has_method("use_food"):
		result = manager.call("use_food", selected_food)
	elif selected_food == "carrot" and player.has_method("eat_carrot"):
		result = player.call("eat_carrot")
	else:
		_enqueue_modal("現在無法食用", "這項食物目前尚不能使用。", 80)
		return
	if result == null or not _result_success(result):
		_enqueue_modal("現在不能吃", FAILURE_TEXT.get(_result_reason(result), "現在使用這份食物不會產生效果。"), 80)
		return
	var lines: Array[String] = ["小麥 吃了%s。" % ITEM_NAMES.get(selected_food, selected_food)]
	for stat_id in ["hunger", "energy", "mood"]:
		var before_value: Variant = _value(result, "%s_before" % stat_id, null)
		var after_value: Variant = _value(result, "%s_after" % stat_id, null)
		if before_value != null and after_value != null and int(before_value) != int(after_value):
			lines.append("\n%s\n%d → %d" % [_stat_name(stat_id), int(before_value), int(after_value)])
	_enqueue_modal("享用食物", "\n".join(lines), 65)
	_refresh_foods()

func _refresh_picnic_foods() -> void:
	_clear(picnic_food_list)
	for food_id in FOOD_IDS:
		var amount := _item_amount(food_id)
		var button := _button("%s　×%d" % [ITEM_NAMES.get(food_id, food_id), amount])
		button.disabled = amount <= 0
		button.pressed.connect(_picnic_eat.bind(food_id))
		picnic_food_list.add_child(button)

func _start_picnic_activity(activity_id: String) -> void:
	if activity_id == "picnic_eat":
		picnic_body.text = "請從下方選擇 小麥 想吃的食物。"
		return
	_run_picnic(activity_id, "")

func _picnic_eat(food_id: String) -> void:
	_run_picnic("picnic_eat", food_id)

func _run_picnic(activity_id: String, food_id: String) -> void:
	var manager := _manager("life_location_manager")
	if manager == null:
		_enqueue_modal("野餐活動尚未開放", "目前無法開始這項野餐活動。", 80)
		return
	var result: Variant
	if manager.has_method("perform_activity"):
		result = manager.call("perform_activity", "picnic_area", activity_id, food_id)
	elif manager.has_method("start_activity"):
		result = manager.call("start_activity", "picnic_area", activity_id, food_id)
	else:
		_enqueue_modal("尚未接入", "LifeLocationManager 尚未提供活動 API。", 80)
		return
	if not _result_success(result):
		_enqueue_modal("現在不能進行", FAILURE_TEXT.get(_result_reason(result), "小麥 現在不適合進行這個活動。"), 80)
		return
	var story := str(_value(result, "story", _value(result, "description", "小麥 在野餐區度過了一段悠閒時光。")))
	var changes: Dictionary = _value(result, "stat_changes", {}) as Dictionary
	for stat_id: String in changes:
		story += "\n%s %s" % [_stat_name(stat_id), _signed(int(changes[stat_id]))]
	_enqueue_modal("野餐時光", story, 65)
	_refresh_picnic_foods()

func _open_collection() -> void:
	_close_windows()
	collection_window.show()
	_refresh_collection()

func _refresh_collection() -> void:
	var lines: Array[String] = ["商店發現", ""]
	var discovered := 0
	for product_id in PRODUCT_ORDER:
		var found := _item_amount(product_id) > 0 or _is_product_discovered(product_id)
		if found:
			discovered += 1
		lines.append("%s　　%s" % [PRODUCT_DATA[product_id].name if found else "？？？", "已發現" if found else "未發現"])
	lines.append("")
	lines.append("購買次數：%d" % _stat("purchase_count"))
	lines.append("累積花費：%d" % _stat("total_spent"))
	lines.append("發現商品：%d / %d" % [discovered, PRODUCT_ORDER.size()])
	lines.append("")
	lines.append("料理發現")
	for recipe_id in RECIPE_ORDER:
		var found := _is_recipe_discovered(recipe_id)
		lines.append("%s　　%s" % [RECIPE_DATA[recipe_id].name if found else "？？？", "已發現" if found else "未發現"])
	collection_body.text = "\n".join(lines)

func _connect_runtime_signals() -> void:
	_connect_if_present(_manager("shop_manager"), "purchase_completed", func(result: Variant) -> void: _on_purchase_signal(result))
	_connect_if_present(_manager("daily_shop_manager"), "daily_shop_refreshed", func(_day_key: String, _offers: Array[DailyShopOfferData]) -> void: _enqueue_modal("今日小店", "今天的小店換了一些東西。", 45))
	_connect_if_present(_manager("shop_manager"), "product_unlocked", func(_product: Variant) -> void: _enqueue_modal("小店的新東西", "小店好像進了新的東西。", 70))
	_connect_if_present(_manager("cooking_manager"), "cooking_completed", func(_result: Variant) -> void: _refresh_all())
	_connect_if_present(_manager("cooking_manager"), "recipe_discovered", func(recipe: Variant) -> void: _enqueue_modal("第一次做出了！", str(_value(recipe, "display_name", "發現新料理！")), 75))
	_connect_if_present(_manager("life_location_manager"), "life_location_activity_completed", func(_result: Variant) -> void: _refresh_all())
	var life := _manager("life_event_manager")
	_connect_if_present(life, "life_event_triggered", func(event: Variant) -> void: _show_week6_event(event))

func _on_purchase_signal(_result: Variant) -> void:
	_refresh_all()

func _show_week6_event(event: Variant) -> void:
	var event_id := str(_value(event, "event_id", ""))
	var titles := {
		"shop_first_purchase_001": "第一次在村莊小店買東西", "shop_regular_customer_001": "最近常常來小店",
		"shop_big_spender_001": "村莊裡的生活消費", "shop_daily_browser_001": "每天都想看看今天賣什麼",
		"shop_all_foods_discovered_001": "小店的食物都認識了", "cooking_first_dish_001": "第一次做飯",
		"cooking_variety_001": "最近好像很會準備吃的了", "picnic_first_visit_001": "第一次來到野餐區",
		"picnic_slow_day_001": "今天什麼都沒有趕", "village_daily_life_001": "日子好像真的過起來了"
	}
	if titles.has(event_id):
		_enqueue_modal(str(titles[event_id]), "小麥 的村莊生活又多了一段值得記住的日常。", 90)

func _refresh_all() -> void:
	if shop_window != null and shop_window.visible:
		_refresh_shop()
	if cooking_window != null and cooking_window.visible:
		_refresh_cooking()
	if picnic_window != null and picnic_window.visible:
		_refresh_picnic_foods()
	if food_window != null and food_window.visible:
		_refresh_foods()
	if collection_window != null and collection_window.visible:
		_refresh_collection()

func _attach_backpack_cooking_button() -> void:
	var life_ui := get_parent().get_node_or_null("RabbitLifeUI")
	if life_ui == null:
		return
	var root: Variant = life_ui.get("inventory_window")
	if not (root is Control):
		return
	if root.get_node_or_null("CookingShortcut") != null:
		return
	var shortcut := _button("🍳  料理")
	shortcut.name = "CookingShortcut"
	shortcut.position = Vector2(1225, 175)
	shortcut.size = Vector2(150, 48)
	shortcut.pressed.connect(_open_cooking)
	root.add_child(shortcut)

func _manager(property_name: String) -> Node:
	if player == null:
		return null
	for property: Dictionary in player.get_property_list():
		if str(property.get("name", "")) == property_name:
			return player.get(property_name) as Node
	return null

func _coin_amount() -> int:
	return int(player.call("get_coin_amount")) if player.has_method("get_coin_amount") else 0

func _item_amount(item_id: String) -> int:
	return int(player.call("get_item_amount", item_id)) if player.has_method("get_item_amount") else 0

func _is_product_unlocked(product_id: String) -> bool:
	var manager := _manager("shop_manager")
	return bool(manager.call("is_product_unlocked", product_id)) if manager != null and manager.has_method("is_product_unlocked") else bool(PREVIEW_PRODUCT_UNLOCKS.get(product_id, false))

func _daily_remaining(product_id: String) -> int:
	var manager := _manager("shop_manager")
	return int(manager.call("get_daily_remaining", product_id)) if manager != null and manager.has_method("get_daily_remaining") else int(PRODUCT_DATA[product_id].stock)

func _unit_price(product_id: String) -> int:
	if shop_selling:
		return int(ShopManager.SALE_PRICES.get(product_id, 0))
	var manager := _manager("shop_manager")
	return int(manager.call("get_purchase_price", product_id, 1)) if manager != null and manager.has_method("get_purchase_price") else int(PRODUCT_DATA[product_id].price)

func _today_product_ids() -> Array[String]:
	var result: Array[String] = []
	var manager := _manager("daily_shop_manager")
	if manager != null and manager.has_method("get_daily_offers"):
		var offers: Variant = manager.call("get_daily_offers")
		if offers is Array:
			for offer: Variant in offers:
				var product_id := str(_value(offer, "product_id", _value(offer, "item_id", "")))
				if PRODUCT_DATA.has(product_id) and not result.has(product_id):
					result.append(product_id)
		return result
	result.assign(PRODUCT_ORDER)
	return result

func _is_product_discovered(product_id: String) -> bool:
	var manager := _manager("shop_manager")
	return bool(manager.call("is_product_discovered", product_id)) if manager != null and manager.has_method("is_product_discovered") else _item_amount(product_id) > 0

func _is_recipe_unlocked(recipe_id: String) -> bool:
	var manager := _manager("cooking_manager")
	if manager != null and manager.has_method("get_recipe"):
		var recipe: Variant = manager.call("get_recipe", recipe_id)
		return bool(_value(recipe, "is_unlocked", _value(recipe, "unlocked", false)))
	return bool(PREVIEW_RECIPE_UNLOCKS.get(recipe_id, false))

func _is_recipe_discovered(recipe_id: String) -> bool:
	var manager := _manager("cooking_manager")
	return bool(manager.call("is_recipe_discovered", recipe_id)) if manager != null and manager.has_method("is_recipe_discovered") else false

func _stat(stat_id: String) -> int:
	var manager := _manager("shop_manager")
	if manager != null:
		var method := "get_%s" % stat_id
		if manager.has_method(method):
			return int(manager.call(method))
	return 0

func _result_success(result: Variant) -> bool:
	return bool(_value(result, "success", _value(result, "ok", result != null)))

func _result_reason(result: Variant) -> String:
	return str(_value(result, "reason", ""))

func _value(source: Variant, key: String, fallback: Variant = null) -> Variant:
	if source is Dictionary:
		return source.get(key, fallback)
	if source is Object:
		for property: Dictionary in source.get_property_list():
			if str(property.get("name", "")) == key:
				return source.get(key)
	return fallback

func _connect_if_present(manager: Node, signal_name: String, callback: Callable) -> void:
	if manager != null and manager.has_signal(signal_name) and not manager.is_connected(signal_name, callback):
		manager.connect(signal_name, callback)

func _stat_name(stat_id: String) -> String:
	return {"hunger": "飢餓", "energy": "體力", "mood": "心情", "intimacy": "親密度"}.get(stat_id, stat_id)

func _signed(value: int) -> String:
	return "+%d" % value if value >= 0 else str(value)

func _enqueue_modal(title: String, body: String, priority := 50, action: Callable = Callable()) -> void:
	modal_queue.append({"title": title, "body": body, "priority": priority, "action": action})
	modal_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.priority) > int(b.priority))
	if not _show_scheduled:
		_show_scheduled = true
		call_deferred("_show_next_modal")

func _show_next_modal() -> void:
	_show_scheduled = false
	if modal_busy or modal_queue.is_empty():
		return
	if _has_external_modal():
		get_tree().create_timer(0.2).timeout.connect(_show_next_modal, CONNECT_ONE_SHOT)
		return
	modal_busy = true
	var data := modal_queue.pop_front() as Dictionary
	UIModalPresenter.show_actions(modal_layer, str(data.title), str(data.body), "確認", func() -> void:
		var action: Callable = data.action
		if action.is_valid():
			action.call()
		modal_busy = false
		call_deferred("_show_next_modal")
	, "取消" if (data.action as Callable).is_valid() else "", func() -> void:
		modal_busy = false
		call_deferred("_show_next_modal")
	)

func _has_external_modal() -> bool:
	return UIComponentFactory.has_external_modal(self, modal_layer)

func _close_windows() -> void:
	for window in [shop_window, cooking_window, food_window, picnic_window, collection_window]:
		window.hide()

func _clear(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()

func _window_root(node_name: String) -> Control:
	return UIComponentFactory.window_root(modal_layer, node_name, 0.5)

func _card(parent: Control, position: Vector2, size: Vector2) -> PanelContainer:
	return UIComponentFactory.card(parent, position, size)

func _margin_vbox(parent: Control, margin_size: int) -> VBoxContainer:
	return UIComponentFactory.margin_vbox(parent, margin_size, 14)

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 48)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", UIStyleFactory.button(Color("#fffaf0"), 13, 10))
	button.add_theme_stylebox_override("hover", UIStyleFactory.button(Color("#efdcb6"), 13, 10))
	button.add_theme_stylebox_override("disabled", UIStyleFactory.button(Color("#ded7c7"), 13, 10))
	button.add_theme_color_override("font_color", Color("#40573e"))
	button.add_theme_color_override("font_disabled_color", Color("#81796e"))
	return button

func _close_button(window: Control) -> Button:
	var button := _button("關閉")
	button.custom_minimum_size = Vector2(100, 46)
	button.pressed.connect(func() -> void: window.hide())
	return button

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
