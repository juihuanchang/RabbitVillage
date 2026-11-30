extends Node2D

signal hotspot_activated(interaction_id: String)

const INFO_TEXT := {
	"cave_bed": ["洞穴床", "柔軟又安靜的洞穴床，鋪著暖呼呼的格子軟墊。\n\n讓小麥進去睡一覺，可以恢復體力（+8）與心情（+4）。"],
	"water_basin": ["水盆", "清澈的石頭水盆映著窗外的光，水面涼涼的很舒服。\n\n讓小麥潛進水盆裡泡泡水，可以提升心情（+8）並恢復體力（+4）。"]
}

@onready var host: Node = get_parent().get_parent()
var info_layer: CanvasLayer
var _legacy_visibility_applied := false
var room_active := true

func _ready() -> void:
	_create_info_layer()
	_configure_hotspots()
	call_deferred("_finish_setup")

func _create_info_layer() -> void:
	info_layer = CanvasLayer.new()
	info_layer.name = "RoomHotspotModalLayer"
	info_layer.layer = 150
	add_child(info_layer)

func _configure_hotspots() -> void:
	for child: Node in get_children():
		if child is Area2D:
			var area := child as Area2D
			area.input_pickable = true
			area.collision_layer = 1
			area.collision_mask = 0
			var interaction_id := str(area.get_meta("interaction_id", ""))
			area.input_event.connect(_on_hotspot_input.bind(interaction_id))
	var player := host.get_node_or_null("Background/Player") as CollisionObject2D
	if player != null:
		# 小麥仍保留完整鍵盤控制；只停用角色碰撞形狀的滑鼠拾取，避免遮住地板熱區。
		player.input_pickable = false

func _finish_setup() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_apply_legacy_visibility()

