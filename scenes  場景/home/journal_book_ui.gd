extends Node

const BOOK_TEXTURE: Texture2D = preload("res://assets 美術、音效等素材(不放程式)/backgrounds 背景圖/diary_book_blank.png")
const MOCK_LAKE_PHOTO: Texture2D = preload("res://assets 美術、音效等素材(不放程式)/ui 介面/journal_mock_lake_relaxed.png")
const MOCK_REFERENCE_FULL: Texture2D = preload("res://assets 美術、音效等素材(不放程式)/ui 介面/journal_reference_full.png")
const BOOK_SIZE := Vector2(1672, 941)
const ENTRIES_PER_PAGE := 5

@onready var host: Node = get_parent()
@onready var player: RabbitCharacter = host.get_node("Background/Player") as RabbitCharacter

var layer: CanvasLayer
var screen: Control
var book: Control
var category := "life"
var return_page := "home"
var page_index := 0
var selected_index := 0
var entries: Array[Dictionary] = []
var row_buttons: Array[Button] = []
var row_dates: Array[Label] = []
var row_titles: Array[Label] = []
var tab_marks: Dictionary = {}
var first_row_cover: Panel
var selected_row_frame: Panel
var page_label: Label
var previous_button: Button
var next_button: Button
var detail_title: Label
var detail_date: Label
var detail_body: RichTextLabel
var photo_image: TextureRect
var photo_label: Label
var keepsake_image: TextureRect
var keepsake_label: Label

func _ready() -> void:
	_build_ui()
	get_viewport().size_changed.connect(_fit_book)
	player.diary_manager.journals_changed.connect(_refresh_if_open)
	player.growth_album_manager.entries_changed.connect(_refresh_if_open)
	_fit_book()

func is_open() -> bool:
	return screen != null and screen.visible

func open_window() -> void:
	var navigation := host.get_node_or_null("HomeMinimalUI")
	if navigation != null and navigation.selected_page in ["home", "village", "forest"]:
		return_page = navigation.selected_page
	category = "life"
	page_index = 0
	selected_index = 0
	screen.show()
	_refresh()
	_fit_book()

func close_window() -> void:
	screen.hide()
	var navigation := host.get_node_or_null("HomeMinimalUI")
	if navigation != null and navigation.selected_page == "diary":
		navigation.call("switch_to_page", return_page)

func _open_village() -> void:
	var navigation := host.get_node_or_null("HomeMinimalUI")
	if navigation != null and navigation.call("switch_to_page", "village"):
		close_window()

