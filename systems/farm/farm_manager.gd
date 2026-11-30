class_name FarmManager
extends Node

signal farm_cycle_started(cycle: FarmCycleData)
signal farm_ready(cycle: FarmCycleData)
signal carrots_harvested(result: HarvestResult)

const PLOT_COUNT := 3
const OTHER_CROP_SECONDS := {
	"lettuce": 21600.0,
	"tomato": 28800.0,
	"mushroom": 21600.0,
	"strawberry": 43200.0,
}

var data: VillageData
var farm := FarmData.new()
var buildings: BuildingManager
var village: VillageManager
var inventory: InventoryManager

func setup(v: VillageData, b: BuildingManager, vm: VillageManager, im: InventoryManager = null) -> void:
	data = v
	buildings = b
	village = vm
	inventory = im
	if not data.farm.is_empty():
		farm = FarmData.from_dict(data.farm)
	_ensure_plot_count()
	if not buildings.is_building_completed("carrot_farm") and _all_plots_empty():
		farm.state = FarmState.LOCKED
	elif buildings.is_building_completed("carrot_farm") and farm.state == FarmState.LOCKED:
		farm.state = FarmState.IDLE
	_repair()
	_refresh_aggregate_state()
	_sync()

func start_first_growth_cycle() -> Dictionary:
	if not buildings.is_building_completed("carrot_farm"):
		return {"ok": false, "reason": "小農田尚未完工"}
	if not data.conditions.claim_once("farm:first_cycle_created"):
		return {"ok": false, "reason": "第一輪已建立"}
	var result := start_growth_cycle_for_plot(1)
	if bool(result.get("ok", false)):
		village.claim_reward_once("farm:first_growth", 15)
	return result

func start_next_growth_cycle() -> Dictionary:
	var preferred := 1 if get_plot_state(1) == FarmState.IDLE else _first_idle_plot()
	if preferred < 0:
		return {"ok": false, "reason": "三塊土地都正在生長"}
	return start_growth_cycle_for_plot(preferred)

func get_growth_seconds(crop_id: String) -> float:
	return farm.growth_seconds if crop_id == "carrot" else float(OTHER_CROP_SECONDS.get(crop_id, 0.0))

func get_plot_crop_id(plot_index: int) -> String:
	var state := get_plot_state(plot_index)
	if state in [FarmState.GROWING, FarmState.READY]:
		return FarmCycleData.from_dict(farm.plot_cycles[plot_index]).crop_id
	return ""

func start_growth_cycle_for_plot(plot_index: int, crop_id := "carrot") -> Dictionary:
	if not buildings.is_building_completed("carrot_farm"):
		return {"ok": false, "reason": "小農田尚未完工"}
	if plot_index < 0 or plot_index >= PLOT_COUNT:
		return {"ok": false, "reason": "無效的土地"}
	if get_plot_state(plot_index) != FarmState.IDLE:
		return {"ok": false, "reason": "這塊土地已有作物"}
	var duration := get_growth_seconds(crop_id)
	if duration <= 0.0:
		return {"ok": false, "reason": "找不到這種種子"}
	var cycle := FarmCycleData.new()
	cycle.farm_cycle_id = "farm_%d_%d_%d" % [int(TimeManager.get_now() * 1000000.0), plot_index, randi_range(1000, 9999)]
	cycle.crop_id = crop_id
	cycle.started_at = TimeManager.get_now()
	cycle.ready_at = cycle.started_at + duration
	farm.plot_cycles[plot_index] = cycle.to_dict()
	village.register_farm_cycle_started()
	_refresh_aggregate_state()
	_sync()
	farm_cycle_started.emit(cycle)
	return {"ok": true, "reason": "", "cycle": cycle, "plot_index": plot_index}

func get_farm_state() -> String:
	_refresh_aggregate_state()
	return farm.state

func get_plot_state(plot_index: int) -> String:
	_import_legacy_cycle_if_needed()
	if plot_index < 0 or plot_index >= farm.plot_cycles.size():
		return FarmState.LOCKED
	var raw: Dictionary = farm.plot_cycles[plot_index]
	if raw.is_empty():
		return FarmState.IDLE if buildings != null and buildings.is_building_completed("carrot_farm") else FarmState.LOCKED
	var cycle := FarmCycleData.from_dict(raw)
	if cycle == null or cycle.is_harvested or farm.completed_cycle_ids.has(cycle.farm_cycle_id):
		return FarmState.IDLE
	return FarmState.READY if TimeManager.get_now() >= cycle.ready_at else FarmState.GROWING

func has_active_growth_cycle() -> bool:
	for index in PLOT_COUNT:
		if get_plot_state(index) == FarmState.GROWING:
			return true
	return false

func is_farm_ready() -> bool:
	for index in PLOT_COUNT:
		if get_plot_state(index) == FarmState.READY:
			return true
	return false

func get_plot_remaining_seconds(plot_index: int) -> float:
	if get_plot_state(plot_index) != FarmState.GROWING:
		return 0.0
	return maxf(float(farm.plot_cycles[plot_index].get("ready_at", 0.0)) - TimeManager.get_now(), 0.0)

func get_farm_remaining_seconds() -> float:
	var remaining := INF
	for index in PLOT_COUNT:
		if get_plot_state(index) == FarmState.GROWING:
			remaining = minf(remaining, get_plot_remaining_seconds(index))
	return 0.0 if is_inf(remaining) else remaining

func get_farm_ready_time() -> float:
	var cycle := get_current_farm_cycle()
	return cycle.ready_at if cycle != null else 0.0

func get_current_farm_cycle() -> FarmCycleData:
	_sync_legacy_cycle()
	return FarmCycleData.from_dict(farm.current_cycle) if not farm.current_cycle.is_empty() else null

