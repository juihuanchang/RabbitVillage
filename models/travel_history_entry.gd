class_name TravelHistoryEntry
extends Resource

const SETTLEMENT_PENDING := "pending"
const SETTLEMENT_COMPLETED := "completed"

@export var travel_id := ""
@export var destination := ""
@export var completed_at := 0.0
@export var journal_id := ""
@export var photo_ids: Array[String] = []
@export var souvenir_ids: Array[String] = []
@export var settlement_state := SETTLEMENT_PENDING
@export var reward_applied := false
@export var journal_generated := false

func to_dict() -> Dictionary:
	return {
		"travel_id": travel_id,
		"destination": destination,
		"completed_at": completed_at,
		"journal_id": journal_id,
		"photo_ids": photo_ids.duplicate(),
		"souvenir_ids": souvenir_ids.duplicate(),
		"settlement_state": settlement_state,
		"reward_applied": reward_applied,
		"journal_generated": journal_generated
	}

static func from_dict(data: Dictionary) -> TravelHistoryEntry:
	var value := TravelHistoryEntry.new()
	value.travel_id = str(data.get("travel_id", ""))
	value.destination = str(data.get("destination", data.get("actual_destination", "")))
	value.completed_at = maxf(0.0, float(data.get("completed_at", 0.0)))
	value.journal_id = str(data.get("journal_id", ""))
	for raw: Variant in data.get("photo_ids", data.get("photos", [])):
		var id := str(raw)
		if not id.is_empty() and not value.photo_ids.has(id): value.photo_ids.append(id)
	for raw: Variant in data.get("souvenir_ids", data.get("souvenirs", [])):
		var id := str(raw)
		if not id.is_empty() and not value.souvenir_ids.has(id): value.souvenir_ids.append(id)
	value.settlement_state = str(data.get("settlement_state", SETTLEMENT_PENDING))
	if value.settlement_state not in [SETTLEMENT_PENDING, SETTLEMENT_COMPLETED]: value.settlement_state = SETTLEMENT_PENDING
	value.reward_applied = bool(data.get("reward_applied", false))
	value.journal_generated = bool(data.get("journal_generated", not value.journal_id.is_empty()))
	return value
