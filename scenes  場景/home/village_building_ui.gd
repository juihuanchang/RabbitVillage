extends Node

const PAVILION_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/buildings/rest_pavilion.png")
const BOARD_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/buildings/notice_board.png")
const FARM_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/buildings/carrot_farm.png")
const GARDEN_UI_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_ui.png")
const GARDEN_SHOVEL_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_shovel.png")
const GARDEN_CARROT_CROP_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_crop_carrot.png")
const GARDEN_SPROUT_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/sprout_mark.png")
const GARDEN_SEED_TEXTURES := {
	"lettuce": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_lettuce.png"),
	"tomato": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_tomato.png"),
	"carrot": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_carrot.png"),
	"mushroom": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_mushroom.png"),
	"strawberry": preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_seed_strawberry.png")
}
const GARDEN_BASE_SIZE := Vector2(1673, 940)
const GARDEN_CROP_ATLAS := preload("res://assets 美術、音效等素材(不放程式)/ui 介面/garden_crop_atlas.png")
const GARDEN_CROP_REGIONS := {
	"lettuce": Rect2(57, 126, 550, 352),
	"tomato": Rect2(678, 84, 565, 418),
	"mushroom": Rect2(63, 750, 526, 355),
	"strawberry": Rect2(666, 711, 589, 406),
}
const GARDEN_PLOT_CENTERS := [Vector2(412, 543), Vector2(763, 543), Vector2(1118, 543)]
const COFFEE_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/buildings/coffee_shop.png")
const CAFE_VIEW_SCENE := preload("res://scenes  場景/cafe/CafeView.tscn")
const BUILDING_IDS := ["coffee_shop", "rest_pavilion", "notice_board", "carrot_farm"]
const BUILDING_TITLES := {
	"coffee_shop": "咖啡廳",
	"rest_pavilion": "小休息亭",
	"notice_board": "公告欄",
	"carrot_farm": "固定胡蘿蔔農田"
}
const LEGACY_FARM_SPROUT := "sprout"

var states := {
	"coffee_shop": BuildingState.AVAILABLE,
	"rest_pavilion": BuildingState.AVAILABLE,
	"notice_board": BuildingState.LOCKED,
	"carrot_farm": BuildingState.LOCKED
}
var placements: Dictionary = {}
var selected_id := ""
var build_mode := false
var carrots := 0
var rest_left := 0.0
var rest_cooldown := 0.0
var farm_state := FarmState.LOCKED
var farm_left := 0.0
# Legacy construction ids are retained only while importing old A saves.
var c_construction_record_ids: Dictionary = {}
var c_construction_started_at: Dictionary = {}
var construction_end: Dictionary = {}
var built_once: Dictionary = {}
var _last_construction_second := -1
var toolbar: PanelContainer
var carrot_label: Label
var construction_status_label: Label
var hint: Label
var slot_layer: CanvasLayer
var modal_layer: CanvasLayer
var card_buttons: Dictionary = {}
var visual_root: Node2D
var slot_positions: Array[Vector2] = []
var cafe_layer: CanvasLayer
var cafe_view: Control
var village_info_window: Control
var village_info_body: Label
var village_info_button: Button
var farm_window: Control
var farm_artwork_root: Control
var farm_plot_statuses: Array[Button] = []
var farm_crop_images: Array[TextureRect] = []
var farm_crop_textures := {"carrot": GARDEN_CARROT_CROP_TEXTURE}
var farm_seed_panel: Control
var farm_seed_cards: Dictionary = {}
var farm_selected_seed := "carrot"
var farm_shovel_button: Button
var _hide_farm_shortcut := false
var _farm_hid_home_currency := false
var _seen_pending_village_event := ""

func _ready() -> void:
	_load_slot_positions()
	_load_village_state()
	visual_root = Node2D.new()
	visual_root.name = "VillageBuildings"
	get_parent().add_child.call_deferred(visual_root)
	_create_layers()
	# 正式村莊改為直接點地圖互動；保留建築資料與功能視窗，不建立舊建造工具列。
	_create_village_info_window()
	_create_farm_window()
	_create_carrot_counter()
	_create_construction_status()
	_refresh_all()
	# Older saves may already have completed buildings but no matching journal records.
	call_deferred("_backfill_c_building_journals")
	call_deferred("_backfill_c_village_event_journals")
	call_deferred("_show_pending_village_event")


func _load_slot_positions() -> void:
	var slot_root := get_parent().get_node_or_null("BuildingSlots")
	if slot_root == null:
		push_error("HomePage 缺少 BuildingSlots 節點")
		return
	for marker: Node in slot_root.get_children():
		if marker is Marker2D and slot_positions.size() < 5:
			slot_positions.append(marker.position)

func _show_village_event(title := "村莊事件：新的生活開始", story := "小麥 發現村裡多了幾個能停下腳步的地方。\n\n小休息亭已可建造；公告欄與胡蘿蔔農田會隨村莊進度解鎖。") -> void:
	_show_actions(title, story, "去看看", func(): pass, "稍後再看", func(): pass)

func _show_pending_village_event() -> void:
	var player := _player()
	if player == null or not player.has_pending_village_event():
		return
	var event := player.get_pending_village_event()
	if event == null or event.event_id == _seen_pending_village_event:
		return
	_seen_pending_village_event = event.event_id
	_show_actions(
		"村莊事件：%s" % event.title,
		event.description,
		"確認",
		Callable(self, "_confirm_pending_village_event").bind(event.event_id),
		"稍後再看",
		func(): _seen_pending_village_event = ""
	)

func _confirm_pending_village_event(event_id: String) -> void:
	var player := _player()
	if player == null:
		return
	var result := player.confirm_village_event(event_id)
	if result == null:
		_seen_pending_village_event = ""
		return
	_record_c_village_event(event_id)
	_sync_formal_buildings_to_view()
	_refresh_all()
	_show_message("新的建築已解鎖", "%s現在可以查看材料並選擇建造位置。" % _title(result.unlocked_building_id))

