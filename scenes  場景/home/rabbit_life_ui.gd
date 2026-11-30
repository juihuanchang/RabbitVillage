extends Node

const WAREHOUSE_ART := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/inventory_warehouse.png")
const WAREHOUSE_SIZE := Vector2(1536, 1024)
const WAREHOUSE_DISPLAY_SCALE := 0.9
const WAREHOUSE_ICON_ATLAS := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/warehouse_item_icons.png")
const WAREHOUSE_ICON_REGIONS := {
	"leaf": Rect2(143, 103, 270, 366),
	"twig": Rect2(590, 105, 312, 342),
	"small_stone": Rect2(1058, 130, 390, 316),
	"driftwood": Rect2(68, 601, 386, 312),
	"small_rice_ball": Rect2(577, 608, 368, 318),
	"berry_juice": Rect2(1135, 558, 260, 393),
}
const WAREHOUSE_EXISTING_ICONS := {
	"apple": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/shop_apple.png"),
	"carrot": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_carrot.png"),
	"lettuce": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_lettuce.png"),
	"tomato": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_tomato.png"),
	"mushroom": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_mushroom.png"),
	"strawberry": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_strawberry.png"),
}
const WAREHOUSE_TAB_NAMES := {"food": "食物", "material": "素材", "memory": "紀念品"}

const OWNED_FOODS := ["carrot", "apple", "berry_juice"]
const ITEM_ORDER := ["small_rice_ball", "carrot", "apple", "berry_juice", "leaf", "twig", "small_stone", "driftwood", "lettuce", "tomato", "mushroom", "strawberry"]
const ITEM_NAMES := {
	"small_rice_ball": "小飯糰", "carrot": "胡蘿蔔", "apple": "蘋果", "berry_juice": "莓果汁",
	"leaf": "葉子", "twig": "小樹枝",
	"small_stone": "小石頭", "driftwood": "漂流木",
	"lettuce": "生菜", "tomato": "番茄", "mushroom": "蘑菇", "strawberry": "草莓"
}
const ITEM_CATEGORY := {
	"small_rice_ball": "food", "carrot": "food", "apple": "food", "berry_juice": "food",
	"leaf": "material", "twig": "material",
	"small_stone": "material", "driftwood": "material",
	"lettuce": "material", "tomato": "material", "mushroom": "material", "strawberry": "material"
}
const ITEM_DESCRIPTIONS := {
	"small_rice_ball": "方便攜帶的小份飯糰。", "carrot": "村莊農田收成的新鮮胡蘿蔔。",
	"apple": "村莊小店販售的蘋果。", "berry_juice": "用酸甜莓果調成的果汁。",
	"leaf": "小麥 從森林帶回來的一片葉子。",
	"twig": "小麥 從森林帶回來的小樹枝。",
	"small_stone": "小麥 探索森林時發現的圓潤小石頭。",
	"driftwood": "小麥 在湖畔撿到、被水磨得光滑的漂流木。",
	"lettuce": "小菜園收成的生菜。", "tomato": "小菜園收成的番茄。",
	"mushroom": "小菜園收成的蘑菇。", "strawberry": "小菜園收成的草莓。"
}
const SOURCE_NAMES := {
	"forest_walk": "森林散步", "forest_explore": "森林探索", "fishing": "湖畔釣魚",
	"farm_harvest": "農田收成", "activity_reward": "活動獎勵", "shop_purchase": "村莊小店購買"
}
const TENDENCY_NAMES := {"none": "尚未形成", "faint": "微弱", "clear": "明顯", "strong": "強烈"}
const LIFE_TITLES := {
	"life_leaf_collection_001": "收集在生活裡的葉子",
	"life_twig_collection_001": "小樹枝堆成的角落",
	"life_stone_collection_001": "口袋裡的小石頭",
	"life_driftwood_collection_001": "湖畔帶回來的漂流木",
	"village_life_expands_001": "村莊的生活變豐富了"
}
const LIFE_BODIES := {
	"life_leaf_collection_001": "小麥 把一路帶回來的葉子排在窗邊。\n每一片，都像一段森林裡的小小日常。",
	"life_twig_collection_001": "小樹枝慢慢累積成了一個溫暖的小角落。\n小麥 好像已經想好要怎麼珍惜它們了。",
	"life_stone_collection_001": "小麥 把小石頭一顆顆放好。\n那些不起眼的發現，也成了生活的一部分。",
	"life_driftwood_collection_001": "漂流木留下了湖水的痕跡。\n小麥 每次看見它們，都會想起安靜的水面。",
	"village_life_expands_001": "餵食、收集與外出的回憶，讓 小麥 的村莊有了更多生活的氣息。"
}

