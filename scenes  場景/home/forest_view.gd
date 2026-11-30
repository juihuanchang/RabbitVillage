extends Node2D

signal hotspot_activated(interaction_id: String)

const FOREST_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/backgrounds 背景圖/forest_main.png")
const TREE_HOLLOW_FROG_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrogTreeHollow.png")
const NAVIGATION := [
	["home", Rect2(726, 8, 72, 56)],
	["village", Rect2(802, 8, 66, 56)],
	["diary", Rect2(874, 8, 56, 56)],
]
const HOTSPOT_RECTS := {
	"back_village": Rect2(80, 180, 108, 78),
	"tree_hollow": Rect2(700, 212, 265, 122),
	"squirrel": Rect2(320, 158, 46, 56),
	"mushrooms": Rect2(880, 298, 74, 60),
	"forest_puddle": Rect2(732, 392, 200, 74),
}
const HOLLOW_FROG_LOCAL_POS := Vector2(279.0, -3.0)
const HOLLOW_FROG_BASE_SCALE := Vector2(0.268, 0.268)
const HOLLOW_HIDE_DURATION := 7.5
const HOLLOW_LOOP_TEXTS := ["躲在幸運草後面偷看…", "樹洞裡好安靜好舒服…", "探出小腦袋觀察森林…"]

@onready var host: Node = get_parent()
@onready var player: RabbitCharacter = host.get_node("Background/Player") as RabbitCharacter

var artwork: Sprite2D
var hollow_frog_sprite: Sprite2D
var info_layer: CanvasLayer
var hollow_bubble: PanelContainer
var hollow_bubble_label: Label
var hollow_bubble_tween: Tween
var hollow_frog_tween: Tween
var navigation_buttons: Dictionary = {}
var hotspot_buttons: Dictionary = {}
var active := false
var hollow_hiding := false
var _hollow_elapsed := 0.0
var _hollow_bubble_elapsed := 0.0
var _hollow_loop_index := 0

func _ready() -> void:
	z_index = -4
	_create_artwork()
	_create_hollow_frog()
	_create_info_layer()
	_create_hollow_bubble()
	_create_navigation()
	_create_hotspots()
	set_page_active(false)

func _process(delta: float) -> void:
	if not active or not hollow_hiding:
		return
	_hollow_elapsed += delta
	_hollow_bubble_elapsed += delta
	if _hollow_bubble_elapsed >= 2.5 and _hollow_elapsed < HOLLOW_HIDE_DURATION - 1.0:
		_hollow_bubble_elapsed = 0.0
		_show_hollow_bubble(HOLLOW_LOOP_TEXTS[_hollow_loop_index % HOLLOW_LOOP_TEXTS.size()])
		_hollow_loop_index += 1
	if _hollow_elapsed >= HOLLOW_HIDE_DURATION:
		_finish_tree_hollow_hide(true)

func _create_artwork() -> void:
	artwork = Sprite2D.new()
	artwork.name = "Artwork"
	artwork.texture = FOREST_TEXTURE
	artwork.position = Vector2(960, 540)
	var tex_size := FOREST_TEXTURE.get_size()
	if tex_size.x > 0.0 and tex_size.y > 0.0:
		artwork.scale = Vector2(1920.0 / tex_size.x, 1080.0 / tex_size.y)
	add_child(artwork)

func _create_hollow_frog() -> void:
	hollow_frog_sprite = Sprite2D.new()
	hollow_frog_sprite.name = "TreeHollowFrog"
	hollow_frog_sprite.texture = TREE_HOLLOW_FROG_TEXTURE
	hollow_frog_sprite.position = HOLLOW_FROG_LOCAL_POS
	hollow_frog_sprite.scale = HOLLOW_FROG_BASE_SCALE
	hollow_frog_sprite.visible = false
	artwork.add_child(hollow_frog_sprite)

func _create_info_layer() -> void:
	info_layer = CanvasLayer.new()
	info_layer.name = "ForestModalLayer"
	info_layer.layer = 150
	add_child(info_layer)

func _create_hollow_bubble() -> void:
	hollow_bubble = PanelContainer.new()
	hollow_bubble.name = "ForestHollowBubble"
	hollow_bubble.z_index = 10
	hollow_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hollow_bubble.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0f2"), Color("#b89559"), 14, 2, 4))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	hollow_bubble.add_child(margin)
	hollow_bubble_label = Label.new()
	hollow_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hollow_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hollow_bubble_label.add_theme_font_size_override("font_size", 18)
	hollow_bubble_label.add_theme_color_override("font_color", Color("#4e3c2c"))
	margin.add_child(hollow_bubble_label)
	hollow_bubble.hide()
	add_child(hollow_bubble)