func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed("ui_cancel"):
		close_window()
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.name = "JournalBookLayer"
	layer.layer = 120
	add_child(layer)
	screen = Control.new()
	screen.name = "JournalBookScreen"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(screen)
	book = Control.new()
	book.name = "BookContent"
	book.size = BOOK_SIZE
	screen.add_child(book)
	var artwork := Sprite2D.new()
	artwork.name = "BlankBookArtwork"
	artwork.texture = BOOK_TEXTURE
	artwork.position = BOOK_SIZE * 0.5
	book.add_child(artwork)
	var close := _transparent_button(Rect2(1195, 15, 110, 95))
	close.name = "CloseBook"
	close.pressed.connect(close_window)
	var village := _transparent_button(Rect2(1310, 15, 110, 95))
	village.name = "VillageMainButton"
	village.pressed.connect(_open_village)
	for tab: Array in [["life", Rect2(108, 244, 110, 113)], ["travel", Rect2(108, 373, 110, 115)], ["album", Rect2(108, 503, 110, 118)]]:
		var key: String = tab[0]
		var marker := ColorRect.new()
		marker.name = "%sActiveMarker" % key.capitalize()
		marker.color = Color("#83a76b")
		marker.position = Vector2(111, (tab[1] as Rect2).position.y + 12)
		marker.size = Vector2(4, 87)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		book.add_child(marker)
		tab_marks[key] = marker
		var hit := _transparent_button(tab[1])
		hit.name = "%sCategory" % key.capitalize()
		hit.pressed.connect(_set_category.bind(key))
	_make_label("小麥的日記", Rect2(322, 186, 475, 53), 31, Color("#382e23"))
	first_row_cover = Panel.new()
	first_row_cover.name = "InactiveFirstRowCover"
	first_row_cover.position = Vector2(262, 266)
	first_row_cover.size = Vector2(540, 93)
	first_row_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first_row_cover.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0e8"), Color("#ead9bd"), 17, 1, 0))
	book.add_child(first_row_cover)
	selected_row_frame = Panel.new()
	selected_row_frame.name = "SelectedEntryFrame"
	selected_row_frame.size = Vector2(540, 93)
	selected_row_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_row_frame.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#eaf3d04d"), Color("#98b47b"), 17, 2, 0))
	book.add_child(selected_row_frame)
	for row in ENTRIES_PER_PAGE:
		var y := 266.0 + float(row) * 101.0
		var hit := _transparent_button(Rect2(262, y, 540, 93))
		hit.name = "Entry%02d" % (row + 1)
		hit.pressed.connect(_select_row.bind(row))
		row_buttons.append(hit)
		row_dates.append(_make_label("", Rect2(337, y + 14, 420, 31), 22, Color("#392e23")))
		row_titles.append(_make_label("", Rect2(337, y + 48, 420, 32), 18, Color("#665948")))
	previous_button = _text_button("〈 上一頁", Rect2(269, 771, 135, 43))
	previous_button.pressed.connect(_turn_page.bind(-1))
	page_label = _make_label("", Rect2(478, 777, 140, 35), 19, Color("#504435"))
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_button = _text_button("下一頁 〉", Rect2(653, 771, 135, 43))
	next_button.pressed.connect(_turn_page.bind(1))
	detail_title = _make_label("", Rect2(974, 189, 340, 56), 29, Color("#382e23"))
	detail_date = _make_label("", Rect2(1320, 194, 167, 38), 17, Color("#665948"))
	detail_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	photo_image = TextureRect.new()
	photo_image.name = "JournalPhoto"
	photo_image.position = Vector2(952, 306)
	photo_image.size = Vector2(518, 261)
	photo_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(photo_image)
	photo_label = _make_label("", Rect2(952, 285, 518, 282), 19, Color("#8a7d6c"))
	photo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_body = RichTextLabel.new()
	detail_body.name = "JournalContent"
	detail_body.position = Vector2(923, 618)
	detail_body.size = Vector2(335, 184)
	detail_body.scroll_active = true
	detail_body.add_theme_font_size_override("normal_font_size", 20)
	detail_body.add_theme_color_override("default_color", Color("#4f4337"))
	book.add_child(detail_body)
	keepsake_image = TextureRect.new()
	keepsake_image.name = "KeepsakeImage"
	keepsake_image.position = Vector2(1245, 590)
	keepsake_image.size = Vector2(245, 230)
	keepsake_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	keepsake_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	keepsake_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keepsake_image.hide()
	book.add_child(keepsake_image)
	keepsake_label = _make_label("", Rect2(1296, 642, 166, 145), 17, Color("#796d5a"))
	keepsake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keepsake_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen.hide()

func _make_label(value: String, rect: Rect2, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.clip_text = true
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(label)
	return label

func _transparent_button(rect: Rect2) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	book.add_child(button)
	return button

func _text_button(value: String, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#514636"))
	button.add_theme_stylebox_override("normal", UIStyleFactory.panel(Color("#f8eddaee"), Color("#d6bb98"), 14, 1, 0))
	button.add_theme_stylebox_override("hover", UIStyleFactory.panel(Color("#edf1ddef"), Color("#93aa79"), 14, 1, 0))
	book.add_child(button)
	return button

func _fit_book() -> void:
	if screen == null: return
	var viewport_size := get_viewport().get_visible_rect().size
	var factor: float = minf(viewport_size.x / BOOK_SIZE.x, viewport_size.y / BOOK_SIZE.y)
	book.scale = Vector2.ONE * factor
	book.position = (viewport_size - BOOK_SIZE * factor) * 0.5

func _set_category(value: String) -> void:
	category = value
	page_index = 0
	selected_index = 0
	_refresh()

func _turn_page(delta: int) -> void:
	page_index = clampi(page_index + delta, 0, maxi(0, ceili(float(entries.size()) / ENTRIES_PER_PAGE) - 1))
	selected_index = page_index * ENTRIES_PER_PAGE
	_render()

func _select_row(row: int) -> void:
	var index := page_index * ENTRIES_PER_PAGE + row
	if index >= entries.size(): return
	selected_index = index
	_render()

func _refresh_if_open() -> void:
	if is_open(): _refresh()

func _refresh() -> void:
	entries.clear()
	var travel_by_journal := {}
	for history: TravelHistoryEntry in player.travel_manager.get_history():
		if not history.journal_id.is_empty(): travel_by_journal[history.journal_id] = history
	if category == "album":
		for album: GrowthAlbumEntry in player.get_growth_album_entries():
			entries.append({"title": album.title, "body": album.description, "time": album.unlocked_at, "album": album})
		entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.time) > float(b.time))
	else:
		for journal: JournalEntry in player.diary_manager.get_all_journals():
			var is_travel: bool = travel_by_journal.has(journal.journal_id)
			if (category == "travel") != is_travel: continue
			entries.append({"title": journal.title, "body": journal.content, "time": journal.created_at, "journal": journal, "travel": travel_by_journal.get(journal.journal_id, null)})
		if category == "life":
			var mock_now := TimeManager.get_now()
			entries.push_front({
				"title": "今天",
				"summary": "今天在湖邊曬太陽。",
				"day_label": "今天",
				"date_label": _date_of(mock_now),
				"body": "今天在湖邊曬太陽。\n\n陽光很暖，\n小小的牠舒服地趴在石頭上，\n看著湖面一閃一閃的，\n不知不覺就快睡著了。",
				"time": mock_now,
				"mock": true,
				"keepsake": "帶回的物品\n小石頭"
			})
	page_index = clampi(page_index, 0, maxi(0, ceili(float(entries.size()) / ENTRIES_PER_PAGE) - 1))
	selected_index = clampi(selected_index, 0, maxi(0, entries.size() - 1))
	_render()

