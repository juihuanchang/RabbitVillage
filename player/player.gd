class_name RabbitCharacter
extends CharacterBody2D

signal rabbit_status_changed(rabbit: RabbitData)
signal frog_poked(action_name: StringName)
signal room_spot_interaction_started(spot_id: String)
signal room_spot_interaction_finished(spot_id: String, completed: bool)

@export_category("Rabbit")
@export var rabbit_name := "Amy"
@export_range(0, 100) var initial_hunger := 70
@export_range(0, 100) var initial_mood := 70
@export_range(0, 100) var initial_energy := 70
@export_category("Movement")
@export var speed := 300.0
@export var auto_hop_enabled := true
@export var auto_hop_speed := 115.0
@export var room_enter_wait_seconds := 3.0
@export var roam_rest_min_seconds := 3.0
@export var roam_rest_max_seconds := 7.0
@export var room_bounds := Rect2(140.0, 520.0, 1640.0, 460.0)

const FROG_ACTIONS_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrogActions.png")
const FROG_DRINK_TEXTURE := preload("res://assets 美術、音效等素材(不放程式)/characters/MantouFrogDrink.png")
const FROG_ACTION_REGIONS := {
	&"flatten": Rect2(0, 0, 520, 390),
	&"peek": Rect2(520, 0, 520, 390),
	&"curl": Rect2(0, 390, 520, 390),
	&"daydream": Rect2(520, 390, 520, 390),
}
const CUTE_REST_ACTIONS: Array[StringName] = [&"flatten", &"peek", &"curl", &"daydream"]
const HOME_REST_ACTIONS: Array[StringName] = [&"flatten", &"daydream"]
const PRE_HOP_STAND_UP_SECONDS := 0.35
const POKE_COOLDOWN_SECONDS := 0.35
const POKE_HITBOX_SIZE := Vector2(150.0, 125.0)
const POKE_HITBOX_OFFSET := Vector2(0.0, -8.0)
const POKE_REACTION_TEXTS := {
	&"flatten": ["軟綿綿趴扁了…", "咕啾～", "變成扁扁小饅頭…"],
	&"peek": ["！？", "好奇地探頭看你", "盯——"],
	&"curl": ["縮成一顆小饅頭！", "圓滾滾～", "害羞地縮起來了"],
	&"daydream": ["……", "正在放空發呆…", "思緒飄走了…"],
}
const ROOM_SPOT_MOVE_SPEED := 260.0
const ROOM_SPOT_CONFIG := {
	"cave_bed": {
		"target": Vector2(228.0, 622.0),
		"exit": Vector2(390.0, 725.0),
		"duration": 8.0,
		"energy_gain": 8,
		"mood_gain": 4,
		"start_text": "鑽進軟綿綿的洞穴床…",
		"loop_texts": ["Zzz…", "呼嚕呼嚕…", "好溫暖…"],
		"done_text": "睡得好舒服～ 體力 +8  心情 +4",
		"wake_text": "揉揉眼睛醒來了！",
		"face_left": false,
	},
	"water_basin": {
		"target": Vector2(598.0, 584.0),
		"exit": Vector2(615.0, 742.0),
		"duration": 7.5,
		"energy_gain": 4,
		"mood_gain": 8,
		"start_text": "撲通！潛進涼涼的水盆裡…",
		"loop_texts": ["咕嚕咕嚕…", "只露眼睛發呆中…", "水涼涼的好舒服～"],
		"done_text": "泡完水神清氣爽！心情 +8  體力 +4",
		"wake_text": "甩甩水珠跳出來了！",
		"face_left": false,
	},
}

class _SpotVisualEffect extends Node2D:
	var mode := ""
	var elapsed := 0.0

	func _draw() -> void:
		if mode == "water_basin":
			for ring_idx in 2:
				var phase := fmod(elapsed * 0.55 + float(ring_idx) * 0.5, 1.0)
				var rx := lerpf(46.0, 82.0, phase)
				var ry := lerpf(9.0, 17.0, phase)
				var alpha := (1.0 - phase) * 0.52
				var color := Color(0.86, 0.97, 1.0, alpha)
				var pts := PackedVector2Array()
				for step in 33:
					var angle := TAU * float(step) / 32.0
					pts.append(Vector2(cos(angle) * rx, 16.0 + sin(angle) * ry))
				draw_polyline(pts, color, 2.0, true)
			for drop_idx in 2:
				var dphase := fmod(elapsed * 0.7 + float(drop_idx) * 0.5, 1.0)
				var bx := -10.0 + float(drop_idx) * 18.0 + sin(dphase * TAU) * 2.5
				var by := 12.0 - dphase * 22.0
				var ba := sin(dphase * PI) * 0.8
				draw_circle(Vector2(bx, by), lerpf(2.8, 4.4, dphase), Color(0.92, 0.98, 1.0, ba * 0.45))
				draw_arc(Vector2(bx, by), lerpf(2.8, 4.4, dphase), 0.0, TAU, 16, Color(0.75, 0.92, 0.98, ba), 1.4, true)
		elif mode == "cave_bed":
			var font := ThemeDB.fallback_font
			if font == null:
				return
			for z_idx in 3:
				var zphase := fmod(elapsed * 0.45 + float(z_idx) * 0.33, 1.0)
				var drift_x := 22.0 + float(z_idx) * 14.0 + sin(zphase * TAU) * 5.0
				var drift_y := -42.0 - zphase * 58.0
				var alpha := sin(zphase * PI) * 0.85
				var font_size := int(lerpf(16.0, 25.0, zphase))
				var glyph := "Z" if z_idx == 2 else "z"
				draw_string(font, Vector2(drift_x, drift_y), glyph, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(0.36, 0.29, 0.22, alpha))

var _roam_origin: Vector2
var _roam_target: Vector2
var _roam_wait := 3.0
var _in_home_room := true
var _base_sprite_scale := Vector2(0.32, 0.32)
var _base_sprite_pos := Vector2(0.0, -10.0)
var _current_idle_action: StringName = &""
var _last_idle_action: StringName = &""
var _idle_action_tween: Tween
var _home_rest_action_elapsed := 0.0
var _was_manually_moving := false
var _poke_cooldown := 0.0
var _reaction_bubble: PanelContainer
var _reaction_label: Label
var _reaction_tween: Tween
var _room_spot_id := ""
var _room_spot_phase := ""
var _room_spot_elapsed := 0.0
var _room_spot_bubble_elapsed := 0.0
var _room_spot_loop_index := 0
var _room_spot_switched_mid := false
var _spot_effect: _SpotVisualEffect

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var character_sprite: AnimatedSprite2D = $Sprite2D

var rabbit_data: RabbitData
var activity_manager := ActivityManager.new()
var rabbit_manager := RabbitManager.new()
var diary_manager := DiaryManager.new()
var save_manager := SaveManager.new()
var growth_manager := GrowthManager.new()
var growth_album_manager := GrowthAlbumManager.new()
var village_manager := VillageManager.new()
var building_manager := BuildingManager.new()
var construction_manager := ConstructionManager.new()
var village_event_manager := VillageEventManager.new()
var building_interaction_manager := BuildingInteractionManager.new()
var farm_manager := FarmManager.new()
var notice_manager := NoticeManager.new()
var village_history_manager := VillageHistoryManager.new()
var inventory_manager := InventoryManager.new()
var currency_manager := CurrencyManager.new()
var reward_manager := RewardManager.new()
var life_event_manager := LifeEventManager.new()
var food_manager := FoodManager.new()
var daily_shop_manager := DailyShopManager.new()
var shop_manager := ShopManager.new()
var cooking_manager := CookingManager.new()
var life_location_manager := LifeLocationManager.new()
var resident_manager := ResidentManager.new()
var travel_manager := TravelManager.new()
var village_data: VillageData
var _save_requested := false
var _home_tick_elapsed := 0.0
var _system_poll_elapsed := 0.0
var _last_village_stage := 0
var developer_test_mode := false