func _process(_delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	var formal_player := _player()
	if formal_player != null and formal_player.has_active_construction():
		var formal_record := formal_player.get_active_construction()
		if formal_record != null:
			states[formal_record.building_id] = BuildingState.CONSTRUCTING
			construction_end[formal_record.building_id] = formal_record.ends_at
	for building_id in construction_end.keys():
		if now >= float(construction_end[building_id]):
			# Formal constructions are completed by ConstructionManager. Older A-only
			# saves retain their existing completion path during migration.
			if formal_player != null and formal_player.get_building_state(str(building_id)) == BuildingState.CONSTRUCTING:
				continue
			states[building_id] = BuildingState.COMPLETED; built_once[building_id] = true
			construction_end.erase(building_id)
			_save_village_state()
			_refresh_all()
			_show_village_event("村莊事件：新建築完成", "%s施工完成了！\n小麥 好奇地靠近，想看看這個新地方。" % _title(building_id))
	var remaining_second := -1
	for building_id in construction_end:
		remaining_second = maxi(remaining_second, ceili(maxf(0.0, float(construction_end[building_id]) - now)))
	if remaining_second != _last_construction_second:
		_last_construction_second = remaining_second
		_refresh_visuals()
	if construction_status_label != null:
		construction_status_label.get_parent().visible = remaining_second > 0
		if remaining_second > 0:
			construction_status_label.text = "🏗 施工中：剩餘 %d 秒" % remaining_second
	var player := _player()
	if player != null:
		if player.has_pending_village_event() and _seen_pending_village_event.is_empty():
			call_deferred("_show_pending_village_event")
		var previous_rest := rest_left
		rest_left = player.get_rest_pavilion_use_remaining()
		rest_cooldown = player.get_rest_pavilion_cooldown_remaining()
		if previous_rest > 0.0 and rest_left <= 0.0:
			_show_message("休息完成", "小麥 休息得很好！\n心情 +8　體力 +3　親密度 +1")
		_refresh_rest_hint()
	if player != null:
		var previous_farm_state := farm_state
		var previous_carrots := carrots
		farm_left = player.get_farm_remaining_seconds()
		if player.is_farm_ready():
			farm_state = FarmState.READY
		elif player.has_active_growth_cycle():
			farm_state = LEGACY_FARM_SPROUT if farm_left > 30.0 else FarmState.GROWING
		else:
			farm_state = player.get_farm_state()
		carrots = player.get_carrot_amount()
		if previous_farm_state != farm_state:
			_refresh_visuals()
		if previous_carrots != carrots and carrot_label != null:
			carrot_label.text = "🥕 胡蘿蔔：%d" % carrots
	if farm_window != null and farm_window.visible:
		_layout_farm_window()
		_refresh_farm_window()

func _player() -> RabbitCharacter:
	return get_parent().get_node_or_null("Background/Player") as RabbitCharacter

func _load_village_state() -> void:
	var player := _player()
	if player == null or player.rabbit_data == null:
		return
	var saved: Dictionary = player.village_data.legacy_a_snapshot
	if not saved.is_empty():
		var imported := LegacySaveMigrator.import_week4_snapshot(player, saved)
		states = imported.states
		placements = imported.placements
		carrots = imported.carrots
		farm_state = imported.farm_state
		farm_left = imported.farm_left
		rest_left = imported.rest_left
		rest_cooldown = imported.rest_cooldown
		construction_end = imported.construction_end
		built_once = imported.built_once
		c_construction_record_ids = imported.c_construction_record_ids
		c_construction_started_at = imported.c_construction_started_at
	_sync_formal_buildings_to_view()

func _sync_formal_buildings_to_view() -> void:
	# Runtime building data is authoritative for quantity, placement and construction state.
	# The legacy snapshot remains available during the staged migration.
	var player := _player()
	if player == null or player.village_data == null:
		return
	for id in BUILDING_IDS:
		var formal_state := player.get_building_state(id)
		if formal_state == "invalid":
			continue
		states[id] = formal_state
		var raw_record: Dictionary = player.village_data.building_records.get(id, {})
		if raw_record.is_empty():
			placements.erase(id)
		else:
			var slot_id := str(raw_record.get("slot_id", ""))
			if slot_id.begins_with("Slot") and slot_id.length() >= 6:
				placements[id] = clampi(int(slot_id.trim_prefix("Slot")) - 1, 0, 8)
		if bool(player.village_data.building_interactions.get("completed_once:" + id, false)) or formal_state == BuildingState.COMPLETED:
			built_once[id] = true
	if player.has_active_construction():
		var active := player.get_active_construction()
		if active != null:
			construction_end[active.building_id] = active.ends_at

func _save_village_state() -> void:
	var player := _player()
	if player == null or player.rabbit_data == null:
		return
	# Legacy UI snapshots are read above for migration; new saves use the formal runtime data.
	player.village_data.legacy_a_snapshot = {}
	player.rabbit_data.village_data = player.village_data.to_dict()
	player.save_now()

func _create_layers() -> void:
	slot_layer = CanvasLayer.new()
	slot_layer.name = "BuildingSlotLayer"
	slot_layer.layer = 15
	add_child(slot_layer)
	modal_layer = CanvasLayer.new()
	modal_layer.name = "BuildingModalLayer"
	modal_layer.layer = 40
	add_child(modal_layer)
	cafe_layer = CanvasLayer.new()
	cafe_layer.name = "CafeSceneLayer"
	cafe_layer.layer = 80
	add_child(cafe_layer)

func _create_toolbar() -> void:
	var top_actions := get_parent().get_node_or_null("CanvasLayer/AUI/TopActions") as HBoxContainer
	if top_actions == null:
		push_error("HomePage 缺少 TopActions 容器")
	else:
		var building_button := _create_top_action_button("BuildingButton", "🏗", "建築", 190)
		building_button.pressed.connect(_toggle_build_mode)
		top_actions.add_child(building_button)
		top_actions.move_child(building_button, 0)
		village_info_button = _create_top_action_button("VillageInfoButton", "🏡", "村莊資訊", 230)
		village_info_button.pressed.connect(_open_village_info)
		top_actions.add_child(village_info_button)
		top_actions.move_child(village_info_button, 1)
	toolbar = PanelContainer.new()
	toolbar.position = Vector2(330, 885)
	toolbar.size = Vector2(1260, 165)
	toolbar.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9e9ee"), Color("#9b7650"), 22, 3, 12, Color(0, 0, 0, 0.28)))
	slot_layer.add_child(toolbar)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	toolbar.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	hint = Label.new()
	hint.text = "可建造建築｜先選擇建築，再查看詳細資訊。"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("#574b3b"))
	box.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for id in BUILDING_IDS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(230, 86)
		button.add_theme_font_size_override("font_size", 18)
		button.pressed.connect(_select_building.bind(id))
		row.add_child(button)
		card_buttons[id] = button
	_create_village_info_window()

func _create_top_action_button(node_name: String, icon_text: String, label_text: String, minimum_width: float) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(minimum_width, 64)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.text = ""
	var content := HBoxContainer.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 10)
	button.add_child(content)
	var icon := Label.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(28, 28)
	icon.text = icon_text
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 22)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(icon)
	var label := Label.new()
	label.name = "Text"
	label.text = label_text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(label)
	return button

func _toggle_build_mode() -> void:
	build_mode = not build_mode
	var journey := get_parent().get_node_or_null("LifeJourneyUI")
	if journey != null and journey.has_method("close_all"):
		journey.call("close_all")
	if not build_mode:
		selected_id = ""
		_clear_build_slots()
	_refresh_all()