func _create_navigation() -> void:
	var image_half := artwork.texture.get_size() * 0.5
	for spec: Array in NAVIGATION:
		var key: String = spec[0]
		var rect: Rect2 = spec[1]
		var button := _transparent_button("%sForestNavButton" % key.capitalize(), rect, image_half)
		button.pressed.connect(_on_navigation.bind(key))
		navigation_buttons[key] = button

func _create_hotspots() -> void:
	var image_half := artwork.texture.get_size() * 0.5
	var tooltips := {
		"back_village": "返回村莊",
		"tree_hollow": "查看樹洞（鑽進樹洞／森林活動）",
		"squirrel": "樹上的小松鼠",
		"mushrooms": "森林小蘑菇",
		"forest_puddle": "森林小水窪",
	}
	for interaction_id: String in HOTSPOT_RECTS:
		var rect: Rect2 = HOTSPOT_RECTS[interaction_id]
		var button := _transparent_button("%sHotspotButton" % interaction_id.capitalize(), rect, image_half)
		button.tooltip_text = str(tooltips.get(interaction_id, ""))
		button.pressed.connect(activate_hotspot.bind(interaction_id))
		hotspot_buttons[interaction_id] = button

func _transparent_button(node_name: String, rect: Rect2, image_half: Vector2) -> Button:
	var button := Button.new()
	button.name = node_name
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
	if not enabled:
		_reset_tree_hollow_hide()
		if info_layer != null:
			UIModalPresenter.close(info_layer)
	for button: Button in navigation_buttons.values():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	for button: Button in hotspot_buttons.values():
		button.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func _on_navigation(page: String) -> void:
	if not active or _has_blocking_ui():
		return
	var minimal := host.get_node_or_null("HomeMinimalUI")
	if minimal == null:
		return
	if page == "diary":
		minimal.call("toggle_menu", "diary")
	else:
		minimal.call("switch_to_page", page)

func activate_hotspot(interaction_id: String) -> bool:
	if not active or not hotspot_buttons.has(interaction_id) or _has_blocking_ui():
		return false
	var opened := false
	match interaction_id:
		"back_village":
			opened = bool(host.get_node("HomeMinimalUI").call("switch_to_page", "village"))
		"tree_hollow":
			if hollow_hiding:
				_finish_tree_hollow_hide(false)
			else:
				_start_tree_hollow_hide()
			opened = true
		"squirrel":
			UIModalPresenter.show_actions(
				info_layer,
				"樹上的小松鼠",
				"一隻圓滾滾的小松鼠正從樹幹後探出頭好奇地看著你！\n\n也許帶小麥在森林散步時，會再次遇見牠喔。",
				"去森林散步",
				func() -> void: _start_forest_activity("forest_walk"),
				"揮揮手",
				func() -> void: pass
			)
			opened = true
		"mushrooms":
			UIModalPresenter.show_actions(
				info_layer,
				"森林小蘑菇",
				"大樹洞旁長出兩朵可愛的小蘑菇，散發著淡淡的泥土與青草香。\n\n想在森林裡四處逛逛嗎？",
				"森林活動",
				func() -> void: _open_forest_activities(),
				"再看看",
				func() -> void: pass
			)
			opened = true
		"forest_puddle":
			UIModalPresenter.show_actions(
				info_layer,
				"森林小水窪",
				"陽光透過樹葉灑在清澈的小水窪上，水面映著藍天與白雲。\n\n要不要讓小麥去森林裡探索看看呢？",
				"森林探索",
				func() -> void: _start_forest_activity("forest_explore"),
				"再看看",
				func() -> void: pass
			)
			opened = true
	if opened:
		hotspot_activated.emit(interaction_id)
	return opened

