class_name ActiveTravelData
extends Resource

@export var travel_id := ""
@export var actual_destination := ""
@export var food_id := "bread"
@export var item_id := "none"
@export var started_at := 0.0
@export var completes_at := 0.0
@export var fixed_result: Dictionary = {}
@export var food_consumed := false

func to_dict() -> Dictionary:
	return {
		"travel_id": travel_id,
		"actual_destination": actual_destination,
		"food_id": food_id,
		"item_id": item_id,
		"started_at": started_at,
		"completes_at": completes_at,
		"fixed_result": fixed_result.duplicate(true),
		"food_consumed": food_consumed
	}

static func from_dict(data: Dictionary) -> ActiveTravelData:
	var value := ActiveTravelData.new()
	value.travel_id = str(data.get("travel_id", ""))
	value.actual_destination = str(data.get("actual_destination", ""))
	value.food_id = str(data.get("food_id", "bread"))
	value.item_id = str(data.get("item_id", "none"))
	value.started_at = maxf(0.0, float(data.get("started_at", 0.0)))
	value.completes_at = maxf(value.started_at, float(data.get("completes_at", value.started_at)))
	if data.get("fixed_result", {}) is Dictionary:
		value.fixed_result = data.get("fixed_result", {}).duplicate(true)
	value.food_consumed = bool(data.get("food_consumed", false))
	return value

func is_valid() -> bool:
	return not travel_id.is_empty() and not actual_destination.is_empty() and completes_at >= started_at