func _create_village_info_window() -> void:
	village_info_window = UIComponentFactory.window_root(modal_layer, "VillageInfoWindow", 0.5)
	var card := UIComponentFactory.card(village_info_window, Vector2(600, 245), Vector2(720, 500))
	var box := UIComponentFactory.margin_vbox(card, 32, 18)
	var header := HBoxContainer.new(); box.add_child(header)
	var title := _label_for_info("村莊資訊", 30, Color("#58402b")); title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; header.add_child(title)
	var close := Button.new(); close.text = "關閉"; close.custom_minimum_size = Vector2(120, 48); close.pressed.connect(village_info_window.hide); header.add_child(close)
	village_info_body = _label_for_info("", 21, Color("#52604a")); village_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; village_info_body.size_flags_vertical = Control.SIZE_EXPAND_FILL; box.add_child(village_info_body)

func _open_village_info() -> void:
	var player := _player()
	if player == null: return
	var completed := 0
	for raw: Dictionary in player.village_data.building_records.values():
		if str(raw.get("state", "")) == BuildingState.COMPLETED: completed += 1
	var residents := player.get_resident_count() if player.has_method("get_resident_count") else 0
	var next_goal := "繼續陪小麥生活，等待新的村莊故事。"
	if not player.building_manager.is_building_completed("coffee_shop"): next_goal = "收集材料，完成咖啡廳。"
	village_info_body.text = "已完成建築　%d\n\n村莊階段　%d\n\n已入住居民　%d\n\n下一個村莊目標\n%s" % [completed, player.get_village_level(), residents, next_goal]
	build_mode = false; _refresh_all(); village_info_window.show()

func open_village_info_from_hotspot() -> bool:
	if village_info_window == null:
		return false
	_open_village_info()
	return village_info_window.visible

func open_farm_from_hotspot() -> bool:
	if _player() == null:
		return false
	_sync_formal_buildings_to_view()
	_open_farm_popup()
	return true

func hide_village_shortcut() -> void:
	if village_info_button != null:
		village_info_button.hide()

func hide_farm_shortcut() -> void:
	_hide_farm_shortcut = true
	_refresh_visuals()

func _building_detail(id: String) -> String:
	var player := _player(); var definition: BuildingData = player.get_building(id) if player != null else null
	if definition == null: return "這棟建築的資料還在整理。"
	var lines: Array[String] = [_building_description(id), "", "解鎖條件：%s" % _unlock_hint(id), "", "建造需求"]
	lines.append("金幣　%d / %d" % [player.get_coin_amount(), definition.coin_cost])
	for item_id: String in definition.material_costs:
		var need := int(definition.material_costs[item_id]); var owned := player.get_item_amount(item_id)
		lines.append("%s　%d / %d%s" % [_material_name(item_id), owned, need, "　（還缺 %d）" % (need-owned) if owned < need else ""])
	lines.append(""); lines.append("建造時間　30 秒（測試設定）")
	return "\n".join(lines)

func _building_description(id: String) -> String:
	return {"coffee_shop":"一間能讓小麥喝熱飲、幫忙與休息的小咖啡廳。","rest_pavilion":"適合在散步後停下來休息的小亭。","notice_board":"記著村莊每天消息的公告欄。","carrot_farm":"可以照顧與收成胡蘿蔔的農田。"}.get(id,"村莊的新生活角落。")
func _unlock_hint(id: String) -> String:
	if states.get(id, BuildingState.LOCKED) != BuildingState.LOCKED: return "已解鎖"
	return {
		"coffee_shop":"完成「村莊生活擴展」事件、累積 5 次活動，並持有 50 金幣與 5 根樹枝，等待咖啡師到來。",
		"rest_pavilion":"確認首次村莊事件「村莊的新角落」。",
		"notice_board":"村莊達到階段 1，並完成至少 2 次活動。",
		"carrot_farm":"村莊達到階段 2、完成至少 4 次活動，且小休息亭完工並使用 1 次。"
	}.get(id,"繼續陪小麥生活後解鎖。")
func _can_afford(id: String) -> bool:
	var player := _player(); var definition: BuildingData = player.get_building(id) if player != null else null
	if definition == null or player.get_coin_amount() < definition.coin_cost: return false
	for item_id: String in definition.material_costs:
		if player.get_item_amount(item_id) < int(definition.material_costs[item_id]): return false
	return true
func _material_name(id: String) -> String: return {"twig":"樹枝","driftwood":"漂流木","small_stone":"小石頭","leaf":"葉子"}.get(id,id)
func _label_for_info(text: String, size: int, color: Color) -> Label: var label:=Label.new(); label.text=text; label.add_theme_font_size_override("font_size",size); label.add_theme_color_override("font_color",color); return label

func _open_cafe() -> void:
	if cafe_view == null:
		cafe_view = CAFE_VIEW_SCENE.instantiate() as Control
		cafe_view.back_requested.connect(cafe_view.hide)
		cafe_view.activity_requested.connect(_start_cafe_activity)
		cafe_layer.add_child(cafe_view)
	if cafe_view.has_method("bind_player"):
		cafe_view.call("bind_player", _player())
	cafe_view.set_activity_enabled(true)
	cafe_view.show()

func _start_cafe_activity(activity_id: String) -> void:
	var player := _player()
	if player == null: return
	var result := player.start_activity(activity_id)
	if bool(result.get("ok", false)):
		if cafe_view != null and cafe_view.has_method("on_activity_started"):
			cafe_view.call("on_activity_started", activity_id)
		else:
			cafe_view.hide(); _show_message("咖啡廳活動開始", "小麥開始了新的咖啡廳活動。")
	else:
		var reason := _cafe_error_text(str(result.get("reason", "")))
		if cafe_view != null and cafe_view.visible and cafe_view.has_method("show_feedback"):
			cafe_view.call("show_feedback", reason)
		else:
			_show_message("現在無法開始", reason)

func _cafe_error_text(reason: String) -> String:
	match reason:
		"already_active": return "小麥 正在進行其他活動，等結束後再試吧！"
		"too_hungry": return "小麥 肚子有點餓了，先回去吃點東西再來吧！"
		"too_tired": return "小麥 有點累了，先安靜坐一下補充體力吧！"
		"resident_unavailable": return "等咖啡廳完工並邀請咖啡師入住後，就能一起互動囉！"
		"daily_limit": return "今天已經和咖啡師聊過好幾次了，明天再聊吧！"
		_: return reason if not reason.is_empty() else "現在暫時無法開始活動。"

func _clear_build_slots() -> void:
	for child in slot_layer.get_children():
		if child.name.begins_with("BuildSlot"):
			child.hide()
			child.queue_free()

func _create_carrot_counter() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(48, 120)
	panel.size = Vector2(190, 55)
	panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9e9e8"), Color("#b48b4f"), 22, 3, 12, Color(0, 0, 0, 0.28)))
	slot_layer.add_child(panel)
	carrot_label = Label.new()
	carrot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	carrot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	carrot_label.add_theme_font_size_override("font_size", 20)
	carrot_label.add_theme_color_override("font_color", Color("#684626"))
	panel.add_child(carrot_label)

