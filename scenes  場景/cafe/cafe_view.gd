class_name CafeView
extends Control

signal back_requested
signal activity_requested(activity_id: String)

const CAFE_BG_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/backgrounds 背景圖/cafe_interior.png")
const FROG_IDLE_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrog.png")
const FROG_HOP_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrogHop.png")
const FROG_ACTIONS_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrogActions.png")

const FROG_ACTION_REGIONS := {
	&"flatten": Rect2(0, 0, 520, 390),
	&"peek": Rect2(520, 0, 520, 390),
	&"curl": Rect2(0, 390, 520, 390),
	&"daydream": Rect2(520, 390, 520, 390),
}
const FROG_HOP_REGIONS := [
	Rect2(22, 92, 520, 390),
	Rect2(534, 92, 520, 390),
	Rect2(1016, 92, 520, 390),
	Rect2(54, 542, 520, 390),
	Rect2(580, 542, 520, 390),
	Rect2(1016, 542, 520, 390),
]

const ACTIVITY_ORDER := ["cafe_hot_drink", "cafe_help_serve", "cafe_relax", "cafe_chat"]
const ACTIVITY_DATA := {
	"cafe_hot_drink": {
		"name": "喝熱飲",
		"tab": "☕ 喝熱飲",
		"description": "小麥 在陽光灑落的窗邊慢慢喝一杯暖呼呼的熱飲。",
		"duration": 30,
		"need": "不消耗體力",
		"result": "心情 +8　咖啡廳經驗 +8",
		"spot": "window_seat",
		"pose": &"daydream",
		"flip_h": false,
		"select_bubble": "窗邊曬太陽喝熱飲最舒服了…",
		"active_bubbles": ["熱熱的香氣飄上來了…", "呼——小心吹涼再喝一口…", "看著窗外的村莊慢慢發呆…"],
		"done_bubble": "喝完暖呼呼的熱飲了！心情 +8 ✨",
	},
	"cafe_help_serve": {
		"name": "幫忙端飲料",
		"tab": "🍰 幫忙端飲料",
		"description": "小麥 在木頭吧台旁幫忙咖啡師把熱飲和點心送到桌邊。",
		"duration": 45,
		"need": "體力至少 8（需咖啡師入住）",
		"result": "體力 -8　心情 +5　金幣 +10　咖啡廳經驗 +12",
		"spot": "counter",
		"pose": &"peek",
		"flip_h": true,
		"select_bubble": "哇～吧台有剛出爐的可頌和馬芬！",
		"active_bubbles": ["小心端穩不灑出來…", "這杯是現沖熱拿鐵喔！", "咖啡師說我幫了大忙♪"],
		"done_bubble": "幫忙端完飲料囉！金幣 +10 🪙",
	},
	"cafe_relax": {
		"name": "安靜坐一下",
		"tab": "🛋️ 安靜坐一下",
		"description": "窩在角落的格紋軟墊上，聽著杯盤輕響放空休息。",
		"duration": 30,
		"need": "無",
		"result": "體力 +12　心情 +10　咖啡廳經驗 +5",
		"spot": "cushion",
		"pose": &"flatten",
		"flip_h": false,
		"select_bubble": "軟綿綿的格紋抱枕…好想趴扁…",
		"active_bubbles": ["Zzz… 好舒服…", "聽著杯盤輕輕碰撞的聲音…", "變成一顆軟綿綿小饅頭…"],
		"done_bubble": "休息得好飽滿～ 體力 +12  心情 +10",
	},
	"cafe_chat": {
		"name": "咖啡師聊天",
		"tab": "💬 咖啡師聊天",
		"description": "靠在吧台邊和咖啡師聊聊今天村莊裡發生的大小事。",
		"duration": 25,
		"need": "每日最多 3 次（需咖啡師入住）",
		"result": "心情 +3　關係 +3　社交經驗 +2",
		"spot": "counter",
		"pose": &"peek",
		"flip_h": true,
		"select_bubble": "咖啡師今天沖的是什麼豆子呢？",
		"active_bubbles": ["和咖啡師聊村莊的新鮮事…", "原來拉花要這樣轉圈圈！", "咖啡師笑得好溫柔呀♪"],
		"done_bubble": "和咖啡師聊得好開心！關係 +3 ☕",
	},
}

const SPOT_POSITIONS := {
	"floor": Vector2(730.0, 815.0),
	"counter": Vector2(855.0, 775.0),
	"window_seat": Vector2(1118.0, 662.0),
	"cushion": Vector2(1675.0, 788.0),
}
const SPOT_SCALES := {
	"floor": Vector2(175.0, 132.0),
	"counter": Vector2(168.0, 126.0),
	"window_seat": Vector2(142.0, 108.0),
	"cushion": Vector2(168.0, 126.0),
}