var player: RabbitCharacter
var hud_layer: CanvasLayer
var modal_layer: CanvasLayer
var toolbar: PanelContainer
var backpack_button: Button
var coin_label: Label
var needs_label: Label
var inventory_window: Control
var inventory_title: Label
var inventory_title_patch: TextureRect
var inventory_scroll: ScrollContainer
var inventory_icons := WAREHOUSE_EXISTING_ICONS.duplicate()
var inventory_list: VBoxContainer
var detail_title: Label
var detail_body: Label
var detail_icon: TextureRect
var detail_title_decoration: ColorRect
var detail_amount: Label
var detail_description: Label
var detail_first: Label
var detail_total: Label
var feed_button: Button
var inventory_tabs: Dictionary = {}
var food_only_artwork: Control
var food_only := false
var inventory_item_buttons: Dictionary = {}
var inventory_item_selection_overlays: Dictionary = {}
var inventory_artwork_root: Control
var category_selection_overlay: Panel
var item_selection_overlay: Panel
var inventory_slot_ids: Array[String] = []
var sprout_mark: Sprite2D
var tendency_window: Control
var tendency_body: Label
var album_window: Control
var album_list: VBoxContainer
var selected_item_id := ""
var _pending_rewards: Dictionary = {}
var modal_queue: Array[Dictionary] = []
var modal_busy := false
var _modal_show_scheduled := false
var _seen_pending_growth := ""
var _seen_pending_life := ""

func _ready() -> void:
	player = get_parent().get_node_or_null("Background/Player") as RabbitCharacter
	if player == null:
		push_error("RabbitLifeUI 找不到 Background/Player")
		return
	_create_layers()
	_create_toolbar()
	_create_growth_mark_visual()
	_create_inventory_window()
	_create_tendency_window()
	_create_album_window()
	_connect_signals()
	_refresh_all()
	call_deferred("_check_pending_events")

func _create_layers() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "RabbitLifeHUDLayer"
	hud_layer.layer = 25
	add_child(hud_layer)
	modal_layer = CanvasLayer.new()
	modal_layer.name = "RabbitLifeModalLayer"
	modal_layer.layer = 90
	add_child(modal_layer)