const SYSTEM_POLL_INTERVAL := 0.5
const HOME_TICK_SECONDS := 15.0
const HOME_ENERGY_GAIN := 5
const HOME_HUNGER_LOSS := 2
const HOME_MOOD_LOSS := 2

func _ready() -> void:
	_roam_origin = position
	_roam_target = position
	_roam_wait = room_enter_wait_seconds
	_base_sprite_scale = character_sprite.scale
	_base_sprite_pos = character_sprite.position
	_setup_cute_action_animations()
	_create_reaction_bubble()
	_create_spot_effect()
	get_tree().auto_accept_quit = false
	_attach_system_managers()
	load_game_state()
	_connect_system_signals()
	_restore_pending_system_state()
	_on_village_state_changed()
	rabbit_status_changed.emit(rabbit_data)


func _attach_system_managers() -> void:
	for manager: Node in [activity_manager, rabbit_manager, diary_manager, save_manager, growth_manager, growth_album_manager, village_manager, building_manager, construction_manager, village_event_manager, building_interaction_manager, farm_manager, notice_manager, village_history_manager, inventory_manager, currency_manager, reward_manager, life_event_manager, food_manager, daily_shop_manager, shop_manager, cooking_manager, life_location_manager, resident_manager, travel_manager]:
		add_child(manager)


func load_game_state() -> void:
	developer_test_mode = OS.is_debug_build() and not OS.get_cmdline_user_args().has("--formal-save")
	save_manager.configure_developer_test_mode(developer_test_mode)
	save_manager.setup(rabbit_manager, diary_manager, activity_manager, growth_manager, growth_album_manager)
	rabbit_data = save_manager.load_or_create(
		RabbitData.new(rabbit_name, initial_hunger, initial_mood, initial_energy)
	)
	growth_manager.setup(rabbit_data)
	village_data = VillageData.from_dict(rabbit_data.village_data)
	inventory_manager.setup({"carrot": village_data.carrot_inventory})
	travel_manager.setup(inventory_manager)
	currency_manager.setup()
	life_event_manager.setup(inventory_manager, growth_manager, village_event_manager)
	reward_manager.setup(inventory_manager, currency_manager)
	activity_manager.setup(rabbit_data, reward_manager, life_event_manager, growth_manager)
	rabbit_manager.setup(rabbit_data)
	food_manager.setup(inventory_manager, rabbit_data, activity_manager, life_event_manager, growth_manager, village_event_manager)
	shop_manager.setup(inventory_manager, currency_manager, daily_shop_manager)
	cooking_manager.setup(inventory_manager)
	life_location_manager.setup(rabbit_data, food_manager)
	life_event_manager.setup_week6(shop_manager, cooking_manager, life_location_manager, food_manager)
	shop_manager.refresh_product_unlocks(rabbit_data.mood, life_event_manager.get_completed_event_ids())
	village_manager.setup(village_data)
	building_manager.setup(village_data)
	construction_manager.setup(village_data, building_manager, village_manager)
	building_manager.setup_economy(currency_manager, inventory_manager, construction_manager)
	resident_manager.setup(rabbit_data, building_manager, growth_manager, inventory_manager)
	activity_manager.setup_cafe(building_manager, currency_manager)
	activity_manager.setup_residents(resident_manager)
	village_manager.setup_snapshot_sources(building_manager, growth_manager, life_event_manager)
	village_manager.setup_late_game(rabbit_data, activity_manager, diary_manager)
	village_manager.setup_residents(resident_manager)
	life_event_manager.setup_week7(building_manager, activity_manager, village_manager, currency_manager)
	life_event_manager.setup_week9(resident_manager)
	if life_event_manager.has_completed_life_event("cafe_barista_arrives_001"): resident_manager.unlock_resident("cafe_owner")
	growth_manager.set_completed_life_event_ids(life_event_manager.get_completed_event_ids())
	village_event_manager.setup(village_data, rabbit_data, building_manager, growth_manager)
	farm_manager.setup(village_data, building_manager, village_manager, inventory_manager)
	building_interaction_manager.setup(village_data, rabbit_data, activity_manager, building_manager, village_manager, growth_manager, village_event_manager)
	notice_manager.setup(village_data, village_manager, building_manager, construction_manager, farm_manager, growth_manager)
	village_history_manager.setup(village_data)
	_last_village_stage = village_manager.get_village_level()


func _connect_system_signals() -> void:
	activity_manager.activity_started.connect(_on_activity_started)
	activity_manager.activity_completed.connect(_on_activity_completed)
	growth_manager.growth_event_created.connect(_on_growth_event_created)
	growth_manager.growth_mark_unlocked.connect(_on_growth_mark_unlocked)
	for manager_signal in [village_manager.village_progress_changed, construction_manager.construction_started, construction_manager.construction_completed, village_event_manager.village_event_created, village_event_manager.village_event_completed, building_interaction_manager.building_interaction_started, building_interaction_manager.building_interaction_completed, farm_manager.farm_cycle_started, farm_manager.farm_ready, farm_manager.carrots_harvested, notice_manager.notice_generated, notice_manager.notice_read]:
		manager_signal.connect(func(_value = null) -> void: _on_village_state_changed())
	village_manager.village_progress_changed.connect(_on_c_village_progress_changed)
	construction_manager.construction_started.connect(_on_c_construction_started)
	village_event_manager.village_event_completed.connect(_on_c_village_event_completed)
	building_interaction_manager.building_interaction_completed.connect(_on_c_building_use_completed)
	farm_manager.farm_cycle_started.connect(_on_c_farm_cycle_started)
	farm_manager.carrots_harvested.connect(_on_c_harvested)
	notice_manager.notice_read.connect(_on_c_notice_read)
	village_history_manager.history_changed.connect(_on_village_state_changed)
	construction_manager.construction_completed.connect(_on_construction_completed)
	building_interaction_manager.building_interaction_completed.connect(func(_result: BuildingUseResult) -> void: village_event_manager.check_event_conditions())
	notice_manager.notice_read.connect(func(_notice: DailyNoticeRecord) -> void: village_event_manager.check_event_conditions())
	farm_manager.carrots_harvested.connect(func(_result: HarvestResult) -> void: village_event_manager.check_event_conditions())
	activity_manager.rabbit_returned.connect(_on_rabbit_returned)
	rabbit_data.data_changed.connect(_on_data_changed)
	diary_manager.journal_added.connect(func(_entry: JournalEntry) -> void: _request_save())
	growth_album_manager.album_entry_added.connect(func(_entry: GrowthAlbumEntry) -> void: _request_save())
	growth_manager.growth_event_confirmed.connect(func(_event: GrowthEventData) -> void: life_event_manager.call_deferred("check_life_events"))
	growth_manager.final_growth_completed.connect(_on_final_growth_completed)
	resident_manager.relationship_stage_changed.connect(func(_result: ResidentInteractionResult) -> void: village_manager.refresh_stage2_progress(); life_event_manager.call_deferred("check_life_events"); _request_save())
	resident_manager.resident_arrived.connect(func(_resident: ResidentData) -> void: village_manager.refresh_stage2_progress(); life_event_manager.call_deferred("check_life_events"); _request_save())
	resident_manager.resident_event_created.connect(func(_event_id: String, _resident_id: String) -> void: life_event_manager.call_deferred("check_life_events"); _request_save())
	resident_manager.resident_progress_changed.connect(func(_resident: ResidentData) -> void: village_manager.refresh_stage2_progress(); life_event_manager.call_deferred("check_life_events"); _request_save())
	life_event_manager.life_event_confirmed.connect(func(_result: LifeEventResult) -> void: growth_manager.set_completed_life_event_ids(life_event_manager.get_completed_event_ids()); growth_manager.call_deferred("check_growth_path_events"))
	construction_manager.construction_completed.connect(func(_result: ConstructionResult) -> void: life_event_manager.call_deferred("check_life_events"))
	inventory_manager.inventory_changed.connect(func(_item_id: String, _old_amount: int, _new_amount: int, _source_type: String, _source_id: String) -> void: life_event_manager.check_life_events())
	shop_manager.purchase_completed.connect(func(_result: PurchaseResult) -> void: life_event_manager.check_life_events(); _request_save())
	cooking_manager.cooking_completed.connect(func(_result: CookingResult) -> void: life_event_manager.check_life_events(); _request_save())
	life_location_manager.life_location_activity_completed.connect(func(_result: LifeLocationResult) -> void: life_event_manager.check_life_events(); _request_save())
	daily_shop_manager.daily_shop_refreshed.connect(func(_day: String, _offers: Array[DailyShopOfferData]) -> void: _request_save())
	shop_manager.product_unlocked.connect(func(_product: ShopProductData) -> void: _request_save())
	cooking_manager.recipe_unlocked.connect(func(_recipe: RecipeData) -> void: _request_save())