const HOTSPOT_DEFS := [
	{"id": "back_village", "rect": Rect2(105, 190, 310, 620), "tooltip": "推開木門返回村莊", "label": "回村莊"},
	{"id": "cafe_help_serve", "rect": Rect2(435, 250, 560, 540), "tooltip": "咖啡吧台（幫忙端飲料／與咖啡師互動）", "label": "咖啡吧台"},
	{"id": "cafe_hot_drink", "rect": Rect2(1030, 545, 415, 265), "tooltip": "窗邊座位（喝熱飲）", "label": "窗邊座位"},
	{"id": "cafe_relax", "rect": Rect2(1470, 745, 380, 210), "tooltip": "角落軟墊（安靜坐一下）", "label": "角落軟墊"},
]

const POKE_BUBBLES := [
	"這裡有好香的烘焙咖啡味…",
	"想配一塊剛烤好的奶油餅乾～",
	"陽光從格子窗照進來暖呼呼的！",
	"咕啾～這裡好安靜好喜歡",
	"聽說今天特調是蜂蜜熱牛奶♪",
]

var activity_buttons: Dictionary = {}
var detail_title: Label
var detail_body: Label
var start_button: Button
var selected_activity_id := "cafe_hot_drink"
var experience_hint: Label

var _player: RabbitCharacter
var _coin_label: Label
var _barista_badge: Label
var _progress_box: VBoxContainer
var _progress_label: Label
var _progress_bar: ProgressBar
var _detail_box: VBoxContainer
var _hover_hint_panel: PanelContainer
var _hover_hint_label: Label

var _frog_button: Button
var _frog_sprite: TextureRect
var _frog_bubble: PanelContainer
var _frog_bubble_label: Label
var _frog_action_textures: Dictionary = {}
var _frog_hop_frames: Array[AtlasTexture] = []
var _frog_spot := "floor"
var _frog_base_pos := Vector2(730.0, 815.0)
var _frog_base_size := Vector2(175.0, 132.0)
var _frog_hop_tween: Tween
var _frog_breath_tween: Tween
var _frog_bubble_tween: Tween
var _steam_labels: Array[Label] = []
var _steam_tweens: Array[Tween] = []

var _external_enabled := true
var _active_bubble_timer := 0.0
var _active_bubble_index := 0
var _last_poke_msec := 0
var _tracked_cafe_activity_id := ""
var _bound_signals := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_prepare_action_textures()
	_build_interface()
	_select_activity(selected_activity_id, false)
	_place_frog_at_spot("floor", &"", false, false)
	_start_steam_animation()
	visibility_changed.connect(_on_visibility_changed)


func _process(delta: float) -> void:
	if not visible or _player == null or _player.activity_manager == null:
		return
	var active := _player.activity_manager.get_current_activity()
	if active != null and not active.is_completed:
		var act_id := active.activity.activity_id
		var remaining := active.get_remaining_seconds(TimeManager.get_now())
		var total := maxf(1.0, active.activity.duration_seconds)
		var pct := clampf((1.0 - remaining / total) * 100.0, 0.0, 100.0)
		_update_running_ui(act_id, remaining, pct)
		if ACTIVITY_DATA.has(act_id):
			_tracked_cafe_activity_id = act_id
			_active_bubble_timer += delta
			if _active_bubble_timer >= 4.5 and remaining > 2.0:
				_active_bubble_timer = 0.0
				var bubbles: Array = ACTIVITY_DATA[act_id].get("active_bubbles", [])
				if not bubbles.is_empty():
					_show_frog_bubble(str(bubbles[_active_bubble_index % bubbles.size()]))
					_active_bubble_index += 1
	elif not _tracked_cafe_activity_id.is_empty():
		var finished_id := _tracked_cafe_activity_id
		_tracked_cafe_activity_id = ""
		_refresh_from_player()
		var done_text := str(ACTIVITY_DATA.get(finished_id, {}).get("done_bubble", "咖啡廳活動完成囉！✨"))
		_play_happy_bounce()
		_show_frog_bubble(done_text, 2.8)