func _create_construction_status() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(710, 52)
	panel.size = Vector2(500, 62)
	panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff8e9ee"), Color("#b48b4f"), 22, 3, 12, Color(0, 0, 0, 0.28)))
	slot_layer.add_child(panel)
	construction_status_label = Label.new()
	construction_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	construction_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	construction_status_label.add_theme_font_size_override("font_size", 19)
	construction_status_label.add_theme_color_override("font_color", Color("#674927"))
	panel.add_child(construction_status_label)
	panel.hide()
	panel.name = "ConstructionStatus"

func _select_building(id: String) -> void:
	if states[id] == BuildingState.LOCKED:
		_show_actions("%s｜尚未解鎖" % _title(id), _building_detail(id), "知道了", func(): pass, "關閉", func(): pass)
		return
	if states[id] == BuildingState.COMPLETED:
		_open_building(id)
		return
	if states[id] == BuildingState.CONSTRUCTING:
		_show_message("施工中", "%s還在施工，關閉遊戲後倒數也會繼續。" % _title(id))
		return
	_show_actions("建築詳細資訊", _building_detail(id), "選擇地點", _enter_placement.bind(id), "返回", func(): pass)

func _enter_placement(id: String) -> void:
	selected_id = id
	build_mode = true
	hint.text = "已選擇%s，請點擊地圖上發亮的空地。" % _title(id)
	_refresh_all()

func _refresh_all() -> void:
	if carrot_label != null:
		carrot_label.text = "🥕 胡蘿蔔：%d" % carrots
	if toolbar != null:
		toolbar.visible = build_mode
	for id in card_buttons:
		var b: Button = card_buttons[id]
		var state: String = states[id]
		b.text = _building_card_text(id, state)
		b.disabled = false
		if state == BuildingState.LOCKED:
			b.modulate = Color("#a9a39a")
		else:
			b.modulate = Color.WHITE
	_refresh_slots()
	_refresh_visuals()

func _building_card_text(id: String, state: String) -> String:
	if state == BuildingState.LOCKED:
		return "%s\n尚未解鎖" % _title(id)
	if state == BuildingState.CONSTRUCTING:
		return "%s\n施工中" % _title(id)
	if state == BuildingState.COMPLETED:
		return "%s\n已完工・點擊使用" % _title(id)
	return "%s\n%s" % [_title(id), "可建造" if _can_afford(id) else "材料不足"]

func _occupied_slot_indices() -> Array[int]:
	var occupied: Array[int] = []
	for index in placements.values():
		occupied.append(int(index))
	return occupied

func _refresh_slots() -> void:
	for child in slot_layer.get_children():
		if child.name.begins_with("BuildSlot"):
			child.queue_free()
	if not build_mode or selected_id.is_empty():
		return
	var occupied := _occupied_slot_indices()
	for index in slot_positions.size():
		if occupied.has(index):
			continue
		var b := Button.new()
		b.name = "BuildSlot%d" % index
		b.text = "+" if not selected_id.is_empty() else ""
		b.position = slot_positions[index]
		b.size = Vector2(180, 120)
		b.flat = true
		b.add_theme_font_size_override("font_size", 52)
		b.add_theme_color_override("font_color", Color("#fff9c9"))
		b.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color(1.0, 0.9, 0.35, 0.24), Color("#f6d45f"), 26, 3))
		b.pressed.connect(_on_slot.bind(index))
		slot_layer.add_child(b)

func _on_slot(index: int) -> void:
	if selected_id.is_empty():
		return
	var building_id := selected_id
	var detail := "會直接放回原位，不需要施工。" if built_once.get(building_id, false) else "施工測試時間：30 秒"
	_show_confirm("確認建造", "要在這塊空地建造%s嗎？\n\n%s" % [_title(building_id), detail], func(): _finish_build_at_slot(building_id, index))

func _finish_build_at_slot(building_id: String, index: int) -> void:
	if building_id == "coffee_shop":
		_place_coffee(index)
		return
	var player := _player()
	if player == null:
		return
	var placed := player.place_building(building_id, _slot_id_from_index(index))
	if not bool(placed.get("ok", false)):
		hint.text = str(placed.get("reason", "Unable to place building"))
		return
	if not built_once.get(building_id, false): construction_end[building_id] = player.get_construction_end_time()
	placements[building_id] = index
	selected_id = ""
	build_mode = false
	_refresh_slots()
	if built_once.get(building_id, false):
		states[building_id] = BuildingState.COMPLETED
		hint.text = "%s已放回原位，不需要再次施工。" % _title(building_id)
		_save_village_state()
		_refresh_all()
		return
	states[building_id] = BuildingState.CONSTRUCTING
	hint.text = "施工開始！目前顯示施工中外觀。"
	_save_village_state()
	_refresh_all()
	_show_message("施工開始", "%s正在施工中。" % _title(building_id))

func _place_coffee(index: int) -> void:
	var player := _player()
	if player == null:
		return
	var result := player.place_building("coffee_shop", _slot_id_from_index(index))
	if not bool(result.get("ok", false)):
		hint.text = str(result.get("reason", "無法放置咖啡廳"))
		return
	placements["coffee_shop"] = index
	states.coffee_shop = BuildingState.CONSTRUCTING
	selected_id = ""
	build_mode = false
	hint.text = "咖啡廳已建造，庫存變為 ×0。"
	_save_village_state()
	_refresh_all()

func _confirm_reclaim_coffee() -> void:
	_show_confirm("收回咖啡廳", "要收回咖啡廳嗎？\n收回後庫存會恢復為 ×1。", func(): _reclaim_coffee())

func _reclaim_coffee() -> void:
	var player := _player()
	if player == null:
		return
	var result := player.reclaim_building("coffee_shop")
	if not bool(result.get("ok", false)):
		hint.text = str(result.get("reason", "無法收回咖啡廳"))
		return
	placements.erase("coffee_shop")
	states.coffee_shop = BuildingState.AVAILABLE
	hint.text = "咖啡廳已收回，庫存恢復為 ×1。"
	_save_village_state()
	_refresh_all()

func _confirm_reclaim_building(id: String) -> void:
	var action := "取消施工" if states[id] == BuildingState.CONSTRUCTING else "收回建築"
	_show_confirm(action, "要%s嗎？\n%s的數量會恢復為 ×1。" % [action, _title(id)], func(): _reclaim_building(id))

func _reclaim_building(id: String) -> void:
	var player := _player()
	if player == null:
		return
	var result: Dictionary
	if states[id] == BuildingState.CONSTRUCTING:
		result = player.cancel_construction()
	else:
		result = player.reclaim_building(id)
	if not bool(result.get("ok", false)):
		hint.text = str(result.get("reason", "Unable to reclaim building"))
		return
	placements.erase(id)
	construction_end.erase(id)
	states[id] = BuildingState.AVAILABLE
	selected_id = ""
	hint.text = "%s已收回，數量恢復為 ×1。" % _title(id)
	_save_village_state()
	_refresh_all()

func _refresh_visuals() -> void:
	if visual_root == null:
		return
	for child in visual_root.get_children():
		child.queue_free()
	for id in placements:
		if id == "carrot_farm" and _hide_farm_shortcut:
			continue
		_add_building_visual(id, int(placements[id]))
	# 施工完成時間由 construction_end 與主存檔管理。

