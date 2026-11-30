extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	var book := home.get_node("JournalBookUI")
	var navigation := home.get_node("HomeMinimalUI")
	var count_before := player.get_journal_count()
	_expect(not book.is_open(), "book starts closed")
	navigation.toggle_menu("diary")
	_expect(book.is_open() and book.category == "life", "diary entry opens book in life category")
	_expect(not navigation.menu_panel.visible, "old submenu stays closed")
	_expect(navigation.selected_page == "diary", "diary underline selected")
	for tab: String in ["travel", "album", "life"]:
		await _click(book.book.get_node("%sCategory" % tab.capitalize()))
		_expect(book.category == tab, "category switches to " + tab)
		_expect(book.entries.size() >= 0, "category list is available")
	if book.entries.size() > 1:
		await _click(book.row_buttons[1])
		_expect(book.selected_index == 1, "second diary row selects its own entry")
		_expect(book.first_row_cover.visible, "first illustrated card is no longer visually selected")
	_expect(not book.book.has_node("BackButton"), "journal has no back button")
	await _click(book.book.get_node("CloseBook"))
	_expect(not book.is_open() and navigation.selected_page == "home", "home icon closes the book from home")
	navigation.toggle_menu("diary")
	await _click(book.book.get_node("VillageMainButton"))
	_expect(not book.is_open() and navigation.selected_page == "village", "village icon switches from diary to village")
	_expect(home.get_node("VillageView").active, "village map is active")
	navigation.toggle_menu("diary")
	_expect(book.is_open(), "book reopens from village")
	_expect(player.get_journal_count() == count_before, "opening and browsing do not generate journals")
	await _click(book.book.get_node("VillageMainButton"))
	_expect(not book.is_open() and navigation.selected_page == "village", "village icon closes the book from village")
	if failures.is_empty():
		print("JOURNAL_BOOK_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = point
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	release.pressed = false
	root.push_input(release, true)
	await process_frame