func _restore_pending_system_state() -> void:
	_update_character_visibility()
	var final_result := growth_manager.check_final_growth_completion()
	if final_result.success: life_event_manager.check_life_events()
	activity_manager.check_for_completion()
	construction_manager.check_construction_completion()
	building_interaction_manager.check_rest_pavilion_completion()
	farm_manager.check_farm_ready_state()
	village_event_manager.check_event_conditions()

func _process(delta: float) -> void:
	if _poke_cooldown > 0.0:
		_poke_cooldown = maxf(0.0, _poke_cooldown - delta)
	_system_poll_elapsed += delta
	if _system_poll_elapsed >= SYSTEM_POLL_INTERVAL:
		_system_poll_elapsed = 0.0
		growth_manager.check_final_growth_conditions()
		var final_result := growth_manager.check_final_growth_completion()
		if final_result.success: life_event_manager.check_life_events()
		construction_manager.check_construction_completion()
		building_interaction_manager.check_rest_pavilion_completion()
		farm_manager.check_farm_ready_state()
	if rabbit_data == null or rabbit_data.is_away or not rabbit_data.current_activity.is_empty():
		_home_tick_elapsed = 0.0
		return
	_home_tick_elapsed += delta
	if _home_tick_elapsed >= HOME_TICK_SECONDS:
		_home_tick_elapsed -= HOME_TICK_SECONDS
		rabbit_data.energy += HOME_ENERGY_GAIN
		rabbit_data.hunger -= HOME_HUNGER_LOSS
		rabbit_data.mood -= HOME_MOOD_LOSS
		rabbit_status_changed.emit(rabbit_data)

func _physics_process(delta: float) -> void:
	if not _in_home_room or rabbit_data == null or rabbit_data.is_away:
		if not _room_spot_id.is_empty():
			stop_room_spot_interaction(false)
		_clear_idle_action()
		velocity = Vector2.ZERO
		character_sprite.play(&"idle")
		return
	if not rabbit_data.current_activity.is_empty():
		if not _room_spot_id.is_empty():
			stop_room_spot_interaction(false)
		velocity = Vector2.ZERO
		if rabbit_data.current_activity == "home_rest":
			_update_home_rest_action(delta)
		else:
			_clear_idle_action()
			character_sprite.play(&"idle")
		return
	_home_rest_action_elapsed = 0.0
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if not _room_spot_id.is_empty():
		if not direction.is_zero_approx():
			stop_room_spot_interaction(false)
		else:
			_process_room_spot_interaction(delta)
			return
	if not direction.is_zero_approx():
		_was_manually_moving = true
		_clear_idle_action()
		_roam_target = position
		_roam_wait = randf_range(roam_rest_min_seconds, roam_rest_max_seconds)
		velocity = direction * speed
	else:
		if _was_manually_moving:
			_was_manually_moving = false
			_enter_rest_period()
		velocity = _get_roam_velocity(delta)
	move_and_slide()
	position = Vector2(
		clampf(position.x, room_bounds.position.x, room_bounds.end.x),
		clampf(position.y, room_bounds.position.y, room_bounds.end.y)
	)
	if not direction.is_zero_approx():
		_roam_target = position
	elif get_slide_collision_count() > 0:
		_roam_target = position
		_enter_rest_period()
	var movement := get_position_delta()
	if not is_zero_approx(movement.x):
		character_sprite.flip_h = movement.x < 0.0
	if not movement.is_zero_approx():
		_clear_idle_action()
		character_sprite.play(&"hop")
	elif _current_idle_action == &"":
		character_sprite.play(&"idle")


func _get_roam_velocity(delta: float) -> Vector2:
	if not auto_hop_enabled or auto_hop_speed <= 0.0:
		return Vector2.ZERO
	if _roam_wait > 0.0:
		_roam_wait -= delta
		if _roam_wait <= PRE_HOP_STAND_UP_SECONDS and _current_idle_action != &"":
			_clear_idle_action()
		if _roam_wait > 0.0:
			return Vector2.ZERO
		_clear_idle_action()
		_pick_next_roam_target()
	var offset := _roam_target - position
	if offset.length_squared() <= 4.0:
		_enter_rest_period()
		return Vector2.ZERO
	return offset.limit_length(auto_hop_speed * delta) / delta


func _pick_next_roam_target() -> void:
	var best_target := _roam_origin
	for _attempt in 5:
		var candidate := _roam_origin + Vector2(
			randf_range(-180.0, 180.0),
			randf_range(-55.0, 85.0)
		)
		candidate = Vector2(
			clampf(candidate.x, room_bounds.position.x, room_bounds.end.x),
			clampf(candidate.y, room_bounds.position.y, room_bounds.end.y)
		)
		best_target = candidate
		if candidate.distance_to(position) >= 45.0:
			break
	_roam_target = best_target


func _enter_rest_period() -> void:
	_roam_wait = randf_range(roam_rest_min_seconds, roam_rest_max_seconds)
	_start_random_rest_action()


func _setup_cute_action_animations() -> void:
	if not is_instance_valid(character_sprite) or character_sprite.sprite_frames == null:
		return
	var frames := character_sprite.sprite_frames.duplicate(true) as SpriteFrames
	if frames == null:
		return
	for action_name: StringName in FROG_ACTION_REGIONS:
		if frames.has_animation(action_name):
			frames.remove_animation(action_name)
		frames.add_animation(action_name)
		frames.set_animation_loop(action_name, false)
		frames.set_animation_speed(action_name, 5.0)
		var atlas := AtlasTexture.new()
		atlas.atlas = FROG_ACTIONS_TEXTURE
		atlas.region = FROG_ACTION_REGIONS[action_name]
		frames.add_frame(action_name, atlas)
	if frames.has_animation(&"drink"):
		frames.remove_animation(&"drink")
	frames.add_animation(&"drink")
	frames.set_animation_loop(&"drink", false)
	frames.set_animation_speed(&"drink", 5.0)
	frames.add_frame(&"drink", FROG_DRINK_TEXTURE)
	character_sprite.sprite_frames = frames


func _start_random_rest_action() -> void:
	var choices: Array[StringName] = []
	for action_name: StringName in CUTE_REST_ACTIONS:
		if action_name != _last_idle_action:
			choices.append(action_name)
	if choices.is_empty():
		choices = CUTE_REST_ACTIONS.duplicate()
	play_cute_action(choices[randi() % choices.size()])