func _add_building_visual(id: String, index: int) -> void:
	if index < 0 or index >= slot_positions.size():
		return
	var root := Node2D.new()
	root.position = slot_positions[index] + Vector2(90, 60)
	root.name = id
	visual_root.add_child(root)
	var image := Sprite2D.new()
	image.texture = _texture_for(id)
	# 咖啡廳原圖是 320×220，其他建築是 1254×1254；分開縮放才能維持相近的地圖尺寸。
	image.scale = Vector2(0.8, 0.8) if id == "coffee_shop" else Vector2(0.205, 0.205)
	if id == "carrot_farm":
		if farm_state == LEGACY_FARM_SPROUT:
			image.scale = Vector2(0.16, 0.16)
			image.modulate = Color("#a7c98e")
		elif farm_state == FarmState.GROWING:
			image.scale = Vector2(0.185, 0.185)
			image.modulate = Color("#d6df91")
	root.add_child(image)
	var click := Button.new()
	click.position = Vector2(-90, -60)
	click.size = Vector2(180, 120)
	click.flat = true
	click.tooltip_text = _title(id)
	click.pressed.connect(_open_building.bind(id))
	root.add_child(click)
	var tag := Label.new()
	tag.position = Vector2(-85, 43)
	tag.size = Vector2(170, 40)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 17)
	tag.add_theme_color_override("font_color", Color.WHITE)
	tag.add_theme_color_override("font_shadow_color", Color("#4a3724"))
	tag.add_theme_constant_override("shadow_offset_x", 2)
	tag.add_theme_constant_override("shadow_offset_y", 2)
	tag.text = _construction_label(id) if states[id] == BuildingState.CONSTRUCTING else ("農田：" + {LEGACY_FARM_SPROUT:"嫩芽",FarmState.GROWING:"成長中",FarmState.READY:"可收成"}.get(farm_state, "")) if id == "carrot_farm" else _title(id)
	root.add_child(tag)

func _construction_label(id: String) -> String:
	var remaining := ceili(maxf(0.0, float(construction_end.get(id, 0.0)) - Time.get_unix_time_from_system()))
	return "施工中（%d 秒）" % remaining

func _open_building(id: String) -> void:
	if states[id] == BuildingState.CONSTRUCTING:
		_show_message("施工中", "%s尚在施工中，完成後就能使用。" % _title(id))
	elif id == "coffee_shop":
		_open_cafe()
	elif id == "rest_pavilion":
		_open_rest_popup()
	elif id == "notice_board":
		_open_notice_popup()
	elif id == "carrot_farm":
		_open_farm_popup()

func _open_rest_popup() -> void:
	var text := "小麥 可以在這裡稍作休息。\n\n效果\n心情 +8　體力 +3　親密度 +1\n\n休息 %s" % ("進行中：%.0f 秒" % rest_left if rest_left > 0 else ("冷卻中：%.0f 秒" % rest_cooldown if rest_cooldown > 0 else "可使用"))
	_show_actions("小休息亭", text, "休息 30 秒", func():
		var player := _player()
		if player == null:
			return
		var result := player.start_rest_pavilion_use()
		if not bool(result.get("ok", false)):
			_show_message("目前不能休息", "請等待休息或冷卻結束。")
		else:
			rest_left = player.get_rest_pavilion_use_remaining()
			rest_cooldown = player.get_rest_pavilion_cooldown_remaining()
			_show_message("開始休息", "小麥 正在小休息亭休息 30 秒。")
	, "取消", func(): pass)

func _refresh_rest_hint() -> void:
	if rest_left > 0.0:
		hint.text = "小麥 正在小休息亭休息：%.0f 秒" % rest_left

func _open_notice_popup() -> void:
	var player := _player()
	if player == null:
		_show_message("村莊公告欄", "公告資料暫時無法讀取。")
		return
	var notice := player.get_today_notice()
	if notice == null:
		_show_message("村莊公告欄", "今天的公告暫時無法產生，請稍後再試。")
		return
	var read_state := "已讀" if notice.is_read else "未讀"
	var first_read_text := _format_notice_time(notice.first_read_at) if notice.is_read and notice.first_read_at > 0.0 else "尚未閱讀"
	var body := "📌 今日公告\n\n%s\n\n日期：%s\n狀態：%s\n第一次閱讀：%s" % [
		notice.content,
		notice.date_key,
		read_state,
		first_read_text
	]
	var primary_text := "關閉" if notice.is_read else "知道了"
	var primary_action: Callable = func() -> void: _mark_today_notice_read(notice)
	var history_action := Callable(self, "_open_notice_history")
	_show_actions("村莊公告欄", body, primary_text, primary_action, "公告歷史", history_action)

func _mark_today_notice_read(notice: DailyNoticeRecord) -> void:
	var player := _player()
	if player == null or notice == null or notice.is_read:
		return
	if player.mark_today_notice_read():
		player.save_now()
		return
	_show_message("無法標記公告", "公告欄尚未完成，或今天的公告已經讀過。")

func _open_notice_history() -> void:
	var player := _player()
	if player == null:
		_show_message("公告歷史", "公告歷史暫時無法讀取。")
		return
	var history: Array[Dictionary] = []
	for raw: Variant in player.get_notice_history():
		if raw is Dictionary:
			history.append(raw.duplicate(true))
	if history.is_empty():
		_show_actions("公告歷史", "目前還沒有公告歷史。", "返回今日公告", func(): _open_notice_popup(), "關閉", func(): pass)
		return
	history.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("generated_at", 0.0)) > float(b.get("generated_at", 0.0))
	)
	var lines: Array[String] = []
	var shown := mini(history.size(), 5)
	for i in shown:
		var raw := history[i]
		var date_key := str(raw.get("date_key", raw.get("notice_date", "")))
		var content := str(raw.get("content", ""))
		var is_read := bool(raw.get("is_read", false))
		var first_read_at := float(raw.get("first_read_at", 0.0))
		var status := "已讀" if is_read else "未讀"
		var first_read := _format_notice_time(first_read_at) if is_read and first_read_at > 0.0 else "—"
		lines.append("%s　[%s]\n%s\n首次閱讀：%s" % [date_key, status, content, first_read])
	var body := "最近 %d 則公告\n\n%s" % [shown, "\n\n".join(lines)]
	_show_actions("公告歷史", body, "返回今日公告", func(): _open_notice_popup(), "關閉", func(): pass)

func _format_notice_time(unix_time: float) -> String:
	if unix_time <= 0.0:
		return "—"
	var d := TimeManager.get_local_datetime(unix_time)
	return "%04d/%02d/%02d %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]

func _slot_id_from_index(index: int) -> String:
	return "Slot%02d" % clampi(index + 1, 1, 9)

