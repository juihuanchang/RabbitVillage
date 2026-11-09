extends Node2D

signal hotspot_activated(interaction_id: String)

const NAVIGATION := [
	["home", Rect2(1202, 10, 106, 83)],
	["village", Rect2(1320, 10, 103, 83)],
	["diary", Rect2(1432, 10, 101, 83)]
]

@onready var host: Node = get_parent()
@onready var artwork: Sprite2D = $Artwork
@onready var player: RabbitCharacter = host.get_node("Background/Player") as RabbitCharacter

var hotspots: Dictionary = {}
var navigation_buttons: Dictionary = {}
var active := false

func _ready() -> void:
	for child: Node in artwork.get_children():
		if child is Area2D:
			var area := child as Area2D
			var interaction_id := str(area.get_meta("interaction_id", ""))
			hotspots[interaction_id] = area
			area.input_event.connect(_on_hotspot_input.bind(interaction_id))
	_create_navigation()
	set_page_active(false)

func _create_navigation() -> void:
	var image_half := artwork.texture.get_size() * 0.5
	var system_button := _transparent_navigation_button("SystemMenuButton", Rect2(10, 10, 56, 70), image_half)
	system_button.pressed.connect(_on_navigation.bind("system"))
	navigation_buttons["system"] = system_button
	for spec: Array in NAVIGATION:
		var key: String = spec[0]
		var rect: Rect2 = spec[1]
		var button := _transparent_navigation_button("%sMainButton" % key.capitalize(), rect, image_half)
		button.pressed.connect(_on_navigation.bind(key))
		navigation_buttons[key] = button

func _transparent_navigation_button(name: String, rect: Rect2, image_half: Vector2) -> Button:
	var button := Button.new()
	button.name = name
	button.position = rect.position - image_half
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	artwork.add_child(button)
	return button

func set_page_active(enabled: bool) -> void:
	active = enabled
	visible = enabled
	for area: Area2D in hotspots.values():
		area.input_pickable = enabled
		area.collision_layer = 1 if enabled else 0
	for button: Button in navigation_buttons.values():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func _on_navigation(page: String) -> void:
	if not active or _has_blocking_ui(): return
	host.get_node("HomeMinimalUI").call("toggle_menu", page)

func _on_hotspot_input(_viewport: Node, event: InputEvent, _shape_index: int, interaction_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		activate_hotspot(interaction_id)

func activate_hotspot(interaction_id: String) -> bool:
	if not active or not hotspots.has(interaction_id) or _has_blocking_ui(): return false
	var opened := false
	match interaction_id:
		"house":
			opened = bool(host.get_node("HomeMinimalUI").call("switch_to_page", "home"))
		"shop":
			host.get_node("VillageEconomyUI").call("_open_shop")
			opened = true
		"forest", "lake":
			host.get_node("HomeActivityUI").call("_open_location", interaction_id)
			opened = true
		"cafe":
			opened = _open_cafe()
		"rest_pavilion":
			opened = _open_completed_building("rest_pavilion", "_open_rest_popup", "小休息亭")
		"notice_board":
			opened = _open_completed_building("notice_board", "_open_notice_popup", "公告欄")
		"garden":
			opened = bool(host.get_node("VillageBuildingUI").call("open_farm_from_hotspot"))
		"village_info":
			opened = bool(host.get_node("VillageBuildingUI").call("open_village_info_from_hotspot"))
	if opened: hotspot_activated.emit(interaction_id)
	return opened

func _open_cafe() -> bool:
	var building_ui := host.get_node("VillageBuildingUI")
	if player.building_manager.is_building_completed("coffee_shop"):
		building_ui.call("_open_cafe")
		return true
	var state := player.building_manager.get_building_state("coffee_shop")
	var message := "咖啡廳已解鎖，尚待建造。"
	if state == BuildingState.LOCKED:
		message = str(building_ui.call("_unlock_hint", "coffee_shop"))
	elif state == BuildingState.CONSTRUCTING:
		message = "咖啡廳正在施工，完工後才能進入。"
	building_ui.call("_show_message", "咖啡廳尚未開放", message)
	return true

func _open_completed_building(building_id: String, method_name: String, display_name: String) -> bool:
	var building_ui := host.get_node("VillageBuildingUI")
	if player.building_manager.is_building_completed(building_id):
		building_ui.call(method_name)
		return true
	var state := player.building_manager.get_building_state(building_id)
	var message := "%s已解鎖，尚待建造。" % display_name
	if state == BuildingState.LOCKED:
		message = str(building_ui.call("_unlock_hint", building_id))
	elif state == BuildingState.CONSTRUCTING:
		message = "%s正在施工，完工後才能使用。" % display_name
	building_ui.call("_show_message", "%s尚未開放" % display_name, message)
	return true

func _has_blocking_ui() -> bool:
	var book := host.get_node_or_null("JournalBookUI")
	if book != null and book.call("is_open"): return true
	var room := host.get_node_or_null("Background/RoomHotspots")
	return room != null and bool(room.call("_has_blocking_ui"))