func _create_toolbar() -> void:
	toolbar = PanelContainer.new()
	toolbar.position = Vector2(610, 34)
	toolbar.size = Vector2(760, 66)
	toolbar.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff8e9ee"), Color("#b89559"), 20, 2, 8))
	hud_layer.add_child(toolbar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	toolbar.add_child(row)
	backpack_button = _button("🎒 背包")
	backpack_button.name = "BackpackButton"
	backpack_button.pressed.connect(_open_inventory)
	row.add_child(backpack_button)
	var tendency_button := _button("🌿 生活傾向")
	tendency_button.pressed.connect(_open_tendency)
	row.add_child(tendency_button)
	var album_button := _button("📖 成長相簿")
	album_button.pressed.connect(_open_album)
	row.add_child(album_button)
	var resume_button := _button("小麥的生活履歷")
	resume_button.pressed.connect(_open_life_resume)
	row.add_child(resume_button)
	coin_label = Label.new()
	coin_label.custom_minimum_size = Vector2(120, 44)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_label.add_theme_font_size_override("font_size", 21)
	coin_label.add_theme_color_override("font_color", Color("#72542f"))
	row.add_child(coin_label)
	needs_label = Label.new()
	needs_label.position = Vector2(650, 105)
	needs_label.size = Vector2(680, 36)
	needs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	needs_label.add_theme_font_size_override("font_size", 18)
	needs_label.add_theme_color_override("font_color", Color("#40573e"))
	hud_layer.add_child(needs_label)

func _create_growth_mark_visual() -> void:
	sprout_mark = Sprite2D.new()
	sprout_mark.name = "SproutMarkSprite"
	sprout_mark.position = Vector2(22, -106)
	sprout_mark.scale = Vector2(0.055, 0.055)
	sprout_mark.z_index = 3
	var texture_path := "res://assets 美術、音效等素材(不放程式)/characters/sprout_mark.png"
	if ResourceLoader.exists(texture_path):
		sprout_mark.texture = load(texture_path) as Texture2D
	else:
		var placeholder := Polygon2D.new()
		placeholder.name = "SproutPlaceholder"
		placeholder.polygon = PackedVector2Array([Vector2(-90, 20), Vector2(-25, -80), Vector2(0, 15), Vector2(35, -95), Vector2(95, 15), Vector2(0, 80)])
		placeholder.color = Color("#72a957")
		sprout_mark.add_child(placeholder)
	player.add_child(sprout_mark)
	_refresh_growth_appearance()

func _refresh_growth_appearance() -> void:
	if sprout_mark == null or player == null:
		return
	var has_sprout := player.has_growth_mark("sprout_mark")
	sprout_mark.visible = has_sprout and player.visible
	var leaf := player.get_node_or_null("LeafMarkSprite") as CanvasItem
	if leaf != null and has_sprout:
		leaf.hide()

func _create_inventory_window() -> void:
	inventory_window = _window_root("InventoryWindow")
	inventory_artwork_root = Control.new()
	inventory_artwork_root.name = "ArtworkRoot"
	inventory_artwork_root.size = WAREHOUSE_SIZE
	inventory_artwork_root.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_window.add_child(inventory_artwork_root)
	var artwork := TextureRect.new()
	artwork.name = "WarehouseArtwork"
	artwork.texture = WAREHOUSE_ART
	artwork.size = WAREHOUSE_SIZE
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_artwork_root.add_child(artwork)
	# The clean artwork keeps all category tabs unselected. A single dynamic
	# overlay below is therefore sufficient for every category.
	category_selection_overlay = _add_warehouse_panel(Rect2(68, 211, 202, 81), Color("#dce8bd66"), Color("#829663"), 24, 2)
	item_selection_overlay = null
	for spec in [["food", Rect2(68, 211, 202, 81)], ["material", Rect2(278, 211, 202, 81)], ["memory", Rect2(489, 211, 205, 81)]]:
		var tab := _transparent_button(spec[1], "切換到%s" % WAREHOUSE_TAB_NAMES[spec[0]])
		tab.name = "%sTab" % str(spec[0]).capitalize()
		tab.pressed.connect(_show_category.bind(spec[0]))
		inventory_tabs[spec[0]] = tab
	food_only_artwork = Control.new()
	food_only_artwork.name = "FoodOnlyArtwork"
	food_only_artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_artwork_root.add_child(food_only_artwork)
	_add_warehouse_art_patch(Rect2(275, 208, 425, 86), Vector2(275, 323), food_only_artwork)
	food_only_artwork.hide()
	var close := _transparent_button(Rect2(1252, 95, 220, 82), "關閉")
	close.name = "CloseWarehouse"
	close.pressed.connect(inventory_window.hide)
	inventory_title_patch = _add_warehouse_art_patch(Rect2(195, 94, 308, 71), Vector2(565, 94), inventory_artwork_root)
	inventory_title = _title("")
	inventory_title.position = Vector2(199, 94)
	inventory_title.size = Vector2(360, 71)
	inventory_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inventory_title.add_theme_font_size_override("font_size", 51)
	inventory_title.add_theme_color_override("font_color", Color("#593418"))
	inventory_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_artwork_root.add_child(inventory_title)
	inventory_scroll = ScrollContainer.new()
	inventory_scroll.name = "InventoryScroll"
	inventory_scroll.position = Vector2(68, 309)
	inventory_scroll.size = Vector2(627, 468)
	inventory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	inventory_artwork_root.add_child(inventory_scroll)
	var inventory_scrollbar := inventory_scroll.get_v_scroll_bar()
	inventory_scrollbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		inventory_scrollbar.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	inventory_list = VBoxContainer.new()
	inventory_list.custom_minimum_size = Vector2(627, 0)
	inventory_list.add_theme_constant_override("separation", 11)
	inventory_scroll.add_child(inventory_list)
	detail_icon = TextureRect.new()
	detail_icon.name = "DetailIcon"
	detail_icon.position = Vector2(772, 324)
	detail_icon.size = Vector2(218, 194)
	detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inventory_artwork_root.add_child(detail_icon)
	detail_title = _title("選擇一件物品")
	detail_title.position = Vector2(955, 309)
	detail_title.size = Vector2(350, 78)
	detail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_title.add_theme_font_size_override("font_size", 42)
	inventory_artwork_root.add_child(detail_title)
	detail_title_decoration = ColorRect.new()
	detail_title_decoration.name = "DetailTitleDecoration"
	detail_title_decoration.position = Vector2(995, 416)
	detail_title_decoration.size = Vector2(178, 6)
	detail_title_decoration.color = Color("#9caf69")
	detail_title_decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_title_decoration.hide() # The clean PNG already contains this hand-drawn decoration.
	inventory_artwork_root.add_child(detail_title_decoration)
	detail_amount = _inventory_detail_label("", 26)
	detail_amount.position = Vector2(1021, 432)
	detail_amount.size = Vector2(220, 62)
	detail_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inventory_artwork_root.add_child(detail_amount)
	detail_description = _inventory_detail_label("", 27)
	detail_description.position = Vector2(770, 549)
	detail_description.size = Vector2(610, 87)
	detail_description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inventory_artwork_root.add_child(detail_description)
	detail_first = _inventory_detail_label("", 24)
	detail_first.position = Vector2(791, 680)
	detail_first.size = Vector2(560, 88)
	inventory_artwork_root.add_child(detail_first)
	detail_total = _inventory_detail_label("", 24)
	detail_total.position = Vector2(791, 808)
	detail_total.size = Vector2(535, 54)
	inventory_artwork_root.add_child(detail_total)
	detail_body = detail_description
	feed_button = _button("餵小麥吃小飯糰")
	feed_button.position = Vector2(1010, 870)
	feed_button.size = Vector2(330, 60)
	feed_button.hide()
	feed_button.pressed.connect(_confirm_feed)
	inventory_artwork_root.add_child(feed_button)
	_load_warehouse_item_icons()
	get_viewport().size_changed.connect(_fit_inventory_artwork)
	_fit_inventory_artwork()

func _create_tendency_window() -> void:
	tendency_window = _window_root("TendencyWindow")
	var card := _card(tendency_window, Vector2(615, 245), Vector2(690, 470))
	var layout := _margin_vbox(card, 32)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var heading := _title("目前生活傾向")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := _button("關閉")
	close.pressed.connect(func() -> void: tendency_window.hide())
	header.add_child(close)
	var intro := Label.new()
	intro.text = "小麥 的日常正在悄悄長出不同的方向。"
	intro.add_theme_font_size_override("font_size", 20)
	intro.add_theme_color_override("font_color", Color("#5b4a38"))
	layout.add_child(intro)
	tendency_body = Label.new()
	tendency_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tendency_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tendency_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tendency_body.add_theme_font_size_override("font_size", 30)
	tendency_body.add_theme_color_override("font_color", Color("#456345"))
	layout.add_child(tendency_body)

func _create_album_window() -> void:
	album_window = _window_root("AlbumWindow")
	var card := _card(album_window, Vector2(455, 135), Vector2(1010, 770))
	var layout := _margin_vbox(card, 28)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var heading := _title("成長相簿")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := _button("關閉")
	close.pressed.connect(func() -> void: album_window.hide())
	header.add_child(close)
	var hint := Label.new()
	hint.text = "特殊成長回憶會收藏在這裡；一般素材仍留在背包。"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("#5b4a38"))
	layout.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	album_list = VBoxContainer.new()
	album_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	album_list.add_theme_constant_override("separation", 12)
	scroll.add_child(album_list)