func _record_c_village_event(event_id: String) -> void:
	var player := _player()
	if player == null or event_id.is_empty():
		return
	var changed := false
	var entry := player.generate_village_event_journal(event_id)
	if entry != null:
		changed = true
	if player.village_data != null and not player.village_data.completed_village_event_ids.has(event_id):
		player.village_data.completed_village_event_ids.append(event_id)
		player.village_data.progress.completed_village_event_count += 1
		changed = true
	if changed:
		player.rabbit_data.village_data = player.village_data.to_dict()
		player.save_now()

func _backfill_c_village_event_journals() -> void:
	var player := _player()
	if player == null:
		return
	# Existing saves can have unlocked or completed buildings without the matching event journal.
	var event_by_building := {
		"rest_pavilion": "village_rest_pavilion_001",
		"notice_board": "village_notice_board_001",
		"carrot_farm": "village_small_farm_001"
	}
	for building_id: String in event_by_building.keys():
		var state := str(states.get(building_id, BuildingState.LOCKED))
		var was_built := bool(built_once.get(building_id, false))
		# Do not create the rest-pavilion event merely because a fresh game starts with it available.
		# Completed/constructing buildings are safe evidence that the unlock event has already happened.
		if was_built or state == BuildingState.COMPLETED or state == BuildingState.CONSTRUCTING:
			_record_c_village_event(str(event_by_building[building_id]))

func _ensure_c_construction_id(building_id: String) -> String:
	var existing := str(c_construction_record_ids.get(building_id, ""))
	if not existing.is_empty():
		return existing
	var player := _player()
	if player != null and player.village_data != null:
		for raw: Variant in player.village_data.construction_records:
			if raw is Dictionary and str(raw.get("building_id", "")) == building_id:
				var formal_id := str(raw.get("construction_record_id", ""))
				if not formal_id.is_empty():
					c_construction_record_ids[building_id] = formal_id
					return formal_id
	var record_id := "legacy_construction_%s" % building_id
	c_construction_record_ids[building_id] = record_id
	return record_id

func _has_construction_journal_for_building(building_id: String) -> bool:
	var player := _player()
	if player == null:
		return false
	for journal: JournalEntry in player.diary_manager.get_all_journals():
		if journal.building_id == building_id and journal.journal_type in ["construction", "building_complete"]:
			return true
	return false

func _backfill_c_building_journals() -> void:
	var player := _player()
	if player == null:
		return
	var changed := false
	for building_id in ["rest_pavilion", "notice_board", "carrot_farm"]:
		if not bool(built_once.get(building_id, false)):
			continue
		if _has_construction_journal_for_building(building_id):
			continue
		var record_id := _ensure_c_construction_id(building_id)
		var now := TimeManager.get_now()
		var started_at := maxf(0.0, float(c_construction_started_at.get(building_id, now)))
		c_construction_started_at[building_id] = started_at
		var slot_index := int(placements.get(building_id, 0))
		player.adopt_completed_building(building_id, _slot_id_from_index(slot_index))
		if building_id == "carrot_farm": player.start_first_growth_cycle()
		var record := ConstructionRecord.new()
		record.construction_record_id = record_id
		record.building_id = building_id
		record.slot_id = _slot_id_from_index(slot_index)
		record.started_at = started_at
		record.ends_at = now
		var start_entry := player.diary_manager.generate_construction_start_journal(record, player.rabbit_data.rabbit_name, player.get_village_level())
		var result := ConstructionResult.new()
		result.construction_record_id = record_id
		result.building_id = building_id
		result.slot_id = record.slot_id
		result.started_at = started_at
		result.completed_at = now
		result.is_first_completion = true
		var complete_entry := player.generate_construction_journal(result)
		if start_entry != null or complete_entry != null:
			changed = true
		var history := ConstructionHistoryEntry.new()
		history.construction_record_id = record_id
		history.building_id = building_id
		history.slot_id = record.slot_id
		history.started_at = started_at
		history.completed_at = now
		player.add_construction_history(history)
		player.village_history_manager.update_construction_completed(record_id, now)
		player.village_history_manager.mark_building_completed(building_id, record.slot_id, now)
	if changed:
		_save_village_state()

func _create_farm_window() -> void:
	farm_window = Control.new()
	farm_window.name = "GardenWindow"
	farm_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	farm_window.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.add_child(farm_window)

	var shade := ColorRect.new()
	shade.name = "BackdropShade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.06, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	farm_window.add_child(shade)

	farm_artwork_root = Control.new()
	farm_artwork_root.name = "ArtworkRoot"
	farm_artwork_root.size = GARDEN_BASE_SIZE
	farm_window.add_child(farm_artwork_root)

	var artwork := TextureRect.new()
	artwork.name = "Artwork"
	artwork.texture = GARDEN_UI_TEXTURE
	artwork.size = GARDEN_BASE_SIZE
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_SCALE
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	farm_artwork_root.add_child(artwork)

	_create_farm_shovel()

	_add_farm_hit_area("ReturnToVillage", Rect2(25, 18, 215, 82), _return_from_farm)
	_add_farm_hit_area("SeedTab", Rect2(1115, 20, 180, 72), func() -> void: farm_seed_panel.visible = not farm_seed_panel.visible)
	_add_farm_hit_area("FertilizerTab", Rect2(1300, 20, 180, 72), func() -> void: _show_message("肥料", "目前可以直接種植種子。作物會依照各自的生長時間成熟。"))
	_add_farm_hit_area("CatalogTab", Rect2(1485, 20, 175, 72), _open_farm_catalog)
	_load_farm_crop_textures()

	for plot_index in FarmManager.PLOT_COUNT:
		var center: Vector2 = GARDEN_PLOT_CENTERS[plot_index]
		var plot_action := _on_farm_plot_pressed.bind(plot_index)
		var plot_rect := Rect2(center - Vector2(174, 100), Vector2(348, 205))
		_add_farm_hit_area("Plot%dHitArea" % (plot_index + 1), plot_rect, plot_action)

		var crop_image := TextureRect.new()
		crop_image.name = "Plot%dCrop" % (plot_index + 1)
		crop_image.position = center - Vector2(150, 93)
		crop_image.size = Vector2(300, 174)
		crop_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crop_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crop_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crop_image.hide()
		farm_artwork_root.add_child(crop_image)
		farm_crop_images.append(crop_image)

		var badge := Button.new()
		badge.name = "Plot%dStatus" % (plot_index + 1)
		badge.position = Vector2(center.x - 133, 292)
		badge.size = Vector2(266, 98)
		badge.focus_mode = Control.FOCUS_NONE
		badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		badge.add_theme_font_size_override("font_size", 23)
		for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			badge.add_theme_color_override(color_name, Color("#4b3725"))
		badge.pressed.connect(plot_action)
		farm_artwork_root.add_child(badge)
		farm_plot_statuses.append(badge)

	_create_farm_seed_panel()
	farm_window.hide()

