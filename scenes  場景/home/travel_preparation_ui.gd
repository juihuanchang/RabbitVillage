extends Node

const ARTWORK := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/travel_preparation.png")
const ARTWORK_SIZE := Vector2(1461, 1076)
const DISPLAY_SCALE := 0.70
const FROG_ID := TravelPreparationData.DEFAULT_FROG_ID
const FOOD_NAMES := {
	"carrot": "胡蘿蔔", "apple": "蘋果", "bread": "麵包", "berry_juice": "莓果汁",
	"small_snack": "小點心", "carrot_sandwich": "胡蘿蔔三明治",
	"forest_salad": "森林沙拉", "berry_toast": "莓果吐司", "picnic_snack": "野餐點心"
}
const DESTINATIONS := [["auto", "自動"], ["forest", "森林"], ["lake", "湖邊"]]
const TRAVEL_ACTIVITIES := {
	"auto": ["forest_walk", "forest_explore", "fishing"],
	"forest": ["forest_walk", "forest_explore"],
	"lake": ["fishing"]
}

@onready var player: RabbitCharacter = get_parent().get_node("Background/Player") as RabbitCharacter

var window: Control
var artwork_root: Control
var frog_options: OptionButton
var destination_options: OptionButton
var food_options: OptionButton
var item_options: OptionButton
var status_label: Label
var confirm_button: Button
var inventory_button: Button

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TravelPreparationLayer"
	layer.layer = 110
	add_child(layer)
	window = UIComponentFactory.window_root(layer, "TravelPreparationWindow", 0.48)
	window.gui_input.connect(_on_window_gui_input)
	artwork_root = Control.new()
	artwork_root.name = "TravelPreparationArtwork"
	artwork_root.size = ARTWORK_SIZE
	artwork_root.mouse_filter = Control.MOUSE_FILTER_STOP
	window.add_child(artwork_root)
	var artwork := TextureRect.new()
	artwork.name = "Artwork"
	artwork.texture = ARTWORK
	artwork.size = ARTWORK_SIZE
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork_root.add_child(artwork)
	_build_status_value()
	frog_options = _option("FrogOptions", Rect2(285, 483, 410, 91))
	destination_options = _option("DestinationOptions", Rect2(951, 483, 400, 91))
	food_options = _option("FoodOptions", Rect2(285, 724, 410, 90))
	item_options = _option("ItemOptions", Rect2(951, 724, 400, 90))
	confirm_button = _art_button("ConfirmPreparation", Rect2(181, 871, 537, 140), "確認準備")
	confirm_button.pressed.connect(_confirm)
	inventory_button = _art_button("OpenInventory", Rect2(764, 870, 514, 140), "查看背包")
	inventory_button.pressed.connect(_open_inventory)
	get_viewport().size_changed.connect(_fit_artwork)
	player.travel_manager.travel_preparation_changed.connect(func(_value: TravelPreparationData) -> void: _refresh())
	player.travel_manager.travel_started.connect(func(_value: ActiveTravelData) -> void: _refresh())
	player.travel_manager.travel_completed.connect(func(_value: TravelHistoryEntry) -> void: _refresh())
	player.activity_manager.activity_started.connect(func(_value: ActiveActivityData) -> void: _refresh())
	player.activity_manager.activity_completed.connect(func(_value: ActiveActivityData) -> void: _refresh())
	player.inventory_manager.inventory_changed.connect(func(_id: String, _old: int, _new: int, _source: String, _source_id: String) -> void: _refresh())
	_fit_artwork()

func open_window() -> bool:
	if window == null: return false
	_refresh()
	window.show()
	_fit_artwork()
	return true

func close_window() -> void:
	window.hide()

func _unhandled_input(event: InputEvent) -> void:
	if window != null and window.visible and event.is_action_pressed("ui_cancel"):
		close_window()
		get_viewport().set_input_as_handled()

func _on_window_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not artwork_root.get_global_rect().has_point(event.position):
			close_window()
			window.accept_event()

func _build_status_value() -> void:
	var patch := Panel.new()
	patch.name = "StatusValuePatch"
	patch.position = Vector2(507, 258)
	patch.size = Vector2(310, 76)
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#edf1da")
	style.set_corner_radius_all(10)
	patch.add_theme_stylebox_override("panel", style)
	artwork_root.add_child(patch)
	status_label = Label.new()
	status_label.name = "StatusValue"
	status_label.position = Vector2(8, 2)
	status_label.size = Vector2(294, 72)
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 34)
	status_label.add_theme_color_override("font_color", Color("#153c20"))
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.add_child(status_label)