func _connect_signals() -> void:
	player.rabbit_status_changed.connect(func(_rabbit: RabbitData) -> void:
		_refresh_all()
		_refresh_growth_appearance()
	)
	player.inventory_manager.inventory_changed.connect(_on_inventory_changed)
	player.inventory_manager.item_discovered.connect(_on_item_discovered)
	player.currency_manager.currency_changed.connect(func(_old: int, _new: int, _type: String, _id: String) -> void: _refresh_all())
	player.reward_manager.activity_reward_applied.connect(_on_reward_applied)
	player.activity_manager.activity_completed.connect(_on_activity_completed)
	player.farm_manager.farm_ready.connect(_on_farm_ready)
	player.save_manager.save_failed.connect(func(message: String) -> void: _enqueue_modal("存檔錯誤", message, 120))
	player.life_event_manager.life_event_triggered.connect(func(_event: LifeEventData) -> void: _check_pending_events())
	player.growth_manager.growth_event_triggered.connect(func(_event: GrowthEventData) -> void: _check_pending_events())
	player.growth_manager.growth_mark_unlocked.connect(_on_growth_mark_unlocked)
	player.growth_album_manager.entries_changed.connect(_refresh_album)

func _refresh_all() -> void:
	coin_label.text = "🪙 %d" % player.get_coin_amount()
	var hunger_names := {"full": "很飽", "normal": "普通", "low": "有點餓", "critical": "很餓"}
	var energy_names := {"high": "精神很好", "normal": "普通", "low": "有點累", "critical": "非常累"}
	var mood_names := {"happy": "心情很好", "normal": "普通", "low": "有點低落", "critical": "心情不好"}
	needs_label.text = "飢餓：%s　｜　體力：%s　｜　心情：%s" % [
		hunger_names.get(player.rabbit_manager.get_hunger_state(), "普通"),
		energy_names.get(player.rabbit_manager.get_energy_state(), "普通"),
		mood_names.get(player.rabbit_manager.get_mood_state(), "普通")
	]
	_refresh_growth_appearance()
	if tendency_window.visible:
		_refresh_tendency()
	if album_window.visible:
		_refresh_album()

func _open_inventory() -> void:
	_close_windows()
	food_only = false
	food_only_artwork.hide()
	for tab: Button in inventory_tabs.values():
		tab.show()
	inventory_window.show()
	_show_category("material")

func open_backpack_from_hotspot(select_food := false) -> bool:
	if inventory_window == null:
		return false
	_open_inventory()
	if select_food:
		food_only = true
		food_only_artwork.show()
		inventory_tabs["material"].hide()
		inventory_tabs["memory"].hide()
		_show_category("food")
		_select_item("small_rice_ball")
	return inventory_window.visible

func hide_backpack_shortcut() -> void:
	if backpack_button != null:
		backpack_button.hide()