func bind_player(p: RabbitCharacter) -> void:
	if _player == p and _bound_signals:
		refresh_state()
		return
	_player = p
	if _player != null and not _bound_signals:
		_bound_signals = true
		if _player.currency_manager != null and not _player.currency_manager.currency_changed.is_connected(_on_currency_changed):
			_player.currency_manager.currency_changed.connect(_on_currency_changed)
		if _player.activity_manager != null and not _player.activity_manager.activity_completed.is_connected(_on_activity_completed):
			_player.activity_manager.activity_completed.connect(_on_activity_completed)
	refresh_state()


func refresh_state() -> void:
	_refresh_from_player()


func set_activity_enabled(enabled: bool) -> void:
	_external_enabled = enabled
	_apply_button_states()


func set_experience_hint(text: String) -> void:
	if experience_hint != null:
		experience_hint.text = text


func show_feedback(message: String) -> void:
	_show_frog_bubble(message, 2.6)


func on_activity_started(activity_id: String) -> void:
	_tracked_cafe_activity_id = activity_id
	_active_bubble_timer = 0.0
	_active_bubble_index = 0
	var data: Dictionary = ACTIVITY_DATA.get(activity_id, {})
	if not data.is_empty():
		selected_activity_id = activity_id
		var spot := str(data.get("spot", "floor"))
		var pose: StringName = data.get("pose", &"daydream")
		var flip := bool(data.get("flip_h", false))
		_place_frog_at_spot(spot, pose, flip, true)
		var bubbles: Array = data.get("active_bubbles", [])
		if not bubbles.is_empty():
			_show_frog_bubble(str(bubbles[0]), 2.4)
			_active_bubble_index = 1
	_refresh_from_player()


func _prepare_action_textures() -> void:
	for pose_key: StringName in FROG_ACTION_REGIONS:
		var atlas := AtlasTexture.new()
		atlas.atlas = FROG_ACTIONS_TEXTURE
		atlas.region = FROG_ACTION_REGIONS[pose_key]
		_frog_action_textures[pose_key] = atlas
	_frog_hop_frames.clear()
	for region: Rect2 in FROG_HOP_REGIONS:
		var hop_atlas := AtlasTexture.new()
		hop_atlas.atlas = FROG_HOP_TEXTURE
		hop_atlas.region = region
		_frog_hop_frames.append(hop_atlas)