func _on_hotspot_input(_viewport: Node, event: InputEvent, _shape_index: int, interaction_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		activate_hotspot(interaction_id)

func set_room_active(enabled: bool) -> void:
	room_active = enabled
	for child: Node in get_children():
		if child is Area2D:
			var area := child as Area2D
			area.input_pickable = enabled
			area.collision_layer = 1 if enabled else 0

func activate_hotspot(interaction_id: String) -> bool:
	if not room_active or interaction_id.is_empty() or _has_blocking_ui():
		return false
	var opened := false
	match interaction_id:
		"cave_bed", "water_basin":
			_open_room_spot_modal(interaction_id)
			opened = true
		"small_garden":
			var building_ui := host.get_node_or_null("VillageBuildingUI")
			opened = building_ui != null and building_ui.has_method("open_farm_from_hotspot") and bool(building_ui.call("open_farm_from_hotspot"))
		"food_bowl":
			var life_ui := host.get_node_or_null("RabbitLifeUI")
			opened = life_ui != null and life_ui.has_method("open_backpack_from_hotspot") and bool(life_ui.call("open_backpack_from_hotspot", true))
		"travel_bag":
			var travel_ui := host.get_node_or_null("TravelPreparationUI")
			opened = travel_ui != null and travel_ui.has_method("open_window") and bool(travel_ui.call("open_window"))
		"door":
			var minimal_ui := host.get_node_or_null("HomeMinimalUI")
			opened = minimal_ui != null and minimal_ui.has_method("switch_to_page") and bool(minimal_ui.call("switch_to_page", "village"))
	if opened:
		hotspot_activated.emit(interaction_id)
	return opened

func close_hotspot_info() -> void:
	UIModalPresenter.close(info_layer)

func _open_room_spot_modal(spot_id: String) -> void:
	var player := host.get_node_or_null("Background/Player")
	var info: Array = INFO_TEXT[spot_id]
	var active_spot := str(player.call("get_active_room_spot")) if player != null and player.has_method("get_active_room_spot") else ""
	if active_spot == spot_id:
		if spot_id == "cave_bed":
			UIModalPresenter.show_actions(
				info_layer,
				"洞穴床",
				"小麥 正在洞穴床裡熟睡中，呼吸輕輕的。\n\n要不要溫柔地叫醒牠呢？",
				"叫醒小麥",
				func() -> void:
					if player != null and player.has_method("stop_room_spot_interaction"):
						player.call("stop_room_spot_interaction", true),
				"讓牠繼續睡",
				func() -> void: pass
			)
		else:
			UIModalPresenter.show_actions(
				info_layer,
				"水盆",
				"小麥 正在水盆裡像潛水一樣只露出眼睛泡水中。\n\n要不要叫牠跳出來呢？",
				"叫小麥出來",
				func() -> void:
					if player != null and player.has_method("stop_room_spot_interaction"):
						player.call("stop_room_spot_interaction", true),
				"再泡一下",
				func() -> void: pass
			)
		return
	var action_label := "去睡覺" if spot_id == "cave_bed" else "去泡水"
	UIModalPresenter.show_actions(
		info_layer,
		str(info[0]),
		str(info[1]),
		action_label,
		func() -> void: _start_room_spot(spot_id),
		"再看看",
		func() -> void: pass
	)

func _start_room_spot(spot_id: String) -> void:
	var player := host.get_node_or_null("Background/Player")
	if player == null or not player.has_method("start_room_spot_interaction"):
		return
	var result: Dictionary = player.call("start_room_spot_interaction", spot_id)
	if not bool(result.get("ok", false)) and host.has_method("_show_toast"):
		host.call("_show_toast", "小麥 現在正在忙，等牠空閒再來吧。")

func is_hotspot_ready(interaction_id: String) -> bool:
	var area := _area_for(interaction_id)
	if area == null or not area.input_pickable or area.collision_layer == 0:
		return false
	match interaction_id:
		"cave_bed", "water_basin": return info_layer != null
		"small_garden": return _has_method_on("VillageBuildingUI", "open_farm_from_hotspot")
		"food_bowl": return _has_method_on("RabbitLifeUI", "open_backpack_from_hotspot")
		"travel_bag": return _has_method_on("TravelPreparationUI", "open_window")
		"door": return _has_method_on("HomeMinimalUI", "open_village_menu")
	return false

func _apply_legacy_visibility() -> void:
	var building_ui := host.get_node_or_null("VillageBuildingUI")
	var life_ui := host.get_node_or_null("RabbitLifeUI")
	var activity_ui := host.get_node_or_null("HomeActivityUI")
	if is_hotspot_ready("small_garden") and building_ui != null and building_ui.has_method("hide_farm_shortcut"):
		building_ui.call("hide_farm_shortcut")
	if is_hotspot_ready("travel_bag") and life_ui != null and life_ui.has_method("hide_backpack_shortcut"):
		life_ui.call("hide_backpack_shortcut")
	if is_hotspot_ready("door") and building_ui != null and building_ui.has_method("hide_village_shortcut"):
		building_ui.call("hide_village_shortcut")
	if activity_ui != null and activity_ui.has_method("hide_home_shortcut"):
		activity_ui.call("hide_home_shortcut")
	# VillageEconomyUI 的食物入口涵蓋多種料理食物，並非食盆的完整重複功能，因此保留。
	_legacy_visibility_applied = true

func _has_blocking_ui() -> bool:
	for modal: Node in host.find_children(UIModalPresenter.MODAL_NODE_NAME, "Control", true, false):
		if modal.is_visible_in_tree():
			return true
	var checks := {
		"HomeMinimalUI": ["menu_panel"],
		"TravelPreparationUI": ["window"],
		"RabbitLifeUI": ["inventory_window", "tendency_window", "album_window"],
		"VillageEconomyUI": ["shop_window", "cooking_window", "food_window", "picnic_window", "collection_window"],
		"VillageBuildingUI": ["village_info_window", "cafe_view"],
		"HomeActivityUI": ["location_popup", "growth_popup", "album_window"]
	}
	for node_name: String in checks:
		var owner := host.get_node_or_null(node_name)
		if owner == null:
			continue
		for property_name: String in checks[node_name]:
			var value: Variant = owner.get(property_name)
			if value is CanvasItem and value.visible:
				return true
	for path in ["CanvasLayer/ActivityPopup", "CanvasLayer/AUI/DiaryWindow"]:
		var window := host.get_node_or_null(path) as CanvasItem
		if window != null and window.visible:
			return true
	return false

func _area_for(interaction_id: String) -> Area2D:
	for child: Node in get_children():
		if child is Area2D and str(child.get_meta("interaction_id", "")) == interaction_id:
			return child as Area2D
	return null

func _has_method_on(node_name: String, method_name: String) -> bool:
	var target := host.get_node_or_null(node_name)
	return target != null and target.has_method(method_name)