func _show_category(category: String, preserve_selection := false) -> void:
	if food_only:
		category = "food"
	var previous_item := selected_item_id if preserve_selection else ""
	if not preserve_selection:
		inventory_scroll.scroll_vertical = 0
	inventory_window.set_meta("category", category)
	inventory_title.text = "食物" if food_only else "倉庫・%s" % WAREHOUSE_TAB_NAMES[category]
	inventory_title.visible = category != "material"
	inventory_title_patch.visible = inventory_title.visible
	var category_positions := {"food": Vector2(68, 211), "material": Vector2(278, 211), "memory": Vector2(489, 211)}
	category_selection_overlay.show()
	category_selection_overlay.position = category_positions[category]
	inventory_list.add_theme_constant_override("separation", 8 if category == "food" else 11)
	for child in inventory_list.get_children():
		inventory_list.remove_child(child)
		child.queue_free()
	inventory_item_buttons.clear()
	inventory_item_selection_overlays.clear()
	inventory_slot_ids.clear()
	item_selection_overlay = null
	selected_item_id = ""
	detail_title.text = "選擇一件物品"
	detail_icon.texture = null
	detail_title_decoration.hide()
	detail_amount.text = ""
	detail_description.text = "點選左側物品查看詳細資料。"
	detail_first.text = ""
	detail_total.text = ""
	feed_button.hide()
	if category == "memory":
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 28)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inventory_list.add_child(spacer)
		var note := Label.new()
		note.text = "目前還沒有收藏的紀念品"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.custom_minimum_size = Vector2(0, 100)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 22)
		note.add_theme_color_override("font_color", Color("#5b4a38"))
		inventory_list.add_child(note)
		detail_title.text = "尚無紀念品"
		detail_description.text = "小麥還沒有收藏的紀念品。"
		return
	for item_id in ITEM_ORDER:
		if ITEM_CATEGORY[item_id] != category:
			continue
		var amount := player.get_item_amount(item_id)
		if amount <= 0 and item_id in OWNED_FOODS:
			continue
		if amount <= 0 and item_id != "carrot" and FarmCycleData.CROP_NAMES.has(item_id):
			continue
		var row := Control.new()
		row.name = "ItemRow_%s" % item_id
		row.custom_minimum_size = Vector2(627, 107)
		inventory_list.add_child(row)
		var row_background := Panel.new()
		row_background.name = "RowBackground"
		row_background.position = Vector2.ZERO
		row_background.size = Vector2(627, 107)
		row_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var normal_style := StyleBoxFlat.new()
		normal_style.bg_color = Color("#fdf8e9")
		normal_style.border_color = Color("#dbc8a4")
		normal_style.set_border_width_all(2)
		normal_style.set_corner_radius_all(24)
		row_background.add_theme_stylebox_override("panel", normal_style)
		row.add_child(row_background)
		var selection := Panel.new()
		selection.name = "SelectionOverlay"
		selection.position = Vector2.ZERO
		selection.size = Vector2(627, 107)
		selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var selected_style := StyleBoxFlat.new()
		selected_style.bg_color = Color("#dfeac47d")
		selected_style.border_color = Color("#8ea16e")
		selected_style.set_border_width_all(3)
		selected_style.set_corner_radius_all(24)
		selection.add_theme_stylebox_override("panel", selected_style)
		selection.hide()
		row.add_child(selection)
		var item_icon := TextureRect.new()
		item_icon.name = "ItemIcon"
		item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item_icon.texture = inventory_icons.get(item_id) as Texture2D
		item_icon.position = Vector2(25, 13)
		item_icon.size = Vector2(82, 82)
		item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(item_icon)
		var name_label := Label.new()
		name_label.name = "ItemName"
		name_label.text = ITEM_NAMES[item_id]
		name_label.position = Vector2(132, 19)
		name_label.size = Vector2(335, 70)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 32)
		name_label.add_theme_color_override("font_color", Color("#4f3827"))
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_label)
		var amount_label := Label.new()
		amount_label.name = "ItemAmount"
		amount_label.text = "×%d" % amount
		amount_label.position = Vector2(475, 19)
		amount_label.size = Vector2(105, 70)
		amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount_label.add_theme_font_size_override("font_size", 32)
		amount_label.add_theme_color_override("font_color", Color("#4f3827"))
		amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(amount_label)
		var click_area := Button.new()
		click_area.name = "ClickArea"
		click_area.position = Vector2.ZERO
		click_area.size = Vector2(627, 107)
		click_area.tooltip_text = "查看%s" % ITEM_NAMES[item_id]
		click_area.focus_mode = Control.FOCUS_NONE
		click_area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus"]:
			click_area.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		click_area.pressed.connect(_select_item.bind(item_id))
		row.add_child(click_area)
		inventory_item_buttons[item_id] = click_area
		inventory_item_selection_overlays[item_id] = selection
		inventory_slot_ids.append(item_id)
	if inventory_list.get_child_count() == 0:
		var empty := _inventory_detail_label("目前沒有這類物品", 22)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inventory_list.add_child(empty)
	elif inventory_item_buttons.has(previous_item):
		_select_item(previous_item)
	else:
		_select_item(inventory_slot_ids[0])

func _select_item(item_id: String) -> void:
	if not inventory_item_buttons.has(item_id):
		return
	selected_item_id = item_id
	for overlay: Panel in inventory_item_selection_overlays.values():
		overlay.hide()
	item_selection_overlay = inventory_item_selection_overlays[item_id] as Panel
	item_selection_overlay.show()
	var entry := _entry(item_id)
	detail_title.text = ITEM_NAMES[item_id]
	detail_icon.texture = inventory_icons.get(item_id) as Texture2D
	detail_amount.text = "持有：%d" % entry.amount
	detail_description.text = ITEM_DESCRIPTIONS[item_id]
	detail_first.text = "第一次取得\n%s" % _first_obtained_text(entry)
	detail_total.text = "累積取得：%d" % entry.total_obtained
	feed_button.visible = item_id == "small_rice_ball" and entry.amount > 0