func _create_farm_shovel() -> void:
	farm_shovel_button = _add_farm_hit_area("GardenShovel", Rect2(1355, 370, 136, 184), _refresh_farm_window)
	farm_shovel_button.toggle_mode = true
	farm_shovel_button.tooltip_text = "鏟子｜選取後點菜圃挖除作物"
	var selected_style := UIStyleFactory.panel(Color("#f9f1d859"), Color("#879e57"), 24, 3, 3)
	farm_shovel_button.add_theme_stylebox_override("pressed", selected_style)
	farm_shovel_button.add_theme_stylebox_override("hover_pressed", selected_style)

	var ground_gradient := Gradient.new()
	ground_gradient.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	ground_gradient.colors = PackedColorArray([Color("#433b2461"), Color("#51452932"), Color("#51452900")])
	var ground_texture := GradientTexture2D.new()
	ground_texture.gradient = ground_gradient
	ground_texture.width = 64
	ground_texture.height = 32
	ground_texture.fill = GradientTexture2D.FILL_RADIAL
	ground_texture.fill_from = Vector2(0.5, 0.5)
	ground_texture.fill_to = Vector2(1.0, 0.5)

	var shadow := TextureRect.new()
	shadow.name = "ShovelGroundShadow"
	shadow.texture = ground_texture
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.position = Vector2(18, 154)
	shadow.size = Vector2(67, 24)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	farm_shovel_button.add_child(shadow)

	var artwork := TextureRect.new()
	artwork.texture = GARDEN_SHOVEL_TEXTURE
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.size = Vector2(136, 184)
	artwork.modulate = Color("#f1eddf")
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	farm_shovel_button.add_child(artwork)

func _load_farm_crop_textures() -> void:
	for crop_id: String in GARDEN_CROP_REGIONS:
		var texture := AtlasTexture.new()
		texture.atlas = GARDEN_CROP_ATLAS
		texture.region = GARDEN_CROP_REGIONS[crop_id]
		texture.filter_clip = true
		farm_crop_textures[crop_id] = texture

func _add_farm_hit_area(node_name: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(action)
	farm_artwork_root.add_child(button)
	return button

func _create_farm_seed_panel() -> void:
	farm_seed_panel = Panel.new()
	farm_seed_panel.name = "SeedSelectionPanel"
	farm_seed_panel.position = Vector2(108, 694)
	farm_seed_panel.size = Vector2(1455, 216)
	farm_seed_panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9edee"), Color("#b18a5f"), 34, 2, 8, Color(0, 0, 0, 0.18)))
	farm_artwork_root.add_child(farm_seed_panel)

	var title_tab := Panel.new()
	title_tab.name = "SeedSelectionTitleTab"
	title_tab.position = Vector2(18, -38)
	title_tab.size = Vector2(292, 72)
	title_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_tab.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff8e9f8"), Color("#b18a5f"), 28, 2, 5, Color(0, 0, 0, 0.12)))
	farm_seed_panel.add_child(title_tab)

	var title_icon := TextureRect.new()
	title_icon.position = Vector2(24, 12)
	title_icon.size = Vector2(48, 48)
	title_icon.texture = GARDEN_SPROUT_TEXTURE
	title_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_tab.add_child(title_icon)

	var title := Label.new()
	title.position = Vector2(75, 5)
	title.size = Vector2(195, 60)
	title.text = "選擇種子"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#4b3725"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_tab.add_child(title)

	var crop_ids := GARDEN_SEED_TEXTURES.keys()
	for index in crop_ids.size():
		var crop_id: String = crop_ids[index]
		var card := Button.new()
		card.name = "%sSeedCard" % crop_id.capitalize()
		card.position = Vector2(145 + index * 190, 32)
		card.size = Vector2(166, 158)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.toggle_mode = true
		var normal_style := UIStyleFactory.panel(Color("#fff7e8db"), Color("#c9aa80"), 20, 1, 4)
		var hover_style := UIStyleFactory.panel(Color("#fffaf0ed"), Color("#b79368"), 20, 2, 5)
		var selected_style := UIStyleFactory.panel(Color("#eef4cce8"), Color("#91a95f"), 20, 3, 4)
		card.add_theme_stylebox_override("normal", normal_style)
		card.add_theme_stylebox_override("hover", hover_style)
		card.add_theme_stylebox_override("pressed", selected_style)
		card.add_theme_stylebox_override("hover_pressed", selected_style)
		var icon := TextureRect.new()
		icon.position = Vector2(36, 7)
		icon.size = Vector2(94, 82)
		icon.texture = GARDEN_SEED_TEXTURES[crop_id]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)
		var label := Label.new()
		label.name = "SeedLabel"
		label.position = Vector2(7, 90)
		label.size = Vector2(152, 58)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", Color("#493726"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(label)
		card.pressed.connect(_select_farm_seed.bind(crop_id))
		farm_seed_panel.add_child(card)
		farm_seed_cards[crop_id] = card
	_select_farm_seed(farm_selected_seed)

func _select_farm_seed(crop_id: String) -> void:
	farm_selected_seed = crop_id
	farm_shovel_button.set_pressed_no_signal(false)
	for id: String in farm_seed_cards:
		var card: Button = farm_seed_cards[id]
		card.set_pressed_no_signal(id == crop_id)
	_refresh_farm_window()

func _layout_farm_window() -> void:
	if farm_artwork_root == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var scale_factor := minf(viewport_size.x / GARDEN_BASE_SIZE.x, viewport_size.y / GARDEN_BASE_SIZE.y)
	farm_artwork_root.scale = Vector2.ONE * scale_factor
	farm_artwork_root.position = (viewport_size - GARDEN_BASE_SIZE * scale_factor) * 0.5

func _open_farm_popup() -> void:
	if farm_window == null:
		return
	_close_modal()
	_layout_farm_window()
	farm_seed_panel.show()
	_refresh_farm_seed_labels()
	_refresh_farm_window()
	farm_window.show()
	_set_home_currency_for_farm(false)

func _return_from_farm() -> void:
	var navigation := get_parent().get_node_or_null("HomeMinimalUI")
	if navigation != null:
		navigation.call("switch_to_page", "village")
	_close_farm_window()

func _close_farm_window() -> void:
	if farm_window != null:
		farm_window.hide()
		farm_shovel_button.set_pressed_no_signal(false)
	_set_home_currency_for_farm(true)

func _set_home_currency_for_farm(restore: bool) -> void:
	var home_ui := get_parent().get_node_or_null("HomeMinimalUI")
	if home_ui == null:
		return
	var currency := home_ui.get("coin_label") as CanvasItem
	if currency == null:
		return
	if restore:
		if _farm_hid_home_currency:
			currency.visible = str(home_ui.get("selected_page")) == "home"
			_farm_hid_home_currency = false
	elif currency.visible:
		currency.hide()
		_farm_hid_home_currency = true

