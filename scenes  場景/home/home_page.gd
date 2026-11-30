extends Node2D

@onready var player: RabbitCharacter = $Background/Player
@onready var ui: Control = $CanvasLayer/AUI
@onready var panel: PanelContainer = $CanvasLayer/AUI/MainHUD
@onready var name_label: Label = $CanvasLayer/AUI/MainHUD/Margin/Layout/Name
@onready var state_label: Label = $CanvasLayer/AUI/MainHUD/Margin/Layout/State
@onready var hunger_bar: ProgressBar = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/HungerBar
@onready var mood_bar: ProgressBar = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/MoodBar
@onready var energy_bar: ProgressBar = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/EnergyBar
@onready var hunger_value: Label = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/HungerValue
@onready var mood_value: Label = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/MoodValue
@onready var energy_value: Label = $CanvasLayer/AUI/MainHUD/Margin/Layout/Stats/EnergyValue
@onready var forest_button: Button = $CanvasLayer/AUI/MainHUD/Margin/Layout/ForestButton
@onready var fishing_button: Button = $CanvasLayer/AUI/MainHUD/Margin/Layout/FishingButton
@onready var diary_button: Button = $CanvasLayer/AUI/TopActions/DiaryButton
@onready var hud_toggle_button: Button = $HUDMenuLayer/HUDToggleButton
@onready var popup: Control = $CanvasLayer/ActivityPopup
@onready var popup_card: PanelContainer = $CanvasLayer/ActivityPopup/Card
@onready var popup_kicker: Label = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Kicker
@onready var popup_title: Label = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Title
@onready var popup_description: Label = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Description
@onready var popup_details: Label = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Details
@onready var popup_message: Label = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Message
@onready var start_button: Button = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Buttons/Start
@onready var cancel_button: Button = $CanvasLayer/ActivityPopup/Card/Margin/Layout/Buttons/Cancel
@onready var activity_status: PanelContainer = $CanvasLayer/AUI/ActivityStatus
@onready var activity_title: Label = $CanvasLayer/AUI/ActivityStatus/Margin/Layout/Title
@onready var remaining_label: Label = $CanvasLayer/AUI/ActivityStatus/Margin/Layout/Remaining
@onready var finish_label: Label = $CanvasLayer/AUI/ActivityStatus/Margin/Layout/Finish
@onready var diary_window: Control = $CanvasLayer/AUI/DiaryWindow
@onready var diary_card: PanelContainer = $CanvasLayer/AUI/DiaryWindow/Card
@onready var diary_scroll: ScrollContainer = $CanvasLayer/AUI/DiaryWindow/Card/Margin/Layout/Scroll
@onready var diary_list: VBoxContainer = $CanvasLayer/AUI/DiaryWindow/Card/Margin/Layout/Scroll/Entries
@onready var close_diary: Button = $CanvasLayer/AUI/DiaryWindow/Card/Margin/Layout/Header/Close
@onready var toast: Label = $CanvasLayer/AUI/Toast

var _toast_tween: Tween
var _selected_activity_id: String = ""
var _diary_layer: CanvasLayer
var _diary_filter := "全部"


func _ready() -> void:
	var bgm := get_node_or_null("AudioStreamPlayer") as AudioStreamPlayer
	if bgm != null and bgm.stream is AudioStreamMP3:
		(bgm.stream as AudioStreamMP3).loop = true
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_diary_layer()
	_style_interface()
	panel.hide()
	forest_button.pressed.connect(func() -> void: _open_activity_popup("forest_walk"))
	fishing_button.pressed.connect(func() -> void: _open_activity_popup("fishing"))
	diary_button.pressed.connect(_open_diary)
	hud_toggle_button.pressed.connect(_toggle_main_hud)
	start_button.pressed.connect(_start_selected_activity)
	cancel_button.pressed.connect(func() -> void: popup.hide())
	close_diary.pressed.connect(func() -> void: diary_window.hide())
	player.rabbit_status_changed.connect(_update_rabbit_status)
	player.activity_manager.countdown_changed.connect(_on_countdown_changed)
	player.activity_manager.activity_started.connect(_on_activity_started)
	player.activity_manager.rabbit_returned.connect(_on_rabbit_returned)
	player.diary_manager.journals_changed.connect(_refresh_diary)
	_update_rabbit_status(player.get_rabbit_data())
	_refresh_diary()
	if player.activity_manager.active_activity != null:
		_on_activity_started(player.activity_manager.active_activity)