func _build_interface() -> void:
	# Full-screen hand-drawn watercolor Café interior
	var bg := TextureRect.new()
	bg.name = "CafeInteriorArt"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.texture = CAFE_BG_TEXTURE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Door wooden plaque label ("村莊") matching cottage art direction
	var door_plaque_label := _label("村莊", 28, Color("#563a24"))
	door_plaque_label.position = Vector2(208, 392)
	door_plaque_label.size = Vector2(112, 70)
	door_plaque_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_plaque_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	door_plaque_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(door_plaque_label)

	# Rising gentle warm steam above the window table mug
	for i in 3:
		var steam := _label("〜", 26, Color(1.0, 0.98, 0.92, 0.72))
		steam.position = Vector2(1224.0 + float(i) * 14.0, 545.0)
		steam.rotation = -PI * 0.5
		steam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(steam)
		_steam_labels.append(steam)

	# Interactive world hotspots directly on the artwork
	var hotspot_layer := Control.new()
	hotspot_layer.name = "CafeHotspots"
	hotspot_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hotspot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hotspot_layer)
	for spec: Dictionary in HOTSPOT_DEFS:
		var btn := Button.new()
		btn.name = "Hotspot_%s" % str(spec.id)
		var rect: Rect2 = spec.rect
		btn.position = rect.position
		btn.size = rect.size
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var spot_id := str(spec.id)
		var spot_label := str(spec.label)
		btn.pressed.connect(_on_hotspot_pressed.bind(spot_id))
		btn.mouse_entered.connect(_show_hover_hint.bind(spot_label, rect))
		btn.mouse_exited.connect(_hide_hover_hint)
		hotspot_layer.add_child(btn)

	# Subtle floating hover tag for world hotspots
	_hover_hint_panel = PanelContainer.new()
	_hover_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_hint_panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0eb"), Color("#b89559"), 14, 2, 4))
	var hover_margin := _margin(_hover_hint_panel, 10, 6)
	_hover_hint_label = _label("", 17, Color("#563d2b"))
	_hover_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_margin.add_child(_hover_hint_label)
	_hover_hint_panel.hide()
	add_child(_hover_hint_panel)

	# Animated Mantou Frog (小麥) right inside the café!
	_frog_sprite = TextureRect.new()
	_frog_sprite.name = "CafeFrogSprite"
	_frog_sprite.texture = FROG_IDLE_TEXTURE
	_frog_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frog_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_frog_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frog_sprite)

	_frog_button = Button.new()
	_frog_button.name = "CafeFrogPokeButton"
	_frog_button.focus_mode = Control.FOCUS_NONE
	_frog_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_frog_button.tooltip_text = "輕輕戳一下小麥"
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_frog_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_frog_button.pressed.connect(_on_frog_poked)
	add_child(_frog_button)

	# Floating warm-cream speech bubble above 小麥
	_frog_bubble = PanelContainer.new()
	_frog_bubble.name = "CafeFrogBubble"
	_frog_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frog_bubble.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0f5"), Color("#b89559"), 16, 2, 6))
	var bubble_margin := _margin(_frog_bubble, 16, 8)
	_frog_bubble_label = _label("", 19, Color("#4e3c2c"))
	_frog_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frog_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_margin.add_child(_frog_bubble_label)
	_frog_bubble.hide()
	add_child(_frog_bubble)

	# Top-left cozy stitched title pill (matching cottage & forest HUD aesthetic)
	var title_pill := PanelContainer.new()
	title_pill.name = "TitlePill"
	title_pill.position = Vector2(36, 24)
	title_pill.custom_minimum_size = Vector2(360, 0)
	title_pill.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9ecee"), Color("#b89559"), 24, 2, 8))
	add_child(title_pill)
	var title_margin := _margin(title_pill, 22, 12)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 3)
	title_margin.add_child(title_box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_box.add_child(title_row)
	title_row.add_child(_label("☕ 村莊咖啡廳", 28, Color("#563d2b")))
	experience_hint = _label("小麥 正在享受溫暖的午後香氣。", 16, Color("#5a6c4e"))
	title_box.add_child(experience_hint)

	# Top-right compact status & return pill cluster (NO red dots!)
	var top_right := HBoxContainer.new()
	top_right.name = "TopRightBar"
	top_right.position = Vector2(1140, 26)
	top_right.size = Vector2(744, 62)
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 12)
	add_child(top_right)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9ecee"), Color("#b89559"), 20, 2, 6))
	var coin_margin := _margin(coin_pill, 18, 10)
	_coin_label = _label("🪙 0", 20, Color("#614c32"))
	coin_margin.add_child(_coin_label)
	top_right.add_child(coin_pill)

	var barista_pill := PanelContainer.new()
	barista_pill.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9ecee"), Color("#b89559"), 20, 2, 6))
	var barista_margin := _margin(barista_pill, 18, 10)
	_barista_badge = _label("☕ 窗邊午後時光", 18, Color("#5a4734"))
	barista_margin.add_child(_barista_badge)
	top_right.add_child(barista_pill)

	var back := _button("← 返回村莊", Color("#7b644b"), Color("#8e7559"), Color("#65513c"))
	back.custom_minimum_size = Vector2(168, 54)
	back.pressed.connect(func() -> void: back_requested.emit())
	top_right.add_child(back)

	# Compact bottom Café Activity Dock (positioned bottom-left/center so right cushion stays 100% clear!)
	var dock := PanelContainer.new()
	dock.name = "CafeActivityDock"
	dock.position = Vector2(96, 916)
	dock.size = Vector2(1260, 134)
	dock.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0f5"), Color("#b48b5b"), 24, 2, 12))
	add_child(dock)
	var dock_margin := _margin(dock, 22, 16)
	var dock_row := HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 18)
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_margin.add_child(dock_row)

	# Activity selection pills
	var tabs_box := HBoxContainer.new()
	tabs_box.name = "ActivityTabs"
	tabs_box.add_theme_constant_override("separation", 10)
	dock_row.add_child(tabs_box)
	for activity_id: String in ACTIVITY_ORDER:
		var data: Dictionary = ACTIVITY_DATA[activity_id]
		var tab_btn := _tab_button(str(data.get("tab", data.get("name", "活動"))))
		tab_btn.custom_minimum_size = Vector2(148, 68)
		tab_btn.pressed.connect(_select_activity.bind(activity_id, true))
		tabs_box.add_child(tab_btn)
		activity_buttons[activity_id] = tab_btn
		if activity_id == "cafe_chat":
			tab_btn.visible = false

	# Vertical divider
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(2, 74)
	sep.color = Color("#dcc9a8")
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_row.add_child(sep)

	# Detail summary (shown when idle)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail_box.add_theme_constant_override("separation", 4)
	dock_row.add_child(_detail_box)
	detail_title = _label("", 22, Color("#503a2b"))
	_detail_box.add_child(detail_title)
	detail_body = _label("", 16, Color("#625444"))
	detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(detail_body)

	# Live countdown progress (shown while an activity is active)
	_progress_box = VBoxContainer.new()
	_progress_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_progress_box.add_theme_constant_override("separation", 8)
	_progress_box.hide()
	dock_row.add_child(_progress_box)
	_progress_label = _label("", 20, Color("#4e3c2c"))
	_progress_box.add_child(_progress_label)
	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 18)
	_progress_bar.add_theme_stylebox_override("background", UIStyleFactory.bar(Color("#e8dec8")))
	_progress_bar.add_theme_stylebox_override("fill", UIStyleFactory.bar(Color("#73975d")))
	_progress_box.add_child(_progress_bar)

	# Primary action button
	start_button = _button("開始活動", Color("#6b8b56"), Color("#7da166"), Color("#597547"))
	start_button.custom_minimum_size = Vector2(186, 68)
	start_button.pressed.connect(func() -> void: activity_requested.emit(selected_activity_id))
	dock_row.add_child(start_button)