func _refresh_farm_window() -> void:
	var player := _player()
	if player == null:
		return
	var manager := player.farm_manager
	for plot_index in FarmManager.PLOT_COUNT:
		var plot_state := manager.get_plot_state(plot_index)
		var crop_id := manager.get_plot_crop_id(plot_index)
		var crop_image := farm_crop_images[plot_index]
		crop_image.visible = not crop_id.is_empty()
		if crop_image.visible:
			crop_image.texture = farm_crop_textures[crop_id]
		var badge := farm_plot_statuses[plot_index]
		var text := "空菜圃\n點擊種植%s" % FarmCycleData.CROP_NAMES[farm_selected_seed]
		match plot_state:
			FarmState.GROWING:
				text = "%s生長中\n%s" % [FarmCycleData.CROP_NAMES[crop_id], _format_farm_time(manager.get_plot_remaining_seconds(plot_index))]
			FarmState.READY:
				text = "%s已成熟\n點擊收成！" % FarmCycleData.CROP_NAMES[crop_id]
		if farm_shovel_button.button_pressed:
			match plot_state:
				FarmState.GROWING:
					text = "%s生長中\n點擊挖除" % FarmCycleData.CROP_NAMES[crop_id]
				FarmState.READY:
					text = "%s已成熟\n收起鏟子後收成" % FarmCycleData.CROP_NAMES[crop_id]
				_:
					text = "空菜圃\n沒有作物可挖除"
		if badge.text != text:
			badge.text = text
		if badge.get_meta("plot_state", "") != plot_state:
			badge.set_meta("plot_state", plot_state)
			var background := Color("#f5edc9") if plot_state == FarmState.READY else Color("#f9f1d8")
			var outline := Color("#83965a") if plot_state == FarmState.GROWING else Color("#b28a58")
			badge.add_theme_stylebox_override("normal", UIStyleFactory.panel(background, outline, 38, 3, 5, Color(0, 0, 0, 0.16)))
			badge.add_theme_stylebox_override("hover", UIStyleFactory.panel(background.lightened(0.16), outline, 38, 3, 5))
			badge.add_theme_stylebox_override("pressed", badge.get_theme_stylebox("hover"))

func _refresh_farm_seed_labels() -> void:
	var player := _player()
	if player == null:
		return
	for crop_id: String in farm_seed_cards:
		var label := (farm_seed_cards[crop_id] as Button).get_node("SeedLabel") as Label
		label.text = "%s\n%s" % [FarmCycleData.CROP_NAMES[crop_id], _format_farm_time(player.farm_manager.get_growth_seconds(crop_id))]

func _open_farm_catalog() -> void:
	var player := _player()
	if player == null:
		return
	var lines := PackedStringArray()
	for crop_id: String in GARDEN_SEED_TEXTURES:
		lines.append("%s　%s　持有 %d" % [FarmCycleData.CROP_NAMES[crop_id], _format_farm_time(player.farm_manager.get_growth_seconds(crop_id)), player.get_item_amount(crop_id)])
	_show_message("小菜園圖鑑", "\n".join(lines))

func _format_farm_time(seconds: float) -> String:
	var total := maxi(0, ceili(seconds))
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	var secs := total % 60
	if hours > 0:
		return "%d 小時" % hours if minutes == 0 and secs == 0 else "%d 小時 %02d 分" % [hours, minutes]
	if secs == 0 and minutes > 0:
		return "%d 分鐘" % minutes
	return "%d 分 %02d 秒" % [minutes, secs]

func _plant_farm_plot(player: RabbitCharacter, plot_index: int) -> void:
	if not player.building_manager.is_building_completed("carrot_farm"):
		_sync_formal_buildings_to_view()
		var farm_slot := _slot_id_from_index(int(placements.get("carrot_farm", 0)))
		if not player.adopt_completed_building("carrot_farm", farm_slot):
			_show_message("目前不能種植", "小菜園尚未準備完成，請稍後再試。")
			return
		_sync_formal_buildings_to_view()
	var result := player.farm_manager.start_growth_cycle_for_plot(plot_index, farm_selected_seed)
	if bool(result.get("ok", false)):
		player.save_now()
		_refresh_farm_window()
	else:
		_show_message("目前不能種植", str(result.get("reason", "請稍後再試。")))

func _on_farm_plot_pressed(plot_index: int) -> void:
	var player := _player()
	if player == null:
		return
	var manager := player.farm_manager
	if farm_shovel_button.button_pressed:
		if manager.get_plot_state(plot_index) == FarmState.GROWING:
			var crop_name: String = FarmCycleData.CROP_NAMES[manager.get_plot_crop_id(plot_index)]
			_show_confirm("挖除%s？" % crop_name, "確認後，這塊菜圃就能重新種植。挖除的作物無法收成。", _clear_farm_plot.bind(plot_index))
		return
	match manager.get_plot_state(plot_index):
		FarmState.READY:
			_harvest_farm_from_window(plot_index)
		FarmState.GROWING:
			var crop_name: String = FarmCycleData.CROP_NAMES[manager.get_plot_crop_id(plot_index)]
			_show_message("%s正在生長" % crop_name, "這塊土地剩餘：%s" % _format_farm_time(manager.get_plot_remaining_seconds(plot_index)))
		FarmState.IDLE, FarmState.LOCKED:
			_plant_farm_plot(player, plot_index)

func _clear_farm_plot(plot_index: int) -> void:
	var player := _player()
	if player == null:
		return
	farm_shovel_button.set_pressed_no_signal(false)
	if player.farm_manager.clear_growing_plot(plot_index):
		player.save_now()
		_refresh_all()
	else:
		_show_message("目前不能挖除", "鏟子只能挖除還在生長的作物。")
	_refresh_farm_window()

func _harvest_farm_from_window(plot_index := -1) -> void:
	var player := _player()
	var result := player.farm_manager.harvest_plot(plot_index) if player != null and plot_index >= 0 else (player.harvest_carrots() if player != null else null)
	if result == null:
		_show_message("目前不能收成", "農田尚未成熟，請稍後再試。")
		return
	carrots = player.get_carrot_amount()
	farm_state = player.get_farm_state()
	farm_left = player.get_farm_remaining_seconds()
	player.save_now()
	_refresh_all()
	_refresh_farm_window()



func _show_message(title: String, body: String) -> void:
	_show_actions(title, body, "知道了", func(): pass, "", func(): pass)

func _show_confirm(title: String, body: String, confirmed: Callable) -> void:
	_show_actions(title, body, "確認", confirmed, "取消", func(): pass)

func _show_actions(title: String, body: String, primary: String, primary_action: Callable, secondary: String, secondary_action: Callable) -> void:
	UIModalPresenter.show_actions(modal_layer, title, body, primary, primary_action, secondary, secondary_action, PAVILION_TEXTURE)

func _close_modal() -> void:
	UIModalPresenter.close(modal_layer)
	_close_farm_window()

func _title(id: String) -> String:
	return BUILDING_TITLES.get(id, id)

func _texture_for(id: String) -> Texture2D:
	match id:
		"coffee_shop": return COFFEE_TEXTURE
		"notice_board": return BOARD_TEXTURE
		"carrot_farm": return FARM_TEXTURE
		_: return PAVILION_TEXTURE