func _update_home_rest_action(delta: float) -> void:
	_home_rest_action_elapsed += delta
	if _current_idle_action in HOME_REST_ACTIONS and _home_rest_action_elapsed < 5.5:
		return
	_home_rest_action_elapsed = 0.0
	var next_action: StringName = &"daydream" if _current_idle_action == &"flatten" else &"flatten"
	play_cute_action(next_action)


func play_cute_action(action_name: StringName, from_poke := false) -> bool:
	if not is_instance_valid(character_sprite) or character_sprite.sprite_frames == null:
		return false
	if not character_sprite.sprite_frames.has_animation(action_name):
		return false
	_kill_idle_action_tween()
	_reset_sprite_transform()
	_current_idle_action = action_name
	_last_idle_action = action_name
	character_sprite.play(action_name)
	_start_cute_action_tween(action_name, from_poke)
	return true


func get_current_idle_action() -> StringName:
	return _current_idle_action


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
		return
	if not _can_be_poked() or _has_blocking_room_ui():
		return
	var click_world := get_canvas_transform().affine_inverse() * mouse.position
	if is_point_on_frog(click_world):
		poke()
		get_viewport().set_input_as_handled()


func is_point_on_frog(world_point: Vector2) -> bool:
	var center := global_position + POKE_HITBOX_OFFSET
	var half := POKE_HITBOX_SIZE * 0.5
	return Rect2(center - half, POKE_HITBOX_SIZE).has_point(world_point)


func poke() -> StringName:
	if _poke_cooldown > 0.0 or not _can_be_poked():
		return &""
	if not _room_spot_id.is_empty():
		_poke_cooldown = POKE_COOLDOWN_SECONDS
		if _room_spot_phase == "active":
			stop_room_spot_interaction(true)
			frog_poked.emit(&"peek")
			return &"peek"
		return &""
	_poke_cooldown = POKE_COOLDOWN_SECONDS
	_was_manually_moving = false
	_roam_target = position
	velocity = Vector2.ZERO
	_roam_wait = randf_range(roam_rest_min_seconds, roam_rest_max_seconds)
	_home_rest_action_elapsed = 0.0
	var choices: Array[StringName] = []
	for action_name: StringName in CUTE_REST_ACTIONS:
		if action_name != _last_idle_action:
			choices.append(action_name)
	if choices.is_empty():
		choices = CUTE_REST_ACTIONS.duplicate()
	var chosen: StringName = choices[randi() % choices.size()]
	play_cute_action(chosen, true)
	var lines: Array = POKE_REACTION_TEXTS.get(chosen, ["咕啾～"])
	_show_reaction_bubble(str(lines[randi() % lines.size()]))
	frog_poked.emit(chosen)
	return chosen


func _can_be_poked() -> bool:
	if not _in_home_room or not visible or rabbit_data == null:
		return false
	var stays_home := activity_manager.active_activity != null and activity_manager.active_activity.activity != null and activity_manager.active_activity.activity.activity_id == "home_rest"
	return not rabbit_data.is_away or stays_home


func _has_blocking_room_ui() -> bool:
	var bg := get_parent()
	if bg == null:
		return false
	var host := bg.get_parent()
	if host == null:
		return false
	var book := host.get_node_or_null("JournalBookUI")
	if book != null and bool(book.call("is_open")):
		return true
	var hotspots := bg.get_node_or_null("RoomHotspots")
	if hotspots != null and hotspots.has_method("_has_blocking_ui") and bool(hotspots.call("_has_blocking_ui")):
		return true
	return false


func _create_reaction_bubble() -> void:
	_reaction_bubble = PanelContainer.new()
	_reaction_bubble.name = "FrogReactionBubble"
	_reaction_bubble.z_index = 20
	_reaction_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reaction_bubble.add_theme_stylebox_override("panel", UIStyleFactory.panel(Color("#fffaf0f2"), Color("#b89559"), 14, 2, 4))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_reaction_bubble.add_child(margin)
	_reaction_label = Label.new()
	_reaction_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reaction_label.add_theme_font_size_override("font_size", 18)
	_reaction_label.add_theme_color_override("font_color", Color("#4e3c2c"))
	margin.add_child(_reaction_label)
	_reaction_bubble.hide()
	add_child(_reaction_bubble)