func _first_obtained_text(entry: InventoryEntry) -> String:
	var source := _first_source_text(entry.item_id)
	if entry.first_obtained_at <= 0.0:
		return source
	var date := TimeManager.get_local_datetime(entry.first_obtained_at)
	var formatted_date := "%04d/%02d/%02d" % [date.year, date.month, date.day]
	return formatted_date if source == "尚未記錄" else "%s　%s" % [formatted_date, source]

func _confirm_feed() -> void:
	var amount := player.get_item_amount("small_rice_ball")
	var rabbit := player.get_rabbit_data()
	if amount <= 0:
		_enqueue_modal("現在沒有小飯糰", "現在沒有小飯糰。")
		return
	if rabbit.hunger >= 95:
		_enqueue_modal("小麥 現在還不餓", "小麥 現在還不餓。")
		return
	UIModalPresenter.show_actions(modal_layer, "餵小麥吃小飯糰", "小飯糰\n\n持有：%d\n效果：飢餓 +8" % amount, "餵小麥", _feed_rice_ball, "取消", func(): pass)

func _feed_rice_ball() -> void:
	var result := player.use_food("small_rice_ball")
	if result == null:
		_enqueue_modal("現在不能餵食", "小麥 可能正在外出、休息，或有重要事件等待確認。")
		return
	_refresh_all()
	if inventory_window.visible:
		_show_category("food")
		_select_item("small_rice_ball")
	_enqueue_modal("小麥吃了小飯糰", "小麥吃了一個小飯糰。\n\n飢餓　%d → %d" % [result.hunger_before, result.hunger_after])

func _open_tendency() -> void:
	_close_windows()
	tendency_window.show()
	_refresh_tendency()

func _refresh_tendency() -> void:
	var forest: String = str(TENDENCY_NAMES.get(player.get_growth_tendency("forest"), "尚未形成"))
	var lakeside: String = str(TENDENCY_NAMES.get(player.get_growth_tendency("lakeside"), "尚未形成"))
	var marks: Array[String] = []
	for mark: GrowthMarkData in player.get_unlocked_growth_marks(): marks.append(_album_title_for_mark(mark.id))
	var next_hint := "小麥還在慢慢找到自己喜歡的生活。"
	if forest in ["明顯", "強烈"]: next_hint = "小麥最近越來越喜歡森林了。"
	elif lakeside in ["明顯", "強烈"]: next_hint = "小麥似乎對湖邊產生了更深的興趣。"
	tendency_body.text = "目前方向\n%s\n\n成長印記\n%s\n\n下一個成長提示\n%s" % ["森林氣息較明顯" if forest in ["明顯","強烈"] else "湖畔氣息較明顯" if lakeside in ["明顯","強烈"] else "還沒有特別偏向哪裡", "、".join(marks) if not marks.is_empty() else "還沒有新印記", next_hint]

func _open_life_resume() -> void:
	_close_windows()
	var journey := get_parent().get_node_or_null("LifeJourneyUI")
	if journey != null and journey.has_method("open_resume"): journey.call("open_resume")

func _album_title_for_mark(id: String) -> String:
	return {"leaf_mark":"小葉印記","sprout_mark":"嫩芽印記","lake_interest":"湖邊的興趣","forest_stage3":"森林的氣息","lakeside_stage2":"湖畔的記憶","forest_final":"森林成長","lakeside_final":"湖畔成長"}.get(id,id)

func _open_album() -> void:
	_close_windows()
	album_window.show()
	_refresh_album()

func _refresh_album() -> void:
	if album_list == null:
		return
	for child in album_list.get_children():
		child.queue_free()
	var entries := player.get_growth_album_entries()
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "小麥 的成長回憶還在等待發生。"
		empty.add_theme_font_size_override("font_size", 21)
		empty.add_theme_color_override("font_color", Color("#536248"))
		album_list.add_child(empty)
		return
	for entry: GrowthAlbumEntry in entries:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0"), Color("#d7c49a"), 16, 1))
		album_list.add_child(panel)
		var box := _margin_vbox(panel, 18)
		var title := Label.new()
		title.text = _album_title(entry)
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color("#466148"))
		box.add_child(title)
		var body := Label.new()
		body.text = entry.description
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 18)
		body.add_theme_color_override("font_color", Color("#51483d"))
		box.add_child(body)

func _on_inventory_changed(item_id: String, _old: int, _new: int, _source_type: String, _source_id: String) -> void:
	if inventory_window.visible and ITEM_CATEGORY.get(item_id) == _current_category():
		_show_category(_current_category(), true)
	_refresh_all()

