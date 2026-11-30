class_name FarmCycleData
extends Resource

const CROP_NAMES := {
	"lettuce": "生菜",
	"tomato": "番茄",
	"carrot": "胡蘿蔔",
	"mushroom": "蘑菇",
	"strawberry": "草莓",
}

@export var farm_cycle_id := ""
@export var crop_id := "carrot"
@export var started_at := 0.0
@export var ready_at := 0.0
@export var harvested_at := 0.0
@export var is_harvested := false
func to_dict() -> Dictionary: return {"farm_cycle_id": farm_cycle_id, "crop_id": crop_id, "started_at": started_at, "ready_at": ready_at, "harvested_at": harvested_at, "is_harvested": is_harvested}
static func from_dict(d: Dictionary) -> FarmCycleData:
	var cycle := FarmCycleData.new()
	cycle.farm_cycle_id = str(d.get("farm_cycle_id", ""))
	var saved_crop := str(d.get("crop_id", "carrot"))
	cycle.crop_id = saved_crop if CROP_NAMES.has(saved_crop) else "carrot"
	cycle.started_at = float(d.get("started_at", 0.0))
	cycle.ready_at = float(d.get("ready_at", 0.0))
	cycle.harvested_at = float(d.get("harvested_at", 0.0))
	cycle.is_harvested = bool(d.get("is_harvested", false))
	return cycle