func _show_reaction_bubble(text: String) -> void:
	if not is_instance_valid(_reaction_bubble) or not is_instance_valid(_reaction_label):
		return
	if _reaction_tween != null:
		_reaction_tween.kill()
		_reaction_tween = null
	_reaction_label.text = text
	_reaction_bubble.reset_size()
	var bubble_size := _reaction_bubble.get_combined_minimum_size()
	var start_pos := Vector2(-bubble_size.x * 0.5, -104.0)
	_reaction_bubble.position = start_pos + Vector2(0.0, 10.0)
	_reaction_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_reaction_bubble.show()
	_reaction_tween = create_tween()
	_reaction_tween.tween_property(_reaction_bubble, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE)
	_reaction_tween.parallel().tween_property(_reaction_bubble, "position:y", start_pos.y, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reaction_tween.tween_interval(1.05)
	_reaction_tween.tween_property(_reaction_bubble, "position:y", start_pos.y - 14.0, 0.35).set_trans(Tween.TRANS_SINE)
	_reaction_tween.parallel().tween_property(_reaction_bubble, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_reaction_tween.tween_callback(_reaction_bubble.hide)


func _hide_reaction_bubble() -> void:
	if _reaction_tween != null:
		_reaction_tween.kill()
		_reaction_tween = null
	if is_instance_valid(_reaction_bubble):
		_reaction_bubble.hide()


func _create_spot_effect() -> void:
	_spot_effect = _SpotVisualEffect.new()
	_spot_effect.name = "RoomSpotEffect"
	_spot_effect.visible = false
	add_child(_spot_effect)


func get_active_room_spot() -> String:
	return _room_spot_id


func is_using_room_spot() -> bool:
	return not _room_spot_id.is_empty()


func start_room_spot_interaction(spot_id: String) -> Dictionary:
	if not ROOM_SPOT_CONFIG.has(spot_id):
		return {"ok": false, "reason": "invalid_spot"}
	if not _in_home_room or rabbit_data == null or rabbit_data.is_away or not rabbit_data.current_activity.is_empty():
		return {"ok": false, "reason": "busy"}
	if _room_spot_id == spot_id and _room_spot_phase in ["entering", "active"]:
		return {"ok": true, "spot_id": spot_id, "already_active": true}
	_clear_idle_action()
	_stop_spot_effect()
	_was_manually_moving = false
	_room_spot_id = spot_id
	_room_spot_phase = "entering"
	_room_spot_elapsed = 0.0
	_room_spot_bubble_elapsed = 0.0
	_room_spot_loop_index = 0
	_room_spot_switched_mid = false
	velocity = Vector2.ZERO
	room_spot_interaction_started.emit(spot_id)
	return {"ok": true, "spot_id": spot_id}


func stop_room_spot_interaction(return_to_floor := true) -> void:
	if _room_spot_id.is_empty():
		return
	var spot_id := _room_spot_id
	var config: Dictionary = ROOM_SPOT_CONFIG.get(spot_id, {})
	_stop_spot_effect()
	_clear_idle_action()
	if return_to_floor and _room_spot_phase == "active":
		_room_spot_phase = "exiting"
		_show_reaction_bubble(str(config.get("wake_text", "跳出來了！")))
		room_spot_interaction_finished.emit(spot_id, false)
		return
	_room_spot_id = ""
	_room_spot_phase = ""
	_room_spot_elapsed = 0.0
	_room_spot_bubble_elapsed = 0.0
	velocity = Vector2.ZERO
	position = Vector2(
		clampf(position.x, room_bounds.position.x, room_bounds.end.x),
		clampf(position.y, room_bounds.position.y, room_bounds.end.y)
	)
	_roam_target = position
	_roam_wait = randf_range(roam_rest_min_seconds, roam_rest_max_seconds)
	if is_instance_valid(character_sprite):
		character_sprite.play(&"idle")
	room_spot_interaction_finished.emit(spot_id, false)


func _process_room_spot_interaction(delta: float) -> void:
	var config: Dictionary = ROOM_SPOT_CONFIG.get(_room_spot_id, {})
	if config.is_empty():
		stop_room_spot_interaction(false)
		return
	match _room_spot_phase:
		"entering":
			var target: Vector2 = config["target"]
			var offset := target - position
			if offset.length() <= 6.0:
				position = target
				velocity = Vector2.ZERO
				character_sprite.flip_h = bool(config.get("face_left", false))
				_room_spot_phase = "active"
				_room_spot_elapsed = 0.0
				_room_spot_bubble_elapsed = 0.0
				_room_spot_loop_index = 0
				_room_spot_switched_mid = false
				if _room_spot_id == "cave_bed":
					play_cute_action(&"flatten", false)
					_start_spot_effect("cave_bed", 15)
				else:
					play_cute_action(&"drink", false)
					_start_spot_effect("water_basin", -1)
				_show_reaction_bubble(str(config.get("start_text", "")))
				return
			if not is_zero_approx(offset.x):
				character_sprite.flip_h = offset.x < 0.0
			position += offset.limit_length(ROOM_SPOT_MOVE_SPEED * delta)
			character_sprite.play(&"hop")
		"active":
			velocity = Vector2.ZERO
			_room_spot_elapsed += delta
			_room_spot_bubble_elapsed += delta
			if is_instance_valid(_spot_effect) and _spot_effect.visible:
				_spot_effect.elapsed += delta
				_spot_effect.queue_redraw()
			var duration := float(config.get("duration", 7.0))
			if _room_spot_bubble_elapsed >= 2.6 and _room_spot_elapsed < duration - 1.0:
				_room_spot_bubble_elapsed = 0.0
				var lines: Array = config.get("loop_texts", [])
				if not lines.is_empty():
					_show_reaction_bubble(str(lines[_room_spot_loop_index % lines.size()]))
					_room_spot_loop_index += 1
			if _room_spot_elapsed >= duration:
				_complete_room_spot_interaction(config)
		"exiting":
			var exit_pos: Vector2 = config["exit"]
			var offset := exit_pos - position
			if offset.length() <= 6.0:
				position = exit_pos
				velocity = Vector2.ZERO
				_room_spot_id = ""
				_room_spot_phase = ""
				_room_spot_elapsed = 0.0
				_roam_target = position
				_roam_wait = randf_range(roam_rest_min_seconds, roam_rest_max_seconds)
				character_sprite.play(&"idle")
				return
			if not is_zero_approx(offset.x):
				character_sprite.flip_h = offset.x < 0.0
			position += offset.limit_length(ROOM_SPOT_MOVE_SPEED * delta)
			character_sprite.play(&"hop")


func _complete_room_spot_interaction(config: Dictionary) -> void:
	var spot_id := _room_spot_id
	_stop_spot_effect()
	_clear_idle_action()
	if rabbit_data != null:
		var energy_gain := int(config.get("energy_gain", 0))
		var mood_gain := int(config.get("mood_gain", 0))
		if energy_gain != 0:
			rabbit_data.energy += energy_gain
		if mood_gain != 0:
			rabbit_data.mood += mood_gain
		rabbit_status_changed.emit(rabbit_data)
		_request_save()
	_show_reaction_bubble(str(config.get("done_text", "好舒服～")))
	_room_spot_phase = "exiting"
	room_spot_interaction_finished.emit(spot_id, true)


func _start_spot_effect(mode: String, effect_z_index: int) -> void:
	if not is_instance_valid(_spot_effect):
		return
	_spot_effect.mode = mode
	_spot_effect.elapsed = 0.0
	_spot_effect.z_index = effect_z_index
	_spot_effect.visible = true
	_spot_effect.queue_redraw()


func _stop_spot_effect() -> void:
	if not is_instance_valid(_spot_effect):
		return
	_spot_effect.mode = ""
	_spot_effect.visible = false
	_spot_effect.queue_redraw()


func _start_cute_action_tween(action_name: StringName, from_poke := false) -> void:
	_kill_idle_action_tween()
	if from_poke:
		character_sprite.scale = _base_sprite_scale * Vector2(1.12, 0.86)
	match action_name:
		&"flatten":
			_idle_action_tween = create_tween()
			_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.05, 0.92), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_idle_action_tween.parallel().tween_property(character_sprite, "position:y", _base_sprite_pos.y + 3.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_idle_action_tween.tween_callback(func() -> void:
				if _current_idle_action != &"flatten" or not is_instance_valid(character_sprite):
					return
				_idle_action_tween = create_tween().set_loops()
				_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.02, 0.96), 1.05).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.05, 0.92), 1.05).set_trans(Tween.TRANS_SINE)
			)
		&"peek":
			_idle_action_tween = create_tween()
			_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(0.96, 1.06), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_idle_action_tween.parallel().tween_property(character_sprite, "position:y", _base_sprite_pos.y - 4.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_idle_action_tween.tween_callback(func() -> void:
				if _current_idle_action != &"peek" or not is_instance_valid(character_sprite):
					return
				_idle_action_tween = create_tween().set_loops()
				_idle_action_tween.tween_property(character_sprite, "position:y", _base_sprite_pos.y - 6.0, 0.65).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "position:y", _base_sprite_pos.y - 3.0, 0.65).set_trans(Tween.TRANS_SINE)
			)
		&"curl":
			_idle_action_tween = create_tween()
			_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(0.93, 1.06), 0.14).set_trans(Tween.TRANS_SINE)
			_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			_idle_action_tween.tween_callback(func() -> void:
				if _current_idle_action != &"curl" or not is_instance_valid(character_sprite):
					return
				_idle_action_tween = create_tween().set_loops()
				_idle_action_tween.tween_property(character_sprite, "rotation_degrees", -4.5, 0.14).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "rotation_degrees", 4.5, 0.24).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "rotation_degrees", -3.0, 0.20).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "rotation_degrees", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_interval(0.9)
			)
		&"drink":
			_idle_action_tween = create_tween().set_loops()
			_idle_action_tween.tween_property(character_sprite, "position:y", _base_sprite_pos.y + 2.5, 1.15).set_trans(Tween.TRANS_SINE)
			_idle_action_tween.parallel().tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.02, 0.97), 1.15).set_trans(Tween.TRANS_SINE)
			_idle_action_tween.tween_property(character_sprite, "position:y", _base_sprite_pos.y - 1.5, 1.15).set_trans(Tween.TRANS_SINE)
			_idle_action_tween.parallel().tween_property(character_sprite, "scale", _base_sprite_scale, 1.15).set_trans(Tween.TRANS_SINE)
		&"daydream":
			if from_poke:
				_idle_action_tween = create_tween()
				_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_idle_action_tween.tween_callback(func() -> void:
					if _current_idle_action != &"daydream" or not is_instance_valid(character_sprite):
						return
					_idle_action_tween = create_tween().set_loops()
					_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.02, 0.98), 1.35).set_trans(Tween.TRANS_SINE)
					_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(0.99, 1.01), 1.35).set_trans(Tween.TRANS_SINE)
				)
			else:
				_idle_action_tween = create_tween().set_loops()
				_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(1.02, 0.98), 1.35).set_trans(Tween.TRANS_SINE)
				_idle_action_tween.tween_property(character_sprite, "scale", _base_sprite_scale * Vector2(0.99, 1.01), 1.35).set_trans(Tween.TRANS_SINE)