func _setup_diary_layer() -> void:
	# 日記必須高於地點按鈕、建築工具列與其他 HUD，避免最新故事被介面遮住。
	_diary_layer = CanvasLayer.new()
	_diary_layer.name = "DiaryLayer"
	_diary_layer.layer = 100
	add_child(_diary_layer)
	diary_window.reparent(_diary_layer)
	var filters := HBoxContainer.new()
	filters.name = "DiaryFilters"
	filters.add_theme_constant_override("separation", 8)
	var layout := diary_window.get_node("Card/Margin/Layout") as VBoxContainer
	layout.add_child(filters)
	layout.move_child(filters, diary_scroll.get_index())
	for filter_name in ["全部", "森林", "湖畔", "咖啡廳", "特殊事件", "收藏"]:
		var button := Button.new()
		button.text = filter_name
		button.pressed.connect(_set_diary_filter.bind(filter_name))
		filters.add_child(button)


func _toggle_main_hud() -> void:
	panel.visible = not panel.visible
	hud_toggle_button.tooltip_text = "收合 小麥 資訊" if panel.visible else "展開 小麥 資訊"


func _style_interface() -> void:
	panel.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff7df"), Color("#c9ae78"), 28, 2, 12))
	hud_toggle_button.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color("#fff7df"), Color("#c9ae78"), 16, 2, 6))
	hud_toggle_button.add_theme_stylebox_override("hover", UIStyleFactory.panel(Color("#fffaf0"), Color("#9e875d"), 16, 2, 7))
	hud_toggle_button.add_theme_color_override("font_color", Color("#40573e"))
	hud_toggle_button.add_theme_color_override("font_hover_color", Color("#2f482f"))
	popup_card.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0"), Color("#b89559"), 28, 2, 18))
	diary_card.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0"), Color("#b89559"), 28, 2, 18))
	activity_status.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fff9e9e8"), Color("#a9b58b"), 13, 1, 5))
	activity_status.set_offsets_preset(Control.PRESET_TOP_LEFT)
	activity_status.position = Vector2(735, 12)
	activity_status.size = Vector2(340, 72)
	finish_label.hide()
	activity_title.add_theme_font_size_override("font_size", 16)
	activity_title.add_theme_color_override("font_color", Color("#4e624a"))
	remaining_label.add_theme_font_size_override("font_size", 14)
	remaining_label.add_theme_color_override("font_color", Color("#6b654d"))
	for button in [forest_button, fishing_button, start_button]:
		button.add_theme_stylebox_override("normal", UIStyleFactory.button(Color("#507e55")))
		button.add_theme_stylebox_override("hover", UIStyleFactory.button(Color("#659a68")))
		button.add_theme_color_override("font_color", Color.WHITE)
	for bar in [hunger_bar, mood_bar, energy_bar]:
		bar.add_theme_stylebox_override("background", UIStyleFactory.bar(Color("#e7ddc4")))
	hunger_bar.add_theme_stylebox_override("fill", UIStyleFactory.bar(Color("#e49b4b")))
	mood_bar.add_theme_stylebox_override("fill", UIStyleFactory.bar(Color("#df7784")))
	energy_bar.add_theme_stylebox_override("fill", UIStyleFactory.bar(Color("#66a975")))
	for label in [hunger_value, mood_value, energy_value]:
		label.add_theme_color_override("font_color", Color("#4f473b"))


func _update_rabbit_status(rabbit: RabbitData) -> void:
	name_label.text = rabbit.rabbit_name
	var current := player.activity_manager.get_current_activity()
	state_label.text = (
		"●  %s中" % current.activity.activity_name
		if rabbit.is_away and current != null
		else "●  在家休息"
	)
	state_label.modulate = Color("#df9152") if rabbit.is_away else Color("#568c60")
	_set_stat(hunger_bar, hunger_value, rabbit.hunger)
	_set_stat(mood_bar, mood_value, rabbit.mood)
	_set_stat(energy_bar, energy_value, rabbit.energy)
	forest_button.disabled = rabbit.is_away
	fishing_button.disabled = rabbit.is_away
	forest_button.text = "小麥 外出中…" if rabbit.is_away else "森林散步"
	fishing_button.text = "小麥 外出中…" if rabbit.is_away else "池邊釣魚"
	var stays_home := current != null and current.activity.activity_id == "home_rest"
	player.visible = player.is_in_home_room() and (not rabbit.is_away or stays_home)
	activity_status.visible = player.activity_manager.active_activity != null