func _option(node_name: String, rect: Rect2) -> OptionButton:
	var option := OptionButton.new()
	option.name = node_name
	option.position = rect.position
	option.size = rect.size
	option.focus_mode = Control.FOCUS_NONE
	option.add_theme_font_size_override("font_size", 27)
	option.add_theme_color_override("font_color", Color("#4b3020"))
	option.add_theme_color_override("font_hover_color", Color("#294a2f"))
	option.add_theme_color_override("font_pressed_color", Color("#294a2f"))
	option.add_theme_color_override("font_focus_color", Color("#4b3020"))
	option.add_theme_color_override("font_disabled_color", Color("#817568"))
	option.add_theme_constant_override("outline_size", 0)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#fffaf0b8") if state == "normal" else Color("#eef3dfdc")
		style.border_color = Color("#c8a77d")
		style.set_border_width_all(1)
		style.set_corner_radius_all(20)
		style.content_margin_left = 25
		style.content_margin_right = 55
		option.add_theme_stylebox_override(state, style)
	var transparent := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	transparent.fill(Color.TRANSPARENT)
	option.add_theme_icon_override("arrow", ImageTexture.create_from_image(transparent))
	_style_option_popup(option.get_popup())
	artwork_root.add_child(option)
	return option

func _style_option_popup(popup: PopupMenu) -> void:
	# PopupMenu does not inherit all OptionButton style overrides, so give every
	# travel selector the same warm paper theme explicitly.
	popup.transparent_bg = true
	popup.borderless = true
	popup.add_theme_font_size_override("font_size", 25)
	popup.add_theme_color_override("font_color", Color("#4b3020"))
	popup.add_theme_color_override("font_hover_color", Color("#294a2f"))
	popup.add_theme_color_override("font_focus_color", Color("#294a2f"))
	popup.add_theme_color_override("font_pressed_color", Color("#294a2f"))
	popup.add_theme_color_override("font_disabled_color", Color("#948577"))
	popup.add_theme_color_override("font_separator_color", Color("#9a7958"))
	popup.add_theme_constant_override("v_separation", 12)
	popup.add_theme_constant_override("h_separation", 12)
	popup.add_theme_constant_override("item_start_padding", 20)
	popup.add_theme_constant_override("item_end_padding", 20)
	# OptionButton marks the active entry with the default radio-dot icons. The
	# pale-green row already communicates selection, so hide those system dots.
	var empty_image := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	empty_image.fill(Color.TRANSPARENT)
	var empty_icon := ImageTexture.create_from_image(empty_image)
	for icon_name: String in ["checked", "unchecked", "radio_checked", "radio_unchecked"]:
		popup.add_theme_icon_override(icon_name, empty_icon)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#fffaf0")
	panel.border_color = Color("#c8a77d")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(16)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	popup.add_theme_stylebox_override("panel", panel)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#dfe9cc")
	hover.border_color = Color("#a8ba83")
	hover.set_border_width_all(1)
	hover.set_corner_radius_all(10)
	hover.content_margin_top = 5
	hover.content_margin_bottom = 5
	popup.add_theme_stylebox_override("hover", hover)
	var separator := StyleBoxLine.new()
	separator.color = Color("#d8c2a5")
	separator.thickness = 1
	popup.add_theme_stylebox_override("separator", separator)

func _art_button(node_name: String, rect: Rect2, tooltip: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.12)
	hover.set_corner_radius_all(35)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color("#4e773a22")
	pressed.set_corner_radius_all(35)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color("#fffaf099")
	disabled.set_corner_radius_all(35)
	button.add_theme_stylebox_override("disabled", disabled)
	artwork_root.add_child(button)
	return button

func _fit_artwork() -> void:
	if artwork_root == null: return
	var viewport_size := get_viewport().get_visible_rect().size
	# Keep the preparation card compact so the room remains visible around it.
	# Every interactive control is a child of artwork_root and follows this scale.
	var factor := minf(viewport_size.x / ARTWORK_SIZE.x, viewport_size.y / ARTWORK_SIZE.y) * DISPLAY_SCALE
	artwork_root.scale = Vector2.ONE * factor
	artwork_root.position = (viewport_size - ARTWORK_SIZE * factor) * 0.5