func _clear_idle_action() -> void:
	if _current_idle_action == &"" and _idle_action_tween == null:
		return
	_current_idle_action = &""
	_kill_idle_action_tween()
	_reset_sprite_transform()


func _kill_idle_action_tween() -> void:
	if _idle_action_tween != null:
		_idle_action_tween.kill()
		_idle_action_tween = null


func _reset_sprite_transform() -> void:
	if not is_instance_valid(character_sprite):
		return
	character_sprite.scale = _base_sprite_scale
	character_sprite.position = _base_sprite_pos
	character_sprite.rotation_degrees = 0.0


func is_in_home_room() -> bool:
	return _in_home_room


func set_in_home_room(enabled: bool) -> void:
	var entering := enabled and not _in_home_room
	_in_home_room = enabled
	_update_character_visibility()
	if entering:
		reset_room_roam_wait()
	elif not enabled:
		if not _room_spot_id.is_empty():
			stop_room_spot_interaction(false)
		_clear_idle_action()
		_hide_reaction_bubble()
		_was_manually_moving = false
		velocity = Vector2.ZERO
		if is_instance_valid(character_sprite):
			character_sprite.play(&"idle")


func reset_room_roam_wait() -> void:
	_clear_idle_action()
	_was_manually_moving = false
	_roam_target = position
	_roam_wait = room_enter_wait_seconds
	velocity = Vector2.ZERO
	if is_instance_valid(character_sprite):
		character_sprite.play(&"idle")


func start_activity(activity_id: String) -> Dictionary:
	return activity_manager.start_activity(activity_id)

func get_rabbit_data() -> RabbitData:
	return rabbit_data

func get_all_journals() -> Array[JournalEntry]:
	return diary_manager.get_all_journals()

func get_latest_journal() -> JournalEntry:
	return diary_manager.get_latest_journal()

func get_journal_count() -> int:
	return diary_manager.get_journal_count()

func get_growth_album_entries() -> Array[GrowthAlbumEntry]:
	return growth_album_manager.get_all_entries()

func save_now() -> bool:
	return save_manager.save_game()

func is_developer_test_mode() -> bool:
	return developer_test_mode and save_manager.is_developer_test_mode()

func developer_unlock_all_buildings() -> int:
	if not is_developer_test_mode():
		return 0
	var changed := 0
	for building_id: String in VillageData.FORMAL_BUILDINGS:
		if building_manager.unlock_building(building_id):
			changed += 1
	_on_village_state_changed()
	return changed

func developer_supply_building_resources() -> bool:
	if not is_developer_test_mode():
		return false
	var required_coins := 0
	var required_materials: Dictionary = {}
	for building: BuildingData in building_manager.get_all_buildings():
		if building_manager.has_building(building.building_id):
			continue
		required_coins += building.coin_cost
		for item_id: String in building.material_costs:
			required_materials[item_id] = int(required_materials.get(item_id, 0)) + int(building.material_costs[item_id])
	var coin_missing := maxi(0, required_coins - currency_manager.get_coin_amount())
	if coin_missing > 0:
		currency_manager.add_coins(coin_missing, "developer_test", "building_resources")
	for item_id: String in required_materials:
		var missing := maxi(0, int(required_materials[item_id]) - inventory_manager.get_item_amount(item_id))
		if missing > 0:
			inventory_manager.add_item(item_id, missing, "developer_test", "building_resources")
	_on_village_state_changed()
	return true

func developer_trigger_life_event(event_id: String) -> LifeEventData:
	if not is_developer_test_mode():
		return null
	var event := life_event_manager.trigger_life_event_for_testing(event_id)
	if event != null:
		_on_village_state_changed()
	return event

func developer_set_growth_stages(forest_stage: int, lakeside_stage: int) -> bool:
	if not is_developer_test_mode():
		return false
	var changed := growth_manager.set_growth_stages_for_testing(forest_stage, lakeside_stage)
	if changed:
		_on_village_state_changed()
	return changed

func developer_complete_construction() -> ConstructionResult:
	if not is_developer_test_mode():
		return null
	var result := construction_manager.complete_active_construction_for_testing()
	if result != null:
		_on_village_state_changed()
	return result

func developer_reset_test_data() -> bool:
	if not is_developer_test_mode() or not save_manager.reset_active_save_files_for_testing():
		return false
	get_tree().reload_current_scene.call_deferred()
	return true

func _on_activity_started(_active: ActiveActivityData) -> void:
	_update_character_visibility()
	rabbit_status_changed.emit(rabbit_data)
	save_manager.save_game()

func _on_activity_completed(active: ActiveActivityData) -> void:
	diary_manager.create_journal_from_activity(active)
	growth_manager.record_completed_activity(active)
	notice_manager.recent_activity_location = active.activity.location_id
	village_manager.add_village_experience(5)
	village_event_manager.check_event_conditions()
	rabbit_status_changed.emit(rabbit_data)
	save_manager.save_game()

func _on_village_state_changed() -> void:
	if rabbit_data == null or village_data == null: return
	rabbit_data.village_data = village_data.to_dict()
	rabbit_status_changed.emit(rabbit_data)
	save_manager.save_game()

func _on_construction_completed(result: ConstructionResult) -> void:
	if result == null:
		return
	diary_manager.generate_construction_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
	if not village_history_manager.update_construction_completed(result.construction_record_id, result.completed_at):
		var history := ConstructionHistoryEntry.new()
		history.construction_record_id = result.construction_record_id
		history.building_id = result.building_id
		history.slot_id = result.slot_id
		history.started_at = result.started_at
		history.completed_at = result.completed_at
		village_history_manager.add_construction_history(history)
	village_history_manager.mark_building_completed(result.building_id, result.slot_id, result.completed_at)
	if result.building_id == "carrot_farm":
		farm_manager.start_first_growth_cycle()
	village_event_manager.check_event_conditions()

func get_village_progress() -> VillageProgressData: return village_manager.get_village_progress()
func get_village_level() -> int: return village_manager.get_village_level()
func get_village_experience() -> int: return village_manager.get_village_experience()
func has_pending_village_event() -> bool: return village_event_manager.has_pending_event()
func get_pending_village_event() -> VillageEventData: return village_event_manager.get_pending_event()
func confirm_village_event(id: String) -> VillageEventResult: return village_event_manager.confirm_event(id)
func get_all_buildings() -> Array[BuildingData]: return building_manager.get_all_buildings()
func get_building(id: String) -> BuildingData: return building_manager.get_building(id)
func can_place_building(id: String, slot: String) -> Dictionary: return building_manager.can_place_building(id, slot)
func place_building(id: String, slot: String) -> Dictionary:
	var result := building_manager.place_building(id, slot)
	if bool(result.get("ok", false)):
		var record := result.get("record") as BuildingRecord
		if record != null:
			village_history_manager.mark_building_placed(record.building_id, record.slot_id, record.placed_at)
	_on_village_state_changed()
	return result
func get_building_state(id: String) -> String: return building_manager.get_building_state(id)
func start_construction(id: String) -> Dictionary: return construction_manager.start_construction(id)
func cancel_construction() -> Dictionary:
	var result := construction_manager.cancel_construction()
	if bool(result.get("ok", false)): _on_village_state_changed()
	return result
func reclaim_building(id: String) -> Dictionary:
	var result := building_manager.reclaim_building(id)
	if bool(result.get("ok", false)): _on_village_state_changed()
	return result
func adopt_completed_building(id: String, slot: String) -> bool:
	var ok := building_manager.adopt_completed_building(id, slot)
	if ok: _on_village_state_changed()
	return ok