func check_farm_ready_state() -> bool:
	var was_ready := farm.state == FarmState.READY
	_refresh_aggregate_state()
	_sync()
	if farm.state == FarmState.READY and not was_ready:
		for index in PLOT_COUNT:
			if get_plot_state(index) == FarmState.READY:
				farm_ready.emit(FarmCycleData.from_dict(farm.plot_cycles[index]))
				break
	return farm.state == FarmState.READY

func clear_growing_plot(plot_index: int) -> bool:
	if get_plot_state(plot_index) != FarmState.GROWING:
		return false
	farm.plot_cycles[plot_index] = {}
	_refresh_aggregate_state()
	_sync()
	return true

func harvest_carrots() -> HarvestResult:
	for index in PLOT_COUNT:
		if get_plot_state(index) == FarmState.READY and get_plot_crop_id(index) == "carrot":
			return harvest_plot(index)
	return null

func harvest_plot(plot_index: int) -> HarvestResult:
	if get_plot_state(plot_index) != FarmState.READY:
		return null
	var cycle := FarmCycleData.from_dict(farm.plot_cycles[plot_index])
	if cycle == null or cycle.is_harvested or farm.completed_cycle_ids.has(cycle.farm_cycle_id):
		return null
	var first := data.progress.total_harvest_count == 0
	farm.completed_cycle_ids.append(cycle.farm_cycle_id)
	cycle.is_harvested = true
	cycle.harvested_at = TimeManager.get_now()
	farm.plot_cycles[plot_index] = {}
	var amount := 10
	village.register_carrot_harvest(amount if cycle.crop_id == "carrot" else 0)
	village.add_village_experience(10)
	var result := HarvestResult.new()
	result.harvest_record_id = "harvest_%d_%d" % [int(cycle.harvested_at * 1000000.0), randi_range(1000, 9999)]
	result.farm_cycle_id = cycle.farm_cycle_id
	result.crop_id = cycle.crop_id
	result.amount = amount
	result.harvested_at = cycle.harvested_at
	result.village_experience_reward = 10
	result.is_first_harvest = first
	if inventory != null:
		inventory.add_item(cycle.crop_id, amount, "farm_harvest", result.harvest_record_id)
	_refresh_aggregate_state()
	_sync()
	carrots_harvested.emit(result)
	return result

func get_carrot_amount() -> int:
	return inventory.get_item_amount("carrot") if inventory != null else CarrotInventoryEntry.from_dict(data.carrot_inventory).amount

func get_total_harvest_count() -> int:
	return data.progress.total_harvest_count

func migrate_legacy_state(legacy_state: String, remaining_seconds: float) -> bool:
	if data == null or not buildings.is_building_completed("carrot_farm"):
		return false
	if not _all_plots_empty() or data.conditions.rewarded_keys.has("farm:first_cycle_created"):
		return false
	if legacy_state not in ["ready", "sprout", "growing"]:
		return false
	var now := TimeManager.get_now()
	var ready_at := now if legacy_state == "ready" else now + maxf(1.0, remaining_seconds + (30.0 if legacy_state == "sprout" else 0.0))
	farm.plot_cycles[1] = {"farm_cycle_id": "migrated_a_farm", "started_at": now - 60.0 if legacy_state == "ready" else now, "ready_at": ready_at}
	_refresh_aggregate_state()
	_sync()
	return true

func _ensure_plot_count() -> void:
	while farm.plot_cycles.size() < PLOT_COUNT:
		farm.plot_cycles.append({})
	if farm.plot_cycles.size() > PLOT_COUNT:
		farm.plot_cycles.resize(PLOT_COUNT)

func _import_legacy_cycle_if_needed() -> void:
	if farm.current_cycle.is_empty():
		return
	for raw: Dictionary in farm.plot_cycles:
		if not raw.is_empty():
			return
	farm.plot_cycles[1] = farm.current_cycle.duplicate(true)

func _all_plots_empty() -> bool:
	for raw: Dictionary in farm.plot_cycles:
		if not raw.is_empty():
			return false
	return true

func _first_idle_plot() -> int:
	for index in PLOT_COUNT:
		if get_plot_state(index) == FarmState.IDLE:
			return index
	return -1

func _refresh_aggregate_state() -> void:
	if buildings == null or not buildings.is_building_completed("carrot_farm"):
		farm.state = FarmState.LOCKED if _all_plots_empty() else farm.state
		_sync_legacy_cycle()
		return
	var any_growing := false
	for index in PLOT_COUNT:
		var plot_state := get_plot_state(index)
		if plot_state == FarmState.READY:
			farm.state = FarmState.READY
			_sync_legacy_cycle()
			return
		if plot_state == FarmState.GROWING:
			any_growing = true
	farm.state = FarmState.GROWING if any_growing else FarmState.IDLE
	_sync_legacy_cycle()

func _sync_legacy_cycle() -> void:
	farm.current_cycle = {}
	if farm.plot_cycles.size() > 1 and not farm.plot_cycles[1].is_empty():
		farm.current_cycle = farm.plot_cycles[1].duplicate(true)
		return
	for raw: Dictionary in farm.plot_cycles:
		if not raw.is_empty():
			farm.current_cycle = raw.duplicate(true)
			return

func _repair() -> void:
	for index in PLOT_COUNT:
		var raw: Dictionary = farm.plot_cycles[index]
		if raw.is_empty():
			continue
		var cycle := FarmCycleData.from_dict(raw)
		if cycle == null or cycle.farm_cycle_id.is_empty() or cycle.ready_at < cycle.started_at or cycle.is_harvested or farm.completed_cycle_ids.has(cycle.farm_cycle_id):
			farm.plot_cycles[index] = {}

func _sync() -> void:
	_sync_legacy_cycle()
	data.farm = farm.to_dict()