func _start_tree_hollow_hide() -> void:
	if player != null and (player.rabbit_data == null or player.rabbit_data.is_away or player.activity_manager.has_active_activity()):
		if host.has_method("_show_toast"):
			host.call("_show_toast", "小麥 現在正在忙，等牠空閒再來鑽樹洞吧。")
		return
	hollow_hiding = true
	_hollow_elapsed = 0.0
	_hollow_bubble_elapsed = 0.0
	_hollow_loop_index = 0
	if hollow_frog_tween != null:
		hollow_frog_tween.kill()
		hollow_frog_tween = null
	hollow_frog_sprite.position = HOLLOW_FROG_LOCAL_POS + Vector2(0.0, 2.0)
	hollow_frog_sprite.scale = HOLLOW_FROG_BASE_SCALE * 0.92
	hollow_frog_sprite.modulate = Color(1.0, 1.0, 1.0, 0.0)
	hollow_frog_sprite.visible = true
	hollow_frog_tween = create_tween()
	hollow_frog_tween.tween_property(hollow_frog_sprite, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	hollow_frog_tween.parallel().tween_property(hollow_frog_sprite, "scale", HOLLOW_FROG_BASE_SCALE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hollow_frog_tween.parallel().tween_property(hollow_frog_sprite, "position", HOLLOW_FROG_LOCAL_POS, 0.28).set_trans(Tween.TRANS_SINE)
	hollow_frog_tween.tween_callback(func() -> void:
		if not hollow_hiding or not is_instance_valid(hollow_frog_sprite):
			return
		hollow_frog_tween = create_tween().set_loops()
		hollow_frog_tween.tween_property(hollow_frog_sprite, "scale", HOLLOW_FROG_BASE_SCALE * Vector2(1.02, 0.98), 1.2).set_trans(Tween.TRANS_SINE)
		hollow_frog_tween.tween_property(hollow_frog_sprite, "scale", HOLLOW_FROG_BASE_SCALE, 1.2).set_trans(Tween.TRANS_SINE)
	)
	_show_hollow_bubble("鑽進暖呼呼的樹洞了…")

func _finish_tree_hollow_hide(completed: bool) -> void:
	if not hollow_hiding:
		return
	hollow_hiding = false
	if hollow_frog_tween != null:
		hollow_frog_tween.kill()
		hollow_frog_tween = null
	hollow_frog_tween = create_tween()
	hollow_frog_tween.tween_property(hollow_frog_sprite, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	hollow_frog_tween.tween_callback(func() -> void:
		if is_instance_valid(hollow_frog_sprite):
			hollow_frog_sprite.visible = false
	)
	if completed and player != null and player.rabbit_data != null:
		player.rabbit_data.mood += 6
		player.rabbit_data.energy += 4
		player.rabbit_status_changed.emit(player.rabbit_data)
		player.save_now()
		_show_hollow_bubble("從樹洞探出頭來了！心情 +6  體力 +4")
	else:
		_show_hollow_bubble("從樹洞裡鑽出來了！")

func _reset_tree_hollow_hide() -> void:
	hollow_hiding = false
	_hollow_elapsed = 0.0
	_hollow_bubble_elapsed = 0.0
	if hollow_frog_tween != null:
		hollow_frog_tween.kill()
		hollow_frog_tween = null
	if hollow_bubble_tween != null:
		hollow_bubble_tween.kill()
		hollow_bubble_tween = null
	if is_instance_valid(hollow_frog_sprite):
		hollow_frog_sprite.visible = false
	if is_instance_valid(hollow_bubble):
		hollow_bubble.hide()

func _show_hollow_bubble(text: String) -> void:
	if not is_instance_valid(hollow_bubble) or not is_instance_valid(hollow_bubble_label):
		return
	if hollow_bubble_tween != null:
		hollow_bubble_tween.kill()
		hollow_bubble_tween = null
	hollow_bubble_label.text = text
	hollow_bubble.reset_size()
	var bubble_size := hollow_bubble.get_combined_minimum_size()
	var anchor := artwork.to_global(HOLLOW_FROG_LOCAL_POS) + Vector2(0.0, -110.0)
	var start_pos := Vector2(anchor.x - bubble_size.x * 0.5, anchor.y)
	hollow_bubble.position = start_pos + Vector2(0.0, 10.0)
	hollow_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	hollow_bubble.show()
	hollow_bubble_tween = create_tween()
	hollow_bubble_tween.tween_property(hollow_bubble, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE)
	hollow_bubble_tween.parallel().tween_property(hollow_bubble, "position:y", start_pos.y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hollow_bubble_tween.tween_interval(1.1)
	hollow_bubble_tween.tween_property(hollow_bubble, "position:y", start_pos.y - 14.0, 0.35).set_trans(Tween.TRANS_SINE)
	hollow_bubble_tween.parallel().tween_property(hollow_bubble, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	hollow_bubble_tween.tween_callback(hollow_bubble.hide)

func _open_forest_activities() -> bool:
	if player != null and player.activity_manager.has_active_activity():
		if host.has_method("_show_toast"):
			host.call("_show_toast", "小麥 已經在進行其他活動了。")
		return true
	host.get_node("HomeActivityUI").call("_open_location", "forest")
	return true

func _start_forest_activity(activity_id: String) -> void:
	host.call("_open_activity_popup", activity_id)

func _has_blocking_ui() -> bool:
	var book := host.get_node_or_null("JournalBookUI")
	if book != null and bool(book.call("is_open")):
		return true
	var room := host.get_node_or_null("Background/RoomHotspots")
	return room != null and bool(room.call("_has_blocking_ui"))