func _set_stat(bar: ProgressBar, label: Label, value: int) -> void:
	bar.value = value
	label.text = "%d / 100" % value


func _signed_value(value: int) -> String:
	return "+%d" % value if value >= 0 else str(value)


func _activity_rejection_text(reason: String) -> String:
	match reason:
		"too_hungry": return "小麥 現在太餓了，先讓牠吃點東西吧。"
		"too_tired": return "小麥 現在有點累，先讓牠休息一下吧。"
		"already_active": return "小麥 已經在進行其他活動了。"
		"invalid_activity": return "找不到這個活動。"
		_: return reason if not reason.is_empty() else "現在無法開始活動。"


func _open_activity_popup(activity_id: String) -> void:
	var check := player.activity_manager.can_start_activity(activity_id)
	if not bool(check.get("ok", false)):
		_show_toast(_activity_rejection_text(str(check.get("reason", ""))))
		return
	var activity := player.activity_manager.get_activity(activity_id)
	if activity == null:
		_show_toast("找不到活動")
		return
	_selected_activity_id = activity_id
	var location_names := {"forest_walk": "森林", "forest_explore": "森林", "fishing": "湖邊", "home_rest": "小麥 的家"}
	var descriptions := {
		"forest_walk": "讓 小麥 到森林裡散散步，呼吸新鮮空氣並放鬆心情。",
		"forest_explore": "小麥 會前往森林較深的地方探索。",
		"fishing": "讓 小麥 帶著釣竿到湖邊，享受安靜悠閒的釣魚時光。",
		"home_rest": "小麥 可以留在家中好好休息，恢復精神。"
	}
	popup_kicker.text = str(location_names.get(activity_id, "村莊")).to_upper() + " ACTIVITY"
	popup_title.text = activity.activity_name
	popup_description.text = str(descriptions.get(activity_id, "和 小麥 一起度過一段悠閒時光。"))
	popup_details.text = "%d 秒" % int(activity.duration_seconds)
	if activity.activity_id not in ActivityData.TRAVEL_ACTIVITY_IDS:
		popup_details.text += "　　體力 %s　　飢餓 %s　　心情 %s" % [
			_signed_value(-activity.energy_cost),
			_signed_value(activity.hunger_change),
			_signed_value(activity.mood_reward)
		]
	start_button.text = "開始%s  →" % activity.activity_name
	popup_message.text = ""
	start_button.disabled = false
	popup.show()


func _start_selected_activity() -> void:
	var result := player.start_activity(_selected_activity_id)
	if not bool(result.get("ok", false)):
		popup_message.text = _activity_rejection_text(str(result.get("reason", "")))
		start_button.disabled = str(result.get("reason", "")) in ["too_hungry", "too_tired", "already_active"]
		return
	popup.hide()
	var started_activity := player.activity_manager.get_activity(_selected_activity_id)
	_show_toast("小麥 開始%s了！" % (started_activity.activity_name if started_activity != null else "活動"))


func _on_activity_started(active: ActiveActivityData) -> void:
	activity_status.show()
	var activity_locations := {
		"forest_walk": "森林",
		"forest_explore": "森林",
		"fishing": "湖邊",
		"home_rest": "家裡",
		"cafe_hot_drink": "咖啡廳",
		"cafe_help_serve": "咖啡廳",
		"cafe_relax": "咖啡廳",
		"cafe_chat": "咖啡廳",
		"shared_cafe_time": "咖啡廳",
	}
	var activity_names := {
		"cafe_hot_drink": "喝熱飲",
		"cafe_help_serve": "幫忙端飲料",
		"cafe_relax": "安靜坐一下",
		"cafe_chat": "和咖啡師聊天",
		"shared_cafe_time": "共度咖啡時光",
	}
	var display_name := str(activity_names.get(active.activity.activity_id, active.activity.activity_name))
	activity_title.text = "小麥 正在%s · %s" % [display_name, str(activity_locations.get(active.activity.activity_id, "村莊"))]
	_update_rabbit_status(player.get_rabbit_data())
	_on_countdown_changed(active, active.get_remaining_seconds(TimeManager.get_now()))