func _on_item_discovered(item_id: String, _source_type: String, _source_id: String, _at: float) -> void:
	if inventory_window.visible and selected_item_id == item_id:
		_refresh_selected_inventory_item.call_deferred(item_id)
	_enqueue_modal("發現新物品！", "%s\n\n已放進背包。" % ITEM_NAMES.get(item_id, item_id), 80)

func _refresh_selected_inventory_item(item_id: String) -> void:
	if inventory_window.visible and selected_item_id == item_id:
		_select_item(item_id)

func _on_reward_applied(result: RewardResult) -> void:
	if result != null:
		_pending_rewards[result.activity_record_id] = result

func _on_activity_completed(active: ActiveActivityData) -> void:
	if active == null or active.activity == null:
		return
	var result := _pending_rewards.get(active.activity_record_id) as RewardResult
	if result == null:
		return
	_pending_rewards.erase(active.activity_record_id)
	var lines: Array[String] = ["小麥 回來了！", "", "%s完成" % active.activity.activity_name]
	if active.activity.activity_id not in ActivityData.TRAVEL_ACTIVITY_IDS:
		var changes: Dictionary = active.get_stat_changes()
		for spec in [["forest_experience", "森林經歷"], ["fishing_experience", "湖畔經歷"], ["mood", "心情"], ["energy", "體力"], ["hunger", "飢餓"], ["intimacy", "親密度"]]:
			var value := int(changes.get(spec[0], 0))
			if value != 0:
				lines.append("%s %s" % [spec[1], _signed(value)])
	lines.append("")
	lines.append("金幣 %s" % _signed(result.coin_reward))
	if not result.item_rewards.is_empty():
		lines.append("")
		lines.append("獲得：")
		for item_id: String in result.item_rewards:
			lines.append("%s ×%d" % [ITEM_NAMES.get(item_id, item_id), int(result.item_rewards[item_id])])
	_enqueue_modal("活動獎勵", "\n".join(lines), 70)

func _on_farm_ready(cycle: FarmCycleData) -> void:
	var building_ui := get_parent().get_node_or_null("VillageBuildingUI")
	if building_ui != null and is_instance_valid(building_ui.farm_window) and building_ui.farm_window.visible:
		return
	var crop_name := str(FarmCycleData.CROP_NAMES.get(cycle.crop_id, "作物"))
	_enqueue_modal("小菜園有作物成熟了", "%s已經成熟，可以到小菜園收成。" % crop_name, 40)

func _signed(value: int) -> String:
	return "+%d" % value if value >= 0 else str(value)

func _check_pending_events() -> void:
	if player.has_pending_growth_event():
		var event := player.get_pending_growth_event()
		if event != null and event.event_id != _seen_pending_growth:
			_seen_pending_growth = event.event_id
			if event.event_id == "growth_sprout_mark_001":
				_enqueue_modal("好像真的長出來了", "小麥 耳邊的小葉子旁，冒出了一點新的嫩綠。\n\n這次，好像真的長出來了。", 100, _confirm_growth.bind(event.event_id))
			elif event.event_id == "growth_lake_interest_001":
				_enqueue_modal("最近總是在看水面", "小麥 最近到了湖畔，總會安靜地看著水面。\n\n這份喜歡，正慢慢成為牠生活的一部分。", 95, _confirm_growth.bind(event.event_id))
	if player.has_pending_life_event():
		var life := player.get_pending_life_event()
		if life != null and life.event_id != _seen_pending_life:
			_seen_pending_life = life.event_id
			_enqueue_modal(LIFE_TITLES.get(life.event_id, "生活裡的新發現"), LIFE_BODIES.get(life.event_id, "小麥 的生活裡，多了一段值得記住的回憶。"), 60, _confirm_life.bind(life.event_id))

func _confirm_growth(event_id: String) -> void:
	player.confirm_growth_event(event_id)
	_seen_pending_growth = ""
	_release_legacy_growth_modal()
	_refresh_all()
	_check_pending_events()

func _release_legacy_growth_modal() -> void:
	var activity_ui := get_parent().get_node_or_null("HomeActivityUI")
	if activity_ui == null:
		return
	activity_ui.set("interaction_locked", false)
	var legacy_popup: Variant = activity_ui.get("growth_popup")
	if legacy_popup is CanvasItem:
		legacy_popup.hide()

func _confirm_life(event_id: String) -> void:
	player.confirm_life_event(event_id)
	_seen_pending_life = ""
	_check_pending_events()

func _on_growth_mark_unlocked(mark: GrowthMarkData, _event: GrowthEventData) -> void:
	if mark.id == "sprout_mark":
		_enqueue_modal("嫩芽", "小麥 的森林成長印記變成了嫩芽。\n角色外觀已切換為嫩芽階段。", 90)
	elif mark.id == "lake_interest":
		_enqueue_modal("最近總是在看水面", "這段湖畔傾向已收藏進成長相簿。\n小麥 的外觀暫時維持原樣。", 85)
	_refresh_album()

