class_name TravelManager
extends Node

signal travel_preparation_changed(preparation: TravelPreparationData)
signal travel_started(active_travel: ActiveTravelData)
signal travel_completed(history: TravelHistoryEntry)

var _inventory: InventoryManager
var _preparation := TravelPreparationData.new()
var _active_travel: ActiveTravelData
var _history: Array[TravelHistoryEntry] = []
var _id_sequence := 0

func setup(inventory: InventoryManager, preparation: Dictionary = {}, active_travel: Dictionary = {}, history: Array = []) -> void:
	_inventory = inventory
	_preparation = TravelPreparationData.from_dict(preparation)
	_active_travel = null
	_history.clear()
	var seen := {}
	for raw: Variant in history:
		if not (raw is Dictionary): continue
		var entry := TravelHistoryEntry.from_dict(raw)
		if entry.travel_id.is_empty() or seen.has(entry.travel_id): continue
		seen[entry.travel_id] = true
		_history.append(entry)
	if not active_travel.is_empty():
		var restored := ActiveTravelData.from_dict(active_travel)
		if restored.is_valid() and not seen.has(restored.travel_id): _active_travel = restored

func prepare_travel(food_id := "bread", item_id := "none", destination_preference := "auto", prepared_at := -1.0) -> TravelPreparationData:
	return prepare_travel_for_frog(TravelPreparationData.DEFAULT_FROG_ID, food_id, item_id, destination_preference, prepared_at)

func prepare_travel_for_frog(frog_id: String, food_id := "bread", item_id := "none", destination_preference := "auto", prepared_at := -1.0) -> TravelPreparationData:
	if _preparation_locked(): return null
	if item_id != "none" or food_id == "none" or _inventory == null or not _inventory.has_item(food_id, 1): return null
	var value := TravelPreparationData.new()
	value.frog_id = frog_id.strip_edges().to_lower()
	if value.frog_id.is_empty(): value.frog_id = TravelPreparationData.DEFAULT_FROG_ID
	value.food_id = food_id if not food_id.is_empty() else "bread"
	value.item_id = item_id if not item_id.is_empty() else "none"
	value.destination_preference = destination_preference if not destination_preference.is_empty() else "auto"
	value.prepared_at = TimeManager.get_now() if prepared_at < 0.0 else maxf(0.0, prepared_at)
	_preparation = value
	travel_preparation_changed.emit(value)
	return value

func cancel_preparation() -> bool:
	if _preparation_locked(): return false
	_preparation = TravelPreparationData.new()
	travel_preparation_changed.emit(_preparation)
	return true

func is_preparation_locked() -> bool:
	return _preparation_locked()

func _preparation_locked() -> bool:
	if _active_travel != null: return true
	for entry: TravelHistoryEntry in _history:
		if entry.settlement_state == TravelHistoryEntry.SETTLEMENT_PENDING: return true
	return false

func can_start_travel(actual_destination: String) -> Dictionary:
	if _active_travel != null: return {"ok": false, "reason": "travel_already_active"}
	if actual_destination.strip_edges().is_empty(): return {"ok": false, "reason": "destination_required"}
	if _preparation.food_id != "none" and (_inventory == null or not _inventory.has_item(_preparation.food_id, 1)):
		return {"ok": false, "reason": "food_missing"}
	return {"ok": true, "reason": ""}

func start_travel(actual_destination: String, duration_seconds: float, fixed_result: Dictionary, started_at := -1.0) -> Dictionary:
	var check := can_start_travel(actual_destination)
	if not bool(check.ok): return check
	var now := TimeManager.get_now() if started_at < 0.0 else maxf(0.0, started_at)
	var travel := ActiveTravelData.new()
	travel.travel_id = _next_unique_id(now)
	travel.actual_destination = actual_destination.strip_edges()
	travel.food_id = _preparation.food_id
	travel.item_id = _preparation.item_id
	travel.started_at = now
	travel.completes_at = now + maxf(0.1, duration_seconds)
	travel.fixed_result = fixed_result.duplicate(true)
	if travel.food_id != "none":
		if not _inventory.remove_item(travel.food_id, 1, "travel_departure", travel.travel_id):
			return {"ok": false, "reason": "food_transaction_failed"}
		travel.food_consumed = true
	_active_travel = travel
	travel_started.emit(travel)
	return {"ok": true, "reason": "", "active_travel": travel}

func complete_active_travel(completed_at := -1.0, journal_id := "", photo_ids: Array[String] = [], souvenir_ids: Array[String] = []) -> TravelHistoryEntry:
	if _active_travel == null: return null
	var now := TimeManager.get_now() if completed_at < 0.0 else maxf(0.0, completed_at)
	if now < _active_travel.completes_at: return null
	var existing := get_history_entry(_active_travel.travel_id)
	if existing != null:
		_active_travel = null
		return existing
	var entry := TravelHistoryEntry.new()
	entry.travel_id = _active_travel.travel_id
	entry.destination = _active_travel.actual_destination
	entry.completed_at = now
	entry.journal_id = journal_id
	entry.photo_ids = photo_ids.duplicate()
	entry.souvenir_ids = souvenir_ids.duplicate()
	entry.journal_generated = not journal_id.is_empty()
	entry.settlement_state = TravelHistoryEntry.SETTLEMENT_PENDING
	_history.append(entry)
	_active_travel = null
	travel_completed.emit(entry)
	return entry

func mark_settled(travel_id: String, reward_applied: bool, journal_id := "") -> bool:
	var entry := get_history_entry(travel_id)
	if entry == null or entry.settlement_state == TravelHistoryEntry.SETTLEMENT_COMPLETED: return false
	entry.reward_applied = reward_applied
	if not journal_id.is_empty(): entry.journal_id = journal_id; entry.journal_generated = true
	entry.settlement_state = TravelHistoryEntry.SETTLEMENT_COMPLETED
	return true

func has_active_travel() -> bool: return _active_travel != null
func get_active_travel() -> ActiveTravelData: return _active_travel
func get_preparation() -> TravelPreparationData: return _preparation
func get_history() -> Array[TravelHistoryEntry]: return _history.duplicate()
func get_history_entry(travel_id: String) -> TravelHistoryEntry:
	for entry: TravelHistoryEntry in _history:
		if entry.travel_id == travel_id: return entry
	return null
func get_remaining_seconds() -> float:
	return maxf(0.0, _active_travel.completes_at - TimeManager.get_now()) if _active_travel != null else 0.0
func preparation_to_dict() -> Dictionary: return _preparation.to_dict()
func active_travel_to_dict() -> Dictionary: return _active_travel.to_dict() if _active_travel != null else {}
func history_to_array() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: TravelHistoryEntry in _history: result.append(entry.to_dict())
	return result

func _next_unique_id(at: float) -> String:
	while true:
		_id_sequence += 1
		var candidate := "travel_%d_%d" % [int(at * 1000000.0), _id_sequence]
		if (_active_travel == null or _active_travel.travel_id != candidate) and get_history_entry(candidate) == null: return candidate
	return ""