func _refresh() -> void:
	if food_options == null: return
	var manager := player.travel_manager
	var preparation := manager.get_preparation()
	var previous_frog := _selected_id(frog_options)
	var previous_destination := _selected_id(destination_options)
	var previous_food := _selected_id(food_options)
	var previous_item := _selected_id(item_options)
	_fill_frogs(previous_frog if not previous_frog.is_empty() else preparation.frog_id)
	_fill_destinations(previous_destination if not previous_destination.is_empty() else preparation.destination_preference)
	_fill_foods(previous_food if not previous_food.is_empty() else preparation.food_id)
	_fill_items(previous_item if not previous_item.is_empty() else preparation.item_id)
	var locked := manager.is_preparation_locked() or player.activity_manager.has_active_activity()
	status_label.text = _travel_status(manager, preparation)
	for option: OptionButton in [frog_options, destination_options, food_options, item_options]:
		option.disabled = locked
	food_options.disabled = locked or food_options.item_count == 0
	confirm_button.disabled = locked or food_options.item_count == 0

func _fill_frogs(selected_id: String) -> void:
	frog_options.clear()
	var display_name := player.rabbit_data.rabbit_name.strip_edges() if player.rabbit_data != null else player.rabbit_name.strip_edges()
	if display_name.is_empty() or display_name.to_lower() == "amy":
		display_name = "小麥"
	_add_option(frog_options, display_name, FROG_ID, selected_id)

func _fill_destinations(selected_id: String) -> void:
	destination_options.clear()
	for destination: Array in DESTINATIONS:
		_add_option(destination_options, str(destination[1]), str(destination[0]), selected_id)

func _fill_foods(selected_id: String) -> void:
	food_options.clear()
	for item_id: String in FOOD_NAMES:
		var amount := player.inventory_manager.get_item_amount(item_id)
		if amount > 0:
			_add_option(food_options, "%s ×%d" % [FOOD_NAMES[item_id], amount], item_id, selected_id)
	if food_options.item_count > 0 and food_options.selected < 0: food_options.select(0)

func _fill_items(selected_id: String) -> void:
	item_options.clear()
	_add_option(item_options, "不攜帶", "none", selected_id)

func _add_option(option: OptionButton, title: String, id: String, selected_id: String) -> void:
	option.add_item(title)
	var index := option.item_count - 1
	option.set_item_metadata(index, id)
	if id == selected_id: option.select(index)

func _selected_id(option: OptionButton) -> String:
	return str(option.get_item_metadata(option.selected)) if option != null and option.selected >= 0 else ""

func _travel_status(manager: TravelManager, preparation: TravelPreparationData) -> String:
	if manager.get_active_travel() != null: return "旅行中"
	if player.activity_manager.has_active_activity(): return "活動進行中"
	var returned := false
	for entry: TravelHistoryEntry in manager.get_history():
		if entry.settlement_state == TravelHistoryEntry.SETTLEMENT_PENDING: return "已完成待結算"
		returned = true
	if food_options.item_count == 0: return "沒有旅行食物"
	if preparation.prepared_at > 0.0: return "已準備"
	return "已返回" if returned else "尚未準備"

func _confirm() -> void:
	if not window.visible or confirm_button.disabled: return
	var food_id := _selected_id(food_options)
	var activities := player.activity_manager
	var candidates: Array = TRAVEL_ACTIVITIES[_selected_id(destination_options)]
	var available: Array[String] = []
	var reason := ""
	for activity_id: String in candidates:
		var check := activities.can_start_activity(activity_id)
		if check.ok:
			available.append(activity_id)
		else:
			reason = check.reason
	if not available.is_empty():
		var result := activities.start_activity(available.pick_random(), food_id, player.inventory_manager)
		if result.ok:
			close_window()
			return
		reason = result.reason
	status_label.text = {
		"too_hungry": "太餓，無法出發",
		"too_tired": "體力不足",
		"already_active": "活動進行中",
		"food_missing": "沒有旅行食物"
	}.get(reason, "目前無法出發")

func _open_inventory() -> void:
	close_window()
	get_parent().get_node("RabbitLifeUI").call("open_backpack_from_hotspot", false)
