extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_test_formal_unlock_flow()
	_test_old_save_restore()
	_test_developer_building_flow()
	_test_save_path_isolation()
	if failures.is_empty():
		print("DEVELOPER_TEST_MODE_RUNTIME_TESTS_OK")
		quit(0)
	else:
		for message: String in failures:
			push_error(message)
		quit(1)

func _test_formal_unlock_flow() -> void:
	var data := VillageData.new()
	var rabbit := RabbitData.new()
	var buildings := BuildingManager.new()
	buildings.setup(data)
	var growth := GrowthManager.new()
	growth.setup(rabbit)
	var events := VillageEventManager.new()
	events.setup(data, rabbit, buildings, growth)
	_expect(buildings.get_building_state("rest_pavilion") == BuildingState.LOCKED, "A: fresh formal save must start locked")
	var pending := events.check_event_conditions()
	_expect(pending != null and pending.event_id == "village_rest_pavilion_001", "A: first formal village event must become pending")
	var confirmed := events.confirm_event("village_rest_pavilion_001")
	_expect(confirmed != null and buildings.get_building_state("rest_pavilion") == BuildingState.AVAILABLE, "A: confirming the formal event must unlock the building manager")

func _test_old_save_restore() -> void:
	var old_data := VillageData.from_dict({
		"unlocked_building_ids": ["coffee_shop", "rest_pavilion"],
		"building_records": {"coffee_shop": {"building_id": "coffee_shop", "slot_id": "Slot02", "state": BuildingState.COMPLETED}}
	})
	var buildings := BuildingManager.new()
	buildings.setup(old_data)
	_expect(buildings.get_building_state("coffee_shop") == BuildingState.COMPLETED, "B: old completed building must restore")
	_expect(buildings.get_building_state("rest_pavilion") == BuildingState.AVAILABLE, "B: old unlocked building must restore")
	_expect(str(old_data.building_records.coffee_shop.slot_id) == "Slot02", "B: old building slot must restore")

func _test_developer_building_flow() -> void:
	var data := VillageData.new()
	var buildings := BuildingManager.new()
	buildings.setup(data)
	for building_id: String in VillageData.FORMAL_BUILDINGS:
		buildings.unlock_building(building_id)
	_expect(buildings.get_completed_buildings().is_empty(), "C: developer unlock must not mark buildings completed")
	var inventory := InventoryManager.new()
	var currency := CurrencyManager.new()
	var village := VillageManager.new()
	village.setup(data)
	var construction := ConstructionManager.new()
	construction.setup(data, buildings, village)
	buildings.setup_economy(currency, inventory, construction)
	var definition := buildings.get_building("coffee_shop")
	currency.add_coins(definition.coin_cost, "developer_test", "test")
	for item_id: String in definition.material_costs:
		inventory.add_item(item_id, int(definition.material_costs[item_id]), "developer_test", "test")
	var placed := buildings.place_building("coffee_shop", "Slot01")
	_expect(bool(placed.get("ok", false)), "D: supplied resources must allow normal placement")
	_expect(currency.get_coin_amount() == 0, "D: normal placement must deduct coins")
	for item_id: String in definition.material_costs:
		_expect(inventory.get_item_amount(item_id) == 0, "D: normal placement must deduct " + item_id)
	var completed := construction.complete_active_construction_for_testing()
	_expect(completed != null and completed.reward_applied, "E: fast completion must use the formal reward path")
	_expect(buildings.is_building_completed("coffee_shop"), "E: fast completion must complete the building")

func _test_save_path_isolation() -> void:
	var saves := SaveManager.new()
	saves.configure_developer_test_mode(true)
	var dev_paths := saves.get_active_save_paths()
	_expect(dev_paths.primary == "user://save_dev.json", "C/F: developer mode must use save_dev.json")
	_expect(dev_paths.backup == "user://save_dev_backup.json" and dev_paths.temp == "user://save_dev_temp.json", "F: developer backup/temp paths must be isolated")
	saves.configure_developer_test_mode(false)
	var formal_paths := saves.get_active_save_paths()
	_expect(formal_paths.primary == "user://save.json", "G: formal mode must return to save.json")
	_expect(formal_paths.primary != dev_paths.primary, "G: formal and developer saves must not share a path")

func _expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