func has_active_construction() -> bool: return construction_manager.has_active_construction()
func get_active_construction() -> ConstructionRecord: return construction_manager.get_active_construction()
func get_construction_remaining_seconds() -> float: return construction_manager.get_construction_remaining_seconds()
func get_construction_end_time() -> float: return construction_manager.get_construction_end_time()
func can_use_rest_pavilion() -> Dictionary: return building_interaction_manager.can_use_rest_pavilion()
func start_rest_pavilion_use() -> Dictionary: return building_interaction_manager.start_rest_pavilion_use()
func get_rest_pavilion_use_remaining() -> float: return building_interaction_manager.get_rest_pavilion_use_remaining()
func get_rest_pavilion_cooldown_remaining() -> float: return building_interaction_manager.get_rest_pavilion_cooldown_remaining()
func has_today_notice() -> bool: return notice_manager.has_today_notice()
func get_today_notice() -> DailyNoticeRecord:
	var notice := notice_manager.get_today_notice()
	return notice if notice != null else notice_manager.generate_today_notice()
func mark_today_notice_read() -> bool: return notice_manager.mark_today_notice_read()
func get_notice_condition_context() -> Dictionary: return notice_manager.get_notice_condition_context()
func get_farm_state() -> String: return farm_manager.get_farm_state()
func start_first_growth_cycle() -> Dictionary: return farm_manager.start_first_growth_cycle()
func start_next_growth_cycle() -> Dictionary: return farm_manager.start_next_growth_cycle()
func has_active_growth_cycle() -> bool: return farm_manager.has_active_growth_cycle()
func is_farm_ready() -> bool: return farm_manager.is_farm_ready()
func get_farm_remaining_seconds() -> float: return farm_manager.get_farm_remaining_seconds()
func get_farm_ready_time() -> float: return farm_manager.get_farm_ready_time()
func harvest_carrots() -> HarvestResult: return farm_manager.harvest_carrots()
func get_carrot_amount() -> int: return farm_manager.get_carrot_amount()
func get_total_harvest_count() -> int: return farm_manager.get_total_harvest_count()
func get_current_farm_cycle() -> FarmCycleData: return farm_manager.get_current_farm_cycle()
func can_eat_carrot() -> bool: return food_manager.can_eat_carrot()
func eat_carrot() -> FoodUseResult: return food_manager.eat_carrot()
func get_item_amount(item_id: String) -> int: return inventory_manager.get_item_amount(item_id)
func get_coin_amount() -> int: return currency_manager.get_coin_amount()
func get_shop_catalog() -> ShopCatalogData: return shop_manager.get_catalog()
func get_daily_shop_offers() -> Array[DailyShopOfferData]: return daily_shop_manager.get_daily_offers()
func can_purchase(product_id: String, quantity: int) -> Dictionary: return shop_manager.can_purchase(product_id, quantity)
func purchase(product_id: String, quantity: int) -> PurchaseResult: return shop_manager.purchase(product_id, quantity)
func get_purchase_price(product_id: String, quantity: int) -> int: return shop_manager.get_purchase_price(product_id, quantity)
func get_recipes() -> Array[RecipeData]: return cooking_manager.get_recipes()
func get_unlocked_recipes() -> Array[RecipeData]: return cooking_manager.get_unlocked_recipes()
func can_cook(recipe_id: String) -> Dictionary: return cooking_manager.can_cook(recipe_id)
func cook(recipe_id: String) -> CookingResult: return cooking_manager.cook(recipe_id)
func use_food(item_id: String) -> FoodUseResult: return food_manager.use_food(item_id)
func perform_picnic_activity(activity_id: String, food_item_id := "") -> LifeLocationResult:
	return life_location_manager.perform_activity("picnic_area", activity_id, food_item_id)
func has_pending_life_event() -> bool: return life_event_manager.has_pending_life_event()
func get_pending_life_event() -> LifeEventData: return life_event_manager.get_pending_life_event()
func confirm_life_event(event_id: String) -> LifeEventResult: return life_event_manager.confirm_life_event(event_id)

func save_today_notice(record: DailyNoticeRecord) -> bool:
	var ok := notice_manager.save_today_notice(record)
	if ok: _on_village_state_changed()
	return ok
func get_notice_history() -> Array[Dictionary]: return notice_manager.get_notice_history()
func select_notice_template(context: NoticeConditionData) -> NoticeTemplate: return notice_manager.select_notice_template(context)
func get_carrot_inventory() -> CarrotInventoryEntry: return village_history_manager.get_carrot_inventory()
func generate_village_event_journal(event_id: String) -> JournalEntry: return diary_manager.generate_village_event_journal(event_id, rabbit_data.rabbit_name, TimeManager.get_now(), village_manager.get_village_level())
func generate_construction_journal(result: ConstructionResult) -> JournalEntry: return diary_manager.generate_construction_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
func generate_building_use_journal(result: BuildingUseResult) -> JournalEntry: return diary_manager.generate_building_use_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
func generate_farm_growth_journal(cycle: FarmCycleData) -> JournalEntry: return diary_manager.generate_farm_growth_journal(cycle, rabbit_data.rabbit_name, village_manager.get_village_level())
func generate_harvest_journal(result: HarvestResult) -> JournalEntry: return diary_manager.generate_harvest_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
func has_journal_for_village_event(id: String) -> bool: return diary_manager.has_journal_for_village_event(id)
func has_journal_for_construction(id: String) -> bool: return diary_manager.has_journal_for_construction(id)
func has_journal_for_building_use(id: String) -> bool: return diary_manager.has_journal_for_building_use(id)
func has_journal_for_farm_cycle(id: String) -> bool: return diary_manager.has_journal_for_farm_cycle(id)
func has_journal_for_harvest(id: String) -> bool: return diary_manager.has_journal_for_harvest(id)
func add_building_history(entry: BuildingHistoryEntry) -> bool: return village_history_manager.add_building_history(entry)
func add_construction_history(entry: ConstructionHistoryEntry) -> bool: return village_history_manager.add_construction_history(entry)
func add_building_use_history(entry: BuildingUseHistoryEntry) -> bool: return village_history_manager.add_building_use_history(entry)
func add_farm_cycle_history(entry: FarmCycleHistoryEntry) -> bool: return village_history_manager.add_farm_cycle_history(entry)
func add_harvest_history(entry: HarvestHistoryEntry) -> bool: return village_history_manager.add_harvest_history(entry)
func save_game() -> bool: return save_now()
func load_game() -> RabbitData: return save_manager.load_or_create(RabbitData.new(rabbit_name, initial_hunger, initial_mood, initial_energy))
func migrate_save_data(data: SaveData) -> SaveData: return save_manager.migrate_save_data(data)

func _on_c_village_progress_changed(progress: VillageProgressData) -> void:
	if progress != null and progress.village_level > _last_village_stage:
		_last_village_stage = progress.village_level
		diary_manager.generate_village_growth_journal(progress.village_level, rabbit_data.rabbit_name, TimeManager.get_now())
func _on_c_village_event_completed(result: VillageEventResult) -> void:
	if result == null: return
	diary_manager.generate_village_event_journal(result.event_id, rabbit_data.rabbit_name, result.applied_at, village_manager.get_village_level())
	if not result.unlocked_building_id.is_empty(): village_history_manager.mark_building_unlocked(result.unlocked_building_id, result.applied_at)
func _on_c_construction_started(record: ConstructionRecord) -> void:
	if record == null: return
	diary_manager.generate_construction_start_journal(record, rabbit_data.rabbit_name, village_manager.get_village_level())
	var h := ConstructionHistoryEntry.new(); h.construction_record_id = record.construction_record_id; h.building_id = record.building_id; h.slot_id = record.slot_id; h.started_at = record.started_at
	village_history_manager.add_construction_history(h); village_history_manager.mark_building_construction_started(record.building_id, record.slot_id, record.started_at)
