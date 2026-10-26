class_name TravelPreparationData
extends Resource

const DEFAULT_FROG_ID := "amy"

@export var frog_id := DEFAULT_FROG_ID
@export var food_id := "bread"
@export var item_id := "none"
@export var destination_preference := "auto"
@export var prepared_at := 0.0

func to_dict() -> Dictionary:
	return {
		"frog_id": frog_id,
		"food_id": food_id,
		"item_id": item_id,
		"destination_preference": destination_preference,
		"prepared_at": prepared_at
	}

static func from_dict(data: Dictionary) -> TravelPreparationData:
	var value := TravelPreparationData.new()
	value.frog_id = str(data.get("frog_id", DEFAULT_FROG_ID)).strip_edges().to_lower()
	if value.frog_id.is_empty(): value.frog_id = DEFAULT_FROG_ID
	value.food_id = str(data.get("food_id", "bread"))
	if value.food_id.is_empty(): value.food_id = "bread"
	value.item_id = str(data.get("item_id", "none"))
	if value.item_id.is_empty(): value.item_id = "none"
	value.destination_preference = str(data.get("destination_preference", "auto"))
	if value.destination_preference.is_empty(): value.destination_preference = "auto"
	value.prepared_at = maxf(0.0, float(data.get("prepared_at", 0.0)))
	return value