func _enqueue_modal(title: String, body: String, priority := 50, action: Callable = Callable()) -> void:
	modal_queue.append({"title": title, "body": body, "priority": priority, "action": action})
	modal_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.priority) > int(b.priority))
	if not _modal_show_scheduled:
		_modal_show_scheduled = true
		call_deferred("_show_next_modal")

func _show_next_modal() -> void:
	_modal_show_scheduled = false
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
	, "", func(): pass)

func _has_external_modal() -> bool:
	return UIComponentFactory.has_external_modal(self, modal_layer)

func _close_windows() -> void:
	inventory_window.hide()
	tendency_window.hide()
	album_window.hide()

func _current_category() -> String:
	return str(inventory_window.get_meta("category", "food"))

func _entry(item_id: String) -> InventoryEntry:
	for entry: InventoryEntry in player.inventory_manager.get_all_items():
		if entry.item_id == item_id:
			return entry
	return InventoryEntry.new()

func _first_source_text(item_id: String) -> String:
	var collection := player.save_manager.get_item_collection_manager().get_collection_entry(item_id)
	if collection == null:
		return "尚未記錄"
	match collection.first_source_type:
		"farm_harvest", "week4_migration":
			return "農田收成"
		"activity_reward":
			for history: RewardHistoryEntry in player.save_manager.get_resource_history_manager().get_reward_history_entries():
				if history.reward_record_id == collection.first_source_id:
					return str({"forest_walk": "森林散步", "forest_explore": "森林探索", "fishing": "湖畔釣魚", "home_rest": "在家休息"}.get(history.activity_id, "活動獎勵"))
			return "活動獎勵"
		_:
			return str(SOURCE_NAMES.get(collection.first_source_type, "尚未記錄"))

func _load_warehouse_item_icons() -> void:
	for item_id: String in WAREHOUSE_ICON_REGIONS:
		var texture := AtlasTexture.new()
		texture.atlas = WAREHOUSE_ICON_ATLAS
		texture.region = WAREHOUSE_ICON_REGIONS[item_id]
		texture.filter_clip = true
		inventory_icons[item_id] = texture

func _add_warehouse_art_patch(rect: Rect2, source: Vector2, parent: Control) -> TextureRect:
	var texture := AtlasTexture.new()
	texture.atlas = WAREHOUSE_ART
	texture.region = Rect2(source, rect.size)
	var patch := TextureRect.new()
	patch.texture = texture
	patch.position = rect.position
	patch.size = rect.size
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(patch)
	return patch

func _add_warehouse_panel(rect: Rect2, fill: Color, border: Color, radius: int, border_width: int) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel", style)
	inventory_artwork_root.add_child(panel)
	return panel

func _transparent_button(rect: Rect2, tooltip: String) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	inventory_artwork_root.add_child(button)
	return button

func _fit_inventory_artwork() -> void:
	if inventory_artwork_root == null: return
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := minf(viewport_size.x / WAREHOUSE_SIZE.x, viewport_size.y / WAREHOUSE_SIZE.y) * WAREHOUSE_DISPLAY_SCALE
	inventory_artwork_root.scale = Vector2.ONE * factor
	inventory_artwork_root.position = (viewport_size - WAREHOUSE_SIZE * factor) * 0.5

func _inventory_detail_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#514033"))
	return label

func _inventory_tab_style(selected: bool) -> StyleBoxFlat:
	var style := UIStyleFactory.button(Color("#dfe9c8") if selected else Color("#fffaf0"), 16, 12)
	style.border_color = Color("#80955c") if selected else Color("#d1b58c")
	style.set_border_width_all(2)
	return style

func _inventory_row_style(selected: bool) -> StyleBoxFlat:
	var style := UIStyleFactory.button(Color("#eef3d9") if selected else Color("#fffdf7"), 20, 18)
	style.border_color = Color("#7e965c") if selected else Color("#ddc39c")
	style.set_border_width_all(2)
	return style

func _album_title(entry: GrowthAlbumEntry) -> String:
	if entry.growth_mark_id == "sprout_mark":
		return "🌱 嫩芽"
	if entry.growth_mark_id == "lake_interest":
		return "💧 最近總是在看水面"
	return entry.title

func _window_root(node_name: String) -> Control:
	return UIComponentFactory.window_root(modal_layer, node_name, 0.48)

func _card(parent: Control, position: Vector2, size: Vector2) -> PanelContainer:
	return UIComponentFactory.card(parent, position, size)

func _margin_vbox(parent: Control, margin_size: int) -> VBoxContainer:
	return UIComponentFactory.margin_vbox(parent, margin_size, 16)

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 44)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", UIStyleFactory.button(Color("#fffaf0"), 13, 10))
	button.add_theme_stylebox_override("hover", UIStyleFactory.button(Color("#f1dfbd"), 13, 10))
	button.add_theme_color_override("font_color", Color("#4c5f42"))
	return button

func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 29)
	label.add_theme_color_override("font_color", Color("#58402b"))
	return label