func _on_c_building_use_completed(result: BuildingUseResult) -> void:
	if result == null: return
	diary_manager.generate_building_use_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
	var h := BuildingUseHistoryEntry.new(); h.building_use_record_id = result.building_use_record_id if not result.building_use_record_id.is_empty() else result.interaction_record_id; h.building_id = result.building_id; h.started_at = result.started_at; h.completed_at = result.completed_at; h.use_count = result.use_count
	village_history_manager.add_building_use_history(h); village_history_manager.mark_building_used(result.building_id, result.completed_at, result.use_count)
func _on_c_farm_cycle_started(cycle: FarmCycleData) -> void:
	if cycle == null: return
	diary_manager.generate_farm_growth_journal(cycle, rabbit_data.rabbit_name, village_manager.get_village_level())
	var h := FarmCycleHistoryEntry.new(); h.farm_cycle_id = cycle.farm_cycle_id; h.started_at = cycle.started_at; h.ready_at = cycle.ready_at
	village_history_manager.add_farm_cycle_history(h)
func _on_c_harvested(result: HarvestResult) -> void:
	if result == null: return
	diary_manager.generate_harvest_journal(result, rabbit_data.rabbit_name, village_manager.get_village_level())
	var h := HarvestHistoryEntry.new(); h.harvest_record_id = result.harvest_record_id; h.farm_cycle_id = result.farm_cycle_id; h.harvested_at = result.harvested_at; h.harvest_amount = result.amount; h.is_first_harvest = result.is_first_harvest
	village_history_manager.add_harvest_history(h)
	village_history_manager.mark_farm_cycle_harvested(result.farm_cycle_id, result.harvested_at, result.amount)
func _on_c_notice_read(notice: DailyNoticeRecord) -> void:
	if notice == null: return
	diary_manager.generate_notice_journal(DailyNoticeRecord.from_dict(notice.to_dict()), rabbit_data.rabbit_name, village_manager.get_village_level())

func _on_growth_event_created(_event: GrowthEventData) -> void:
	rabbit_status_changed.emit(rabbit_data)
	save_manager.save_game()

func _on_growth_mark_unlocked(mark: GrowthMarkData, event: GrowthEventData) -> void:
	var journal := diary_manager.create_growth_journal(rabbit_data.rabbit_name, mark.id, event.triggered_at)
	if journal != null and not growth_album_manager.has_entry_for_growth_mark(mark.id):
		var entry := GrowthAlbumEntry.new(
			"album_%s" % mark.id,
			mark.id,
			mark.display_name,
			"Amy 從森林帶回了一片留在耳朵旁的小葉子。" if mark.id == "leaf_mark" else mark.description,
			mark.growth_path,
			mark.stage,
			mark.unlocked_at,
			journal.journal_id,
			journal.illustration_id
		)
		growth_album_manager.add_album_entry(entry)
	rabbit_status_changed.emit(rabbit_data)
	save_manager.save_game()

func get_activities_by_location(location_id: String) -> Array[ActivityData]: return activity_manager.get_activities_by_location(location_id)
func get_activity_data(activity_id: String) -> ActivityData: return activity_manager.get_activity_data(activity_id)
func get_forest_experience() -> int: return rabbit_data.forest_experience
func get_fishing_experience() -> int: return rabbit_data.fishing_experience
func get_intimacy() -> int: return rabbit_data.intimacy
func get_forest_activity_count() -> int: return rabbit_data.forest_activity_count
func get_fishing_activity_count() -> int: return rabbit_data.fishing_activity_count
func has_growth_mark(mark_id: String) -> bool: return growth_manager.has_growth_mark(mark_id)
func get_unlocked_growth_marks() -> Array[GrowthMarkData]: return growth_manager.get_unlocked_growth_marks()
func has_pending_growth_event() -> bool: return growth_manager.has_pending_growth_event()
func get_pending_growth_event() -> GrowthEventData: return growth_manager.get_pending_growth_event()
func confirm_growth_event(event_id: String) -> bool: return growth_manager.confirm_growth_event(event_id)
func get_growth_tendency(path_id: String) -> String: return growth_manager.get_growth_tendency(path_id)
func get_all_activity_records() -> Array[Dictionary]: return growth_manager.get_all_activity_records()
func can_show_growth_direction_event() -> bool: return growth_manager.can_show_growth_direction_event()
func get_growth_direction_options() -> Array[Dictionary]: return growth_manager.get_growth_direction_options()
func submit_growth_direction_choice(choice_id: String) -> GrowthDirectionResult: return growth_manager.submit_growth_direction_choice(choice_id)
func get_growth_direction_choice() -> GrowthDirectionChoiceData: return growth_manager.get_growth_direction_choice()
func get_branch_reaction_context(context_id: String) -> Dictionary: return growth_manager.get_branch_reaction_context(context_id)
func get_rabbit_life_summary() -> RabbitLifeSummaryData: return village_manager.get_rabbit_life_summary()
func can_trigger_stage1_ending() -> bool: return village_manager.can_trigger_stage1_ending()
func create_stage1_ending() -> EndingStateData: return village_manager.create_stage1_ending()
func complete_stage1_ending() -> EndingResult: return village_manager.complete_stage1_ending()
func has_completed_stage1_ending() -> bool: return village_manager.has_completed_stage1_ending()
func get_stage1_ending_result() -> EndingResult: return village_manager.get_stage1_ending_result()
func get_resident(resident_id: String) -> ResidentData: return resident_manager.get_resident(resident_id)
func get_resident_count() -> int: return resident_manager.get_resident_count()
func get_friend_count() -> int: return resident_manager.get_friend_count()
func interact_with_resident(resident_id: String, interaction_type: String, interaction_id := "") -> ResidentInteractionResult: return resident_manager.interact(resident_id, interaction_type, interaction_id)
func create_resident_invitation(resident_id: String, activity_id: String, invitation_id: String) -> Dictionary: return resident_manager.create_invitation(resident_id, activity_id, invitation_id)
func respond_to_resident_invitation(resident_id: String, invitation_id: String, accept: bool) -> Dictionary: return resident_manager.respond_to_invitation(resident_id, invitation_id, accept)
func get_village_stage2_progress() -> int: return village_manager.refresh_stage2_progress()

func _on_rabbit_returned(returned_rabbit: RabbitData) -> void:
	_update_character_visibility()
	if _in_home_room:
		reset_room_roam_wait()
	rabbit_status_changed.emit(returned_rabbit)
	life_event_manager.check_life_events()
	save_manager.save_game()

func _on_final_growth_completed(result: FinalGrowthResult) -> void:
	var history := save_manager.get_village_development_history_manager()
	if history != null: history.record_appearance("forest_final" if result.branch == "forest" else "lakeside_final", "growth_%s_final_001" % result.branch, result.completed_at)
	_request_save()

func _on_data_changed() -> void:
	_request_save()

func _request_save() -> void:
	if _save_requested:
		return
	_save_requested = true
	call_deferred("_flush_save")

func _flush_save() -> void:
	_save_requested = false
	save_manager.save_game()

func _update_character_visibility() -> void:
	if rabbit_data == null:
		return
	var stays_home := activity_manager.active_activity != null and activity_manager.active_activity.activity != null and activity_manager.active_activity.activity.activity_id == "home_rest"
	var should_show := _in_home_room and (not rabbit_data.is_away or stays_home)
	visible = should_show
	character_sprite.visible = should_show
	collision_shape.set_deferred("disabled", not should_show)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(save_manager):
		save_manager.save_game()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(save_manager):
			save_manager.save_game()
		get_tree().quit()

func print_status() -> void:
	if rabbit_data:
		print(rabbit_data.to_dict())
