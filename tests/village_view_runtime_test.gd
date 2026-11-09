extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := (load("res://scenes  場景/home/HomePage.tscn") as PackedScene).instantiate()
	root.add_child(home)
	for frame in 5: await process_frame
	var player := home.get_node("Background/Player") as RabbitCharacter
	_expect(player.is_developer_test_mode(), "test uses isolated DEV save")
	_expect(str(player.save_manager.get_active_save_paths().primary) == "user://save_dev.json", "formal save path is not selected")
	var player_id := player.get_instance_id()
	var manager_id := player.activity_manager.get_instance_id()
	var active_activity_before: Variant = player.activity_manager.active_activity
	var journal_count := player.get_journal_count()
	print("DEV_BUILDING_STATES cafe=%s farm=%s" % [player.building_manager.get_building_state("coffee_shop"), player.building_manager.get_building_state("carrot_farm")])
	var building_records := player.village_data.building_records.duplicate(true)
	var room := home.get_node("Background/RoomHotspots")
	var village := home.get_node("VillageView")
	var navigation := home.get_node("HomeMinimalUI")
	_expect(not village.active and room.room_active, "starts in the cottage")
	_expect(navigation.switch_to_page("village"), "village opens")
	_expect(village.active and not room.room_active, "only village hotspots are active")
	_expect(not home.get_node("Background/Sprite2D").visible, "cottage art is hidden")
	_expect(not room.activate_hotspot("cave_bed"), "hidden cottage hotspot is blocked")
	for repeat in 10:
		_expect(navigation.switch_to_page("home"), "cottage reopens")
		_expect(not village.activate_hotspot("shop"), "hidden village hotspot is blocked")
		_expect(navigation.switch_to_page("village"), "village reopens")
	_expect(player.get_instance_id() == player_id and player.activity_manager.get_instance_id() == manager_id, "player and manager identities survive rapid switches")
	_expect(village.hotspots.size() == 9, "nine village map hotspots exist")
	_expect(village.activate_hotspot("shop"), "shop hotspot opens")
	_expect(home.get_node("VillageEconomyUI").shop_window.visible, "existing shop window is visible")
	home.get_node("VillageEconomyUI").call("_close_windows")
	_expect(village.activate_hotspot("forest"), "forest hotspot opens")
	_expect(home.get_node("HomeActivityUI").location_popup.visible, "forest activity window is visible")
	home.get_node("HomeActivityUI").location_popup.hide()
	_expect(village.activate_hotspot("lake"), "lake hotspot opens")
	_expect(home.get_node("CanvasLayer/AUI/ActivityPopup").visible, "lake activity popup is visible")
	home.get_node("CanvasLayer/AUI/ActivityPopup").hide()
	var cafe_completed := player.building_manager.is_building_completed("coffee_shop")
	_expect(village.activate_hotspot("cafe"), "cafe hotspot responds")
	var building := home.get_node("VillageBuildingUI")
	if cafe_completed:
		_expect(building.cafe_view != null and building.cafe_view.visible, "completed cafe opens existing view")
		building.cafe_view.hide()
	else:
		_expect(building.cafe_view == null or not building.cafe_view.visible, "locked cafe cannot be entered")
		building.call("_close_modal")
	await process_frame
	if not cafe_completed:
		player.village_data.building_records["coffee_shop"] = {"building_id": "coffee_shop", "state": BuildingState.COMPLETED}
		_expect(village.activate_hotspot("cafe"), "in-memory completed cafe responds")
		_expect(building.cafe_view != null and building.cafe_view.visible, "in-memory completed cafe opens existing view")
		if building.cafe_view != null: building.cafe_view.hide()
		player.village_data.building_records.erase("coffee_shop")
	var farm_state_before: Variant = building.farm_state
	_expect(village.activate_hotspot("garden"), "garden hotspot responds")
	_expect(building.farm_state == farm_state_before, "opening garden does not change farm state")
	building.call("_close_modal")
	await process_frame
	if not player.building_manager.is_building_completed("carrot_farm"):
		player.village_data.building_records["carrot_farm"] = {"building_id": "carrot_farm", "state": BuildingState.COMPLETED}
		_expect(village.activate_hotspot("garden"), "in-memory completed farm responds")
		building.call("_close_modal")
		player.village_data.building_records.erase("carrot_farm")
		await process_frame
	_expect(village.activate_hotspot("village_info"), "village sign responds")
	_expect(building.village_info_window.visible, "existing village info opens")
	building.village_info_window.hide()
	await process_frame
	_expect(village.activate_hotspot("notice_board"), "notice board map hotspot responds")
	building.call("_close_modal")
	await process_frame
	_expect(village.activate_hotspot("rest_pavilion"), "rest pavilion map hotspot responds")
	building.call("_close_modal")
	await process_frame
	navigation.toggle_menu("diary")
	_expect(home.get_node("JournalBookUI").is_open(), "diary opens from village")
	home.get_node("JournalBookUI").close_window()
	_expect(village.active and navigation.selected_page == "village", "diary closes back to village")
	_expect(village.activate_hotspot("house"), "house hotspot returns home")
	_expect(room.room_active and not village.active, "cottage hotspots restored")
	_expect(player.get_instance_id() == player_id and player.activity_manager.get_instance_id() == manager_id, "same player remains")
	_expect(player.get_journal_count() == journal_count, "switching does not create journals")
	_expect(player.activity_manager.active_activity == active_activity_before, "switching does not start or settle an activity")
	_expect(player.village_data.building_records == building_records, "switching does not alter buildings")
	if failures.is_empty():
		print("VILLAGE_VIEW_RUNTIME_TEST_OK")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _expect(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