func _on_visibility_changed() -> void:
	if visible:
		_refresh_from_player()
		_start_steam_animation()
		if _player != null and _player.activity_manager != null and _player.activity_manager.has_active_activity():
			var act := _player.activity_manager.get_current_activity()
			if act != null and ACTIVITY_DATA.has(act.activity.activity_id):
				var data: Dictionary = ACTIVITY_DATA[act.activity.activity_id]
				_place_frog_at_spot(str(data.spot), data.pose, bool(data.flip_h), false)
				return
		_place_frog_at_spot("floor", &"", false, false)
		_show_frog_bubble("歡迎來到溫暖的村莊咖啡廳 ☕", 2.0)
	else:
		_hide_hover_hint()
		_stop_steam_animation()


func _on_currency_changed(_old: int, _new: int, _source: String, _id: String) -> void:
	if visible:
		_refresh_from_player()


func _on_activity_completed(_active: ActiveActivityData) -> void:
	if visible:
		_refresh_from_player()


func _refresh_from_player() -> void:
	if _player == null or _player.rabbit_data == null:
		_apply_button_states()
		return
	var rabbit := _player.rabbit_data
	if _coin_label != null:
		_coin_label.text = "🪙 %d" % _player.get_coin_amount()

	# Café experience & visit summary
	var visits := rabbit.cafe_activity_count
	var cafe_exp := rabbit.cafe_experience
	if visits <= 0:
		set_experience_hint("第一次來到咖啡廳，點點窗邊或吧台逛逛吧！")
	else:
		var tier := "熟客" if cafe_exp >= 40 else ("常客" if cafe_exp >= 15 else "新朋友")
		set_experience_hint("咖啡廳%s · 已來訪 %d 次 · 經驗 %d" % [tier, visits, cafe_exp])

	# Barista resident status & unlock visibility for cafe_chat
	var barista_ready := _is_barista_available()
	if activity_buttons.has("cafe_chat"):
		(activity_buttons["cafe_chat"] as Button).visible = barista_ready
	if _barista_badge != null:
		if barista_ready:
			var rel := _player.resident_manager.get_relationship("cafe_owner")
			var stage_name := "初識"
			if rel != null:
				match rel.state:
					ResidentRelationshipData.FRIEND: stage_name = "好朋友"
					ResidentRelationshipData.ACQUAINTANCE: stage_name = "熟識"
					_: stage_name = "初識"
			_barista_badge.text = "☕ 咖啡師在店裡・%s" % stage_name
		else:
			_barista_badge.text = "☕ 自助窗邊時光"

	# Sync idle vs running activity dock state
	var active := _player.activity_manager.get_current_activity() if _player.activity_manager != null else null
	if active != null and not active.is_completed:
		var remaining := active.get_remaining_seconds(TimeManager.get_now())
		var total := maxf(1.0, active.activity.duration_seconds)
		var pct := clampf((1.0 - remaining / total) * 100.0, 0.0, 100.0)
		_update_running_ui(active.activity.activity_id, remaining, pct)
	else:
		_detail_box.show()
		_progress_box.hide()
		start_button.show()
		_select_activity(selected_activity_id, false)
	_apply_button_states()


func _is_barista_available() -> bool:
	if _player == null or _player.resident_manager == null:
		return false
	var barista := _player.resident_manager.get_resident("cafe_owner")
	return barista != null and barista.state.state != ResidentStateData.LOCKED