func _render() -> void:
	for key: String in tab_marks:
		(tab_marks[key] as Control).visible = key == category
	var total_pages := maxi(1, ceili(float(entries.size()) / ENTRIES_PER_PAGE))
	page_label.text = "第 %d / %d 頁" % [page_index + 1, total_pages]
	previous_button.disabled = page_index == 0
	next_button.disabled = page_index >= total_pages - 1
	var selected_row := selected_index - page_index * ENTRIES_PER_PAGE
	first_row_cover.visible = not entries.is_empty() and selected_row != 0
	selected_row_frame.visible = not entries.is_empty() and selected_row >= 0 and selected_row < ENTRIES_PER_PAGE
	selected_row_frame.position = Vector2(262, 266 + selected_row * 101)
	for row in ENTRIES_PER_PAGE:
		var index := page_index * ENTRIES_PER_PAGE + row
		var has_entry := index < entries.size()
		row_buttons[row].disabled = not has_entry
		row_dates[row].text = str(entries[index].get("day_label", _date_of(float(entries[index].time)))) if has_entry else ""
		row_titles[row].text = str(entries[index].get("summary", entries[index].title)) if has_entry else ""
	if entries.is_empty():
		detail_title.text = {"life": "還沒有生活日記", "travel": "還沒有旅行日記", "album": "相簿還是空的"}.get(category, "還沒有紀錄")
		detail_date.text = ""
		detail_body.text = "新的回憶會慢慢留在這裡。"
		photo_image.texture = null
		photo_image.hide()
		photo_label.text = "目前沒有照片"
		photo_label.show()
		keepsake_image.texture = null
		keepsake_image.hide()
		keepsake_label.show()
		keepsake_label.text = "沒有紀念品"
		return
	var entry: Dictionary = entries[selected_index]
	detail_title.text = str(entry.title)
	detail_date.text = str(entry.get("date_label", _date_of(float(entry.time))))
	detail_body.text = str(entry.body)
	var is_mock := bool(entry.get("mock", false))
	photo_image.texture = MOCK_LAKE_PHOTO if is_mock else null
	photo_image.visible = is_mock
	photo_label.visible = not is_mock
	if is_mock:
		photo_label.text = ""
		keepsake_image.texture = _mock_keepsake_card_texture()
		keepsake_image.show()
		keepsake_label.hide()
		return
	keepsake_image.texture = null
	keepsake_image.hide()
	keepsake_label.show()
	var travel: TravelHistoryEntry = entry.get("travel") as TravelHistoryEntry
	photo_label.text = "目前沒有照片" if travel == null or travel.photo_ids.is_empty() else "照片紀錄已保存，圖片素材尚未提供"
	keepsake_label.text = "沒有紀念品" if travel == null or travel.souvenir_ids.is_empty() else "已帶回紀念品\n素材尚未提供"

func _date_of(at: float) -> String:
	var parts := TimeManager.get_local_datetime(at)
	return "%04d/%02d/%02d" % [int(parts.get("year", 0)), int(parts.get("month", 0)), int(parts.get("day", 0))]

func _mock_keepsake_card_texture() -> AtlasTexture:
	var cropped := AtlasTexture.new()
	cropped.atlas = MOCK_REFERENCE_FULL
	cropped.region = Rect2(1245, 590, 245, 230)
	return cropped