func _on_countdown_changed(active: ActiveActivityData, remaining: float) -> void:
	remaining_label.text = "剩餘  %02d 秒" % ceili(remaining)
	var finish := TimeManager.get_local_datetime(active.ends_at)
	finish_label.text = "預計完成  %02d:%02d:%02d" % [finish.hour, finish.minute, finish.second]


func _on_rabbit_returned(rabbit: RabbitData) -> void:
	activity_status.hide()
	_update_rabbit_status(rabbit)
	_refresh_diary()
	_show_toast("小麥 回來了！新的故事已收進日記 ✦")


func _open_diary() -> void:
	var book := get_node_or_null("JournalBookUI")
	if book != null:
		book.call("open_window")
		return
	_refresh_diary()
	diary_window.show()
	call_deferred("_scroll_diary_to_latest")


func _refresh_diary() -> void:
	for child in diary_list.get_children():
		diary_list.remove_child(child)
		child.queue_free()
	var journals := player.diary_manager.get_all_journals()
	if journals.is_empty():
		var empty := Label.new()
		empty.text = "\n目前還沒有日記，\n帶 小麥 出門看看吧！"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 22)
		empty.add_theme_color_override("font_color", Color("#8f806d"))
		diary_list.add_child(empty)
		return
	var shown := 0
	for entry: JournalEntry in journals:
		if not _diary_matches(entry): continue
		diary_list.add_child(_make_diary_entry(entry)); shown += 1
	if shown == 0:
		var empty := Label.new(); empty.text = "\n這個分類還沒有日記。"; empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; empty.add_theme_font_size_override("font_size", 20); diary_list.add_child(empty)
	if diary_window.visible:
		call_deferred("_scroll_diary_to_latest")

func _set_diary_filter(filter_name: String) -> void:
	_diary_filter = filter_name
	_refresh_diary()

func _diary_matches(entry: JournalEntry) -> bool:
	if _diary_filter == "全部": return true
	var text := "%s %s %s %s %s %s" % [entry.journal_type, entry.title, entry.content, entry.location_id, entry.activity_id, entry.building_id]
	match _diary_filter:
		"森林": return "forest" in text or "森林" in text
		"湖畔": return "lake" in text or "fishing" in text or "湖" in text
		"咖啡廳": return "cafe" in text or "咖啡" in text
		"特殊事件": return "event" in entry.journal_type or "final" in text or "ending" in text
		"收藏": return "collection" in text or "discovery" in text or "收藏" in text or "發現" in text
	return true


func _scroll_diary_to_latest() -> void:
	# 日記依時間由新到舊排列；重新開啟或收到新故事時回到最上方。
	diary_scroll.scroll_vertical = 0


func _make_diary_entry(entry: JournalEntry) -> Control:
	var entry_panel := PanelContainer.new()

	entry_panel.add_theme_stylebox_override(
		"panel",
		UIStyleFactory.panel(
			Color("#fffdf7"),
			Color("#ead9bd"),
			16,
			2,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 18)
	entry_panel.add_child(margin)

	var box := VBoxContainer.new()
	margin.add_child(box)

	# 日期與時間
	var date_label := Label.new()

	var datetime := TimeManager.get_local_datetime(entry.created_at)

	date_label.text = "%04d/%02d/%02d　%02d:%02d" % [
		int(datetime.get("year", 0)),
		int(datetime.get("month", 0)),
		int(datetime.get("day", 0)),
		int(datetime.get("hour", 0)),
		int(datetime.get("minute", 0))
	]

	date_label.add_theme_color_override(
		"font_color",
		Color("#9a8b75")
	)

	box.add_child(date_label)

	# 日記標題
	var title_label := Label.new()
	title_label.text = ("【特殊回憶】 " if entry.is_special_memory else "") + entry.title

	title_label.add_theme_font_size_override(
		"font_size",
		24
	)

	title_label.add_theme_color_override(
		"font_color",
		Color("#48634a")
	)

	box.add_child(title_label)

	# 日記內容
	var content_label := Label.new()
	content_label.text = entry.content

	content_label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
	)

	content_label.add_theme_font_size_override(
		"font_size",
		18
	)

	content_label.add_theme_color_override(
		"font_color",
		Color("#594f43")
	)

	box.add_child(content_label)

	return entry_panel


func _show_toast(message: String) -> void:
	toast.text = message
	toast.modulate.a = 1.0
	toast.show()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(toast.hide)