func _update_running_ui(activity_id: String, remaining: float, pct: float) -> void:
	_detail_box.hide()
	_progress_box.show()
	start_button.hide()
	var sec := ceili(maxf(0.0, remaining))
	if ACTIVITY_DATA.has(activity_id):
		var act_name := str(ACTIVITY_DATA[activity_id].get("name", "活動"))
		_progress_label.text = "☕ 小麥正在「%s」… 剩餘 %d 秒（可隨時回村莊）" % [act_name, sec]
	else:
		_progress_label.text = "⏳ 小麥目前正在進行其他活動… 剩餘 %d 秒" % sec
	_progress_bar.value = pct


func _apply_button_states() -> void:
	var has_active := _player != null and _player.activity_manager != null and _player.activity_manager.has_active_activity()
	var allow_tabs := _external_enabled and not has_active
	for button: Button in activity_buttons.values():
		button.disabled = not allow_tabs
	if start_button != null:
		var can_start := allow_tabs
		if can_start and _player != null and _player.activity_manager != null:
			var check := _player.activity_manager.can_start_activity(selected_activity_id)
			can_start = bool(check.get("ok", false))
			if not can_start:
				var reason := str(check.get("reason", ""))
				match reason:
					"resident_unavailable": start_button.text = "等待咖啡師入住"
					"too_tired": start_button.text = "體力不足"
					"too_hungry": start_button.text = "小麥肚子餓了"
					"daily_limit": start_button.text = "今日次數已滿"
					_: start_button.text = "暫時無法開始"
		start_button.disabled = not can_start


func _select_activity(activity_id: String, move_frog := false) -> void:
	if not ACTIVITY_DATA.has(activity_id):
		return
	selected_activity_id = activity_id
	var data: Dictionary = ACTIVITY_DATA[activity_id]
	detail_title.text = "%s　·　%d 秒" % [str(data.get("name", "咖啡廳活動")), int(data.get("duration", 30))]
	var note := str(data.get("result", ""))
	if activity_id == "cafe_help_serve" and not _is_barista_available() and _player != null:
		note = "咖啡師入住後即可一起幫忙端飲料（完成咖啡廳建築解鎖）"
	elif activity_id == "cafe_hot_drink" or activity_id == "cafe_relax":
		note = "%s　｜　%s" % [note, str(data.get("need", "無"))]
	detail_body.text = note

	for id: String in activity_buttons:
		var btn := activity_buttons[id] as Button
		var selected := id == activity_id
		btn.add_theme_stylebox_override("normal", UIStyleFactory.panel(
			Color("#e9f0df") if selected else Color("#fffdf7"),
			Color("#6b8b56") if selected else Color("#cbb796"),
			16, 2 if selected else 1, 4 if selected else 2
		))
		btn.add_theme_color_override("font_color", Color("#3a5434") if selected else Color("#6a5846"))
	start_button.text = "開始「%s」" % str(data.get("name", "活動"))
	_apply_button_states()

	if move_frog and not (_player != null and _player.activity_manager != null and _player.activity_manager.has_active_activity()):
		var spot := str(data.get("spot", "floor"))
		var pose: StringName = data.get("pose", &"")
		var flip := bool(data.get("flip_h", false))
		_place_frog_at_spot(spot, pose, flip, true)
		_show_frog_bubble(str(data.get("select_bubble", "")), 2.2)


func _on_hotspot_pressed(spot_id: String) -> void:
	if spot_id == "back_village":
		back_requested.emit()
		return
	if ACTIVITY_DATA.has(spot_id):
		var target_id := spot_id
		if spot_id == "cafe_help_serve" and _is_barista_available() and selected_activity_id == "cafe_help_serve":
			target_id = "cafe_chat"
		_select_activity(target_id, true)


func _on_frog_poked() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_poke_msec < 350:
		return
	_last_poke_msec = now
	_play_happy_bounce()
	var poses: Array[StringName] = [&"flatten", &"peek", &"curl", &"daydream"]
	var random_pose: StringName = poses[randi() % poses.size()]
	if _tracked_cafe_activity_id.is_empty():
		_set_frog_pose(random_pose, _frog_sprite.flip_h)
	_show_frog_bubble(POKE_BUBBLES[randi() % POKE_BUBBLES.size()], 2.0)


func _place_frog_at_spot(spot: String, pose: StringName, flip_h: bool, animate_hop: bool) -> void:
	if _frog_sprite == null:
		return
	var target_pos: Vector2 = SPOT_POSITIONS.get(spot, SPOT_POSITIONS["floor"])
	var target_size: Vector2 = SPOT_SCALES.get(spot, SPOT_SCALES["floor"])
	var same_spot := _frog_spot == spot
	_frog_spot = spot
	_frog_base_pos = target_pos
	_frog_base_size = target_size

	if _frog_hop_tween != null:
		_frog_hop_tween.kill()
		_frog_hop_tween = null
	if _frog_breath_tween != null:
		_frog_breath_tween.kill()
		_frog_breath_tween = null

	if not animate_hop or same_spot:
		_frog_sprite.size = target_size
		_frog_sprite.pivot_offset = target_size * 0.5
		_frog_sprite.position = target_pos - target_size * 0.5
		_frog_sprite.scale = Vector2.ONE
		_set_frog_pose(pose, flip_h)
		_sync_frog_hitbox()
		_start_frog_breathing()
		if animate_hop:
			_play_happy_bounce()
		return

	# Multi-hop movement matching the cottage's 6-frame MantouFrogHop animation
	var start_center := _frog_sprite.position + _frog_sprite.size * 0.5
	var hop_dir_left := target_pos.x < start_center.x
	var start_size := _frog_sprite.size
	var dist := start_center.distance_to(target_pos)
	var steps := clampi(int(round(dist / 280.0)), 1, 3)
	var step_duration := 0.27 if steps >= 3 else 0.30

	_frog_hop_tween = create_tween()
	for s in steps:
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var p0 := start_center.lerp(target_pos, t0)
		var p1 := start_center.lerp(target_pos, t1)
		var s0 := start_size.lerp(target_size, t0)
		var s1 := start_size.lerp(target_size, t1)
		var arc_height := maxf(50.0, absf(p1.y - p0.y) * 0.45 + 40.0)
		_frog_hop_tween.tween_method(func(t: float) -> void:
			if not is_instance_valid(_frog_sprite):
				return
			var frame_idx := clampi(int(floor(t * float(_frog_hop_frames.size()))), 0, _frog_hop_frames.size() - 1)
			if not _frog_hop_frames.is_empty():
				_frog_sprite.texture = _frog_hop_frames[frame_idx]
			_frog_sprite.flip_h = hop_dir_left
			var cur_size := s0.lerp(s1, t)
			var x := lerpf(p0.x, p1.x, t)
			var y := lerpf(p0.y, p1.y, t) - sin(t * PI) * arc_height
			_frog_sprite.size = cur_size
			_frog_sprite.pivot_offset = cur_size * 0.5
			_frog_sprite.position = Vector2(x, y) - cur_size * 0.5
			_sync_frog_hitbox()
		, 0.0, 1.0, step_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if s < steps - 1:
			_frog_hop_tween.tween_interval(0.03)
	_frog_hop_tween.tween_callback(func() -> void:
		if not is_instance_valid(_frog_sprite):
			return
		_frog_sprite.size = target_size
		_frog_sprite.pivot_offset = target_size * 0.5
		_frog_sprite.position = target_pos - target_size * 0.5
		_set_frog_pose(pose, flip_h)
		_sync_frog_hitbox()
		_play_happy_bounce()
		_start_frog_breathing()
	)


func _set_frog_pose(pose: StringName, flip_h: bool) -> void:
	if _frog_sprite == null:
		return
	if pose != &"" and _frog_action_textures.has(pose):
		_frog_sprite.texture = _frog_action_textures[pose]
	else:
		_frog_sprite.texture = FROG_IDLE_TEXTURE
	_frog_sprite.flip_h = flip_h


func _sync_frog_hitbox() -> void:
	if _frog_button == null or _frog_sprite == null:
		return
	_frog_button.position = _frog_sprite.position
	_frog_button.size = _frog_sprite.size


func _start_frog_breathing() -> void:
	if _frog_breath_tween != null:
		_frog_breath_tween.kill()
		_frog_breath_tween = null
	if not is_instance_valid(_frog_sprite):
		return
	_frog_breath_tween = create_tween().set_loops()
	_frog_breath_tween.tween_property(_frog_sprite, "scale", Vector2(1.035, 0.965), 1.35).set_trans(Tween.TRANS_SINE)
	_frog_breath_tween.tween_property(_frog_sprite, "scale", Vector2.ONE, 1.35).set_trans(Tween.TRANS_SINE)


func _play_happy_bounce() -> void:
	if not is_instance_valid(_frog_sprite):
		return
	if _frog_breath_tween != null:
		_frog_breath_tween.kill()
		_frog_breath_tween = null
	var bounce := create_tween()
	bounce.tween_property(_frog_sprite, "scale", Vector2(1.16, 0.84), 0.10).set_trans(Tween.TRANS_SINE)
	bounce.tween_property(_frog_sprite, "scale", Vector2(0.92, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bounce.tween_property(_frog_sprite, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)
	bounce.tween_callback(_start_frog_breathing)


func _show_frog_bubble(text: String, hold_seconds := 1.8) -> void:
	if text.is_empty() or not is_instance_valid(_frog_bubble) or not is_instance_valid(_frog_bubble_label):
		return
	if _frog_bubble_tween != null:
		_frog_bubble_tween.kill()
		_frog_bubble_tween = null
	_frog_bubble_label.text = text
	_frog_bubble.reset_size()
	var bubble_size := _frog_bubble.get_combined_minimum_size()
	var anchor := _frog_base_pos + Vector2(0.0, -_frog_base_size.y * 0.5 - bubble_size.y - 14.0)
	var x := clampf(anchor.x - bubble_size.x * 0.5, 40.0, 1880.0 - bubble_size.x)
	var y := clampf(anchor.y, 110.0, 840.0)
	var start_pos := Vector2(x, y)
	_frog_bubble.position = start_pos + Vector2(0.0, 10.0)
	_frog_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_frog_bubble.show()
	_frog_bubble_tween = create_tween()
	_frog_bubble_tween.tween_property(_frog_bubble, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_frog_bubble_tween.parallel().tween_property(_frog_bubble, "position:y", start_pos.y, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_frog_bubble_tween.tween_interval(hold_seconds)
	_frog_bubble_tween.tween_property(_frog_bubble, "position:y", start_pos.y - 12.0, 0.35).set_trans(Tween.TRANS_SINE)
	_frog_bubble_tween.parallel().tween_property(_frog_bubble, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_frog_bubble_tween.tween_callback(_frog_bubble.hide)


func _show_hover_hint(label_text: String, rect: Rect2) -> void:
	if not is_instance_valid(_hover_hint_panel):
		return
	_hover_hint_label.text = label_text
	_hover_hint_panel.reset_size()
	var sz := _hover_hint_panel.get_combined_minimum_size()
	var x := clampf(rect.position.x + rect.size.x * 0.5 - sz.x * 0.5, 32.0, 1888.0 - sz.x)
	var y := clampf(rect.position.y - sz.y - 8.0, 110.0, 860.0)
	_hover_hint_panel.position = Vector2(x, y)
	_hover_hint_panel.show()


func _hide_hover_hint() -> void:
	if is_instance_valid(_hover_hint_panel):
		_hover_hint_panel.hide()


func _start_steam_animation() -> void:
	_stop_steam_animation()
	for i in _steam_labels.size():
		var lbl := _steam_labels[i]
		var base_x := 1222.0 + float(i) * 14.0
		var base_y := 555.0
		lbl.position = Vector2(base_x, base_y)
		lbl.modulate.a = 0.0
		var tw := create_tween().set_loops()
		tw.tween_interval(float(i) * 0.65)
		tw.tween_property(lbl, "modulate:a", 0.65, 0.55).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(lbl, "position:y", base_y - 22.0, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(lbl, "position:y", base_y - 44.0, 0.75).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if is_instance_valid(lbl):
				lbl.position = Vector2(base_x, base_y)
		)
		_steam_tweens.append(tw)


func _stop_steam_animation() -> void:
	for tw: Tween in _steam_tweens:
		if tw != null:
			tw.kill()
	_steam_tweens.clear()


func _margin(parent: Control, h: int, v: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", h)
	margin.add_theme_constant_override("margin_right", h)
	margin.add_theme_constant_override("margin_top", v)
	margin.add_theme_constant_override("margin_bottom", v)
	parent.add_child(margin)
	return margin


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _tab_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color("#fffdf7"), Color("#cbb796"), 16, 1, 2))
	button.add_theme_stylebox_override("hover", UIStyleFactory.panel(Color("#f3f7ec"), Color("#8ba875"), 16, 2, 4))
	button.add_theme_stylebox_override("pressed", UIStyleFactory.panel(Color("#e4edd8"), Color("#6b8b56"), 16, 2, 2))
	button.add_theme_color_override("font_color", Color("#6a5846"))
	button.add_theme_color_override("font_hover_color", Color("#3a5434"))
	return button


func _button(text: String, normal_c: Color, hover_c: Color, pressed_c: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_stylebox_override("normal", UIStyleFactory.button(normal_c, 16, 12))
	button.add_theme_stylebox_override("hover", UIStyleFactory.button(hover_c, 16, 12))
	button.add_theme_stylebox_override("pressed", UIStyleFactory.button(pressed_c, 16, 12))
	button.add_theme_stylebox_override("disabled", UIStyleFactory.button(Color("#b6afa1"), 16, 12))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#f4efe6"))
	return button
