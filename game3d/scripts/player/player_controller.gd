class_name PlayerController
extends CharacterBody3D

## First-person 3D CharacterBody3D controller handling walking, jumping,
## underwater swimming, smooth pier/shore exit, RayCast3D look-at targeting,
## survival simulation updates, and safe pause/cursor isolation.

signal interaction_triggered(payload: Dictionary)
signal status_message(message: String)
signal pause_toggled(is_paused: bool)

@export var mouse_sensitivity: float = 0.0022
@export var head_bob_enabled: bool = false

var survival := SurvivalModel.new()
var world_ref: IslandWorld
var audio_ref: AudioSynth

var head_pivot: Node3D
var camera: Camera3D
var interact_ray: RayCast3D
var dive_light: SpotLight3D

var _pitch: float = 0.0
var _water_overlap_count: int = 0
var _was_head_submerged: bool = false
var _was_in_water: bool = false
var _targeted_item: InteractableItem = null
var _targeted_distance: float = 0.0
var _bob_timer: float = 0.0
var _warning_beep_timer: float = 0.0
var _resume_click_guard: float = 0.0

var _underwater_trail: Array[Vector3] = []
var _underwater_trail_length: float = 0.0


func _ready() -> void:
	InputSetup.ensure_actions()
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = GameConfig.PLAYER_RADIUS_METERS
	cap.height = GameConfig.PLAYER_HEIGHT_METERS
	col.shape = cap
	col.position = Vector3(0.0, GameConfig.PLAYER_HEIGHT_METERS * 0.5, 0.0)
	add_child(col)

	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, GameConfig.PLAYER_EYE_HEIGHT_METERS, 0.0)
	add_child(head_pivot)

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.fov = 75.0
	camera.near = 0.08
	camera.far = 220.0
	head_pivot.add_child(camera)

	interact_ray = RayCast3D.new()
	interact_ray.name = "InteractRay"
	interact_ray.target_position = Vector3(0.0, 0.0, -GameConfig.INTERACT_RANGE_METERS)
	interact_ray.collision_mask = 3 # World (1) + Interactables (2) so walls block pickup through rock
	interact_ray.collide_with_bodies = true
	interact_ray.collide_with_areas = false
	head_pivot.add_child(interact_ray)

	dive_light = SpotLight3D.new()
	dive_light.name = "DiveLight"
	dive_light.light_color = Color("#E8F6F2")
	dive_light.light_energy = 1.8
	dive_light.spot_range = 24.0
	dive_light.spot_angle = 36.0
	dive_light.visible = false
	head_pivot.add_child(dive_light)

	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func bind_world(world: IslandWorld, audio: AudioSynth = null) -> void:
	world_ref = world
	audio_ref = audio
	if world_ref != null and world_ref.water_area != null:
		if not world_ref.water_area.body_entered.is_connected(_on_water_entered):
			world_ref.water_area.body_entered.connect(_on_water_entered)
		if not world_ref.water_area.body_exited.is_connected(_on_water_exited):
			world_ref.water_area.body_exited.connect(_on_water_exited)
	global_position = world_ref.get_spawn_position() if world_ref != null else GameConfig.ISLAND_SPAWN_POS
	# Face east (+X) toward the wooden pier and lagoon
	rotation.y = -PI * 0.5


func set_paused(paused: bool) -> void:
	survival.is_paused = paused
	if not paused:
		_resume_click_guard = 0.20
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	pause_toggled.emit(paused)


func respawn_at_camp() -> void:
	if world_ref != null:
		global_position = world_ref.get_spawn_position()
	else:
		global_position = GameConfig.ISLAND_SPAWN_POS
	velocity = Vector3.ZERO
	_water_overlap_count = 0
	_underwater_trail.clear()
	_underwater_trail_length = 0.0
	survival.reset_vitals_on_respawn()
	status_message.emit("Đã hồi sức tại điểm trú trên đảo.")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		set_paused(not survival.is_paused)
		return

	if survival.is_paused:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
		head_pivot.rotation.x = _pitch
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _resume_click_guard > 0.0:
			return
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
	elif event.is_action_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	if _resume_click_guard > 0.0:
		_resume_click_guard = maxf(0.0, _resume_click_guard - delta)

	if survival.is_paused:
		return

	var head_y := head_pivot.global_position.y
	var in_water := _water_overlap_count > 0 or global_position.y < GameConfig.WATER_SURFACE_Y_METERS - 0.55
	var head_submerged := head_y < GameConfig.WATER_SURFACE_Y_METERS
	var depth_m := maxf(0.0, GameConfig.WATER_SURFACE_Y_METERS - head_y)

	if in_water != _was_in_water:
		_was_in_water = in_water
		if audio_ref != null:
			audio_ref.play_splash(in_water)

	if head_submerged and not _was_head_submerged:
		_underwater_trail.clear()
		_underwater_trail.append(global_position)
		_underwater_trail_length = 0.0
	elif not head_submerged and _was_head_submerged:
		_underwater_trail.clear()
		_underwater_trail_length = 0.0
	_was_head_submerged = head_submerged

	if head_submerged:
		_update_underwater_trail()

	# Read movement intent cleanly
	var move_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wants_fast := Input.is_action_pressed("sprint_or_fast_swim")
	var wants_up := Input.is_action_pressed("jump_or_swim_up")
	var wants_down := Input.is_action_pressed("swim_down")
	var has_move_input := move_vec.length_squared() > 0.01 or (in_water and (wants_up or wants_down))

	var route_return_dist := _estimate_return_distance_meters()
	var step_res := survival.step(
		delta,
		in_water,
		head_submerged,
		wants_fast,
		has_move_input,
		depth_m,
		route_return_dist
	)
	if step_res["needs_respawn"]:
		respawn_at_camp()
		return

	var fast_active: bool = step_res["is_fast_moving"]
	if in_water:
		_step_swimming(delta, move_vec, fast_active, wants_up, wants_down, head_y)
	else:
		_step_walking(delta, move_vec, fast_active, wants_up)

	move_and_slide()

	# Keep player within playable bay perimeter cleanly (without jarring invisible cliff walls)
	global_position.x = clampf(global_position.x, -46.0, 74.0)
	global_position.z = clampf(global_position.z, -42.0, 42.0)

	# Update look-at raycast & lighting
	_update_look_ray()
	if dive_light != null:
		dive_light.visible = head_submerged and depth_m > 2.5
	if world_ref != null:
		world_ref.update_underwater_atmosphere(head_pivot.global_position.y, depth_m)

	# Optional subtle camera bob (off by default to reduce motion sickness)
	if head_bob_enabled and Vector2(velocity.x, velocity.z).length() > 0.8 and (is_on_floor() or in_water):
		_bob_timer += delta * (7.5 if not in_water else 4.2)
		camera.position.y = sin(_bob_timer) * (0.045 if not in_water else 0.025)
	else:
		camera.position.y = lerpf(camera.position.y, 0.0, minf(1.0, delta * 10.0))

	# Calm, escalating warning beep when air drops near return budget
	if survival.return_warning_active:
		_warning_beep_timer -= delta
		if _warning_beep_timer <= 0.0:
			_warning_beep_timer = 1.6 if survival.critical_warning_active else 3.8
			if audio_ref != null:
				audio_ref.play_warning_beep(survival.critical_warning_active)
	else:
		_warning_beep_timer = 0.0


func _step_walking(delta: float, move_vec: Vector2, fast_active: bool, wants_up: bool) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	var speed := GameConfig.SPRINT_SPEED_MPS if fast_active else GameConfig.WALK_SPEED_MPS
	var dir := (global_basis * Vector3(move_vec.x, 0.0, move_vec.y)).normalized()

	velocity.x = lerpf(velocity.x, dir.x * speed, minf(1.0, delta * 14.0))
	velocity.z = lerpf(velocity.z, dir.z * speed, minf(1.0, delta * 14.0))

	if is_on_floor():
		if wants_up:
			velocity.y = GameConfig.JUMP_VELOCITY_MPS
	else:
		velocity.y -= GameConfig.GRAVITY_MPS2 * delta


func _step_swimming(delta: float, move_vec: Vector2, fast_active: bool, wants_up: bool, wants_down: bool, head_y: float) -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var speed := GameConfig.FAST_SWIM_SPEED_MPS if fast_active else GameConfig.SWIM_SPEED_MPS

	# Forward follows look direction (so looking down swims deeper); strafe remains horizontal
	var cam_forward := -camera.global_basis.z
	var cam_right := camera.global_basis.x
	var target_vel := (cam_forward * -move_vec.y + cam_right * move_vec.x)
	if target_vel.length_squared() > 0.001:
		target_vel = target_vel.normalized() * speed

	if wants_up:
		target_vel.y += GameConfig.SWIM_VERTICAL_SPEED_MPS
	if wants_down:
		target_vel.y -= GameConfig.SWIM_VERTICAL_SPEED_MPS

	# Prevent shooting wildly above water surface when just swimming forward
	if head_y > GameConfig.WATER_SURFACE_Y_METERS + 0.12 and not wants_up and target_vel.y > 0.0:
		target_vel.y = 0.0

	var blend := 1.0 - exp(-GameConfig.SWIM_DRAG_PER_SEC * delta)
	velocity = velocity.lerp(target_vel, blend)

	# Smooth climb-out onto pier edge or beach shoreline without snagging
	if head_y > -0.85 and (wants_up or (is_on_wall() and move_vec.y < -0.1)):
		velocity.y = maxf(velocity.y, GameConfig.PIER_EXIT_BOOST_MPS)


func _update_underwater_trail() -> void:
	if _underwater_trail.is_empty():
		_underwater_trail.append(global_position)
		_underwater_trail_length = 0.0
		return
	# Trim loopbacks if player returns close to an earlier breadcrumb
	for i in range(_underwater_trail.size() - 2, -1, -1):
		if global_position.distance_to(_underwater_trail[i]) < GameConfig.TRAIL_STEP_METERS * 1.1:
			_underwater_trail.resize(i + 1)
			_recompute_trail_length()
			return
	var last_p := _underwater_trail[_underwater_trail.size() - 1]
	var seg := global_position.distance_to(last_p)
	if seg >= GameConfig.TRAIL_STEP_METERS:
		_underwater_trail.append(global_position)
		_underwater_trail_length += seg


func _recompute_trail_length() -> void:
	_underwater_trail_length = 0.0
	for i in range(1, _underwater_trail.size()):
		_underwater_trail_length += _underwater_trail[i].distance_to(_underwater_trail[i - 1])


func _estimate_return_distance_meters() -> float:
	var direct_to_pier := global_position.distance_to(GameConfig.PIER_ANCHOR_POS)
	var vertical_to_surface := maxf(0.0, GameConfig.WATER_SURFACE_Y_METERS - head_pivot.global_position.y)
	var known_route := maxf(direct_to_pier, _underwater_trail_length)
	return maxf(vertical_to_surface, known_route)


func _update_look_ray() -> void:
	interact_ray.force_raycast_update()
	var next_target: InteractableItem = null
	var next_dist := 0.0
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col is InteractableItem:
			next_target = col
			next_dist = interact_ray.global_position.distance_to(interact_ray.get_collision_point())

	if _targeted_item != next_target:
		if is_instance_valid(_targeted_item):
			_targeted_item.set_highlighted(false)
		_targeted_item = next_target
		if is_instance_valid(_targeted_item):
			_targeted_item.set_highlighted(true)
	_targeted_distance = next_dist


func get_targeted_prompt() -> String:
	if is_instance_valid(_targeted_item):
		return _targeted_item.get_prompt_text(_targeted_distance)
	return ""


func try_interact_targeted() -> bool:
	return _try_interact()


func _try_interact() -> bool:
	if not is_instance_valid(_targeted_item):
		return false
	var payload := _targeted_item.interact()
	var qty := int(payload.get("quantity", 0))
	if qty > 0:
		survival.record_pickup(String(payload.get("item_id", "")), qty)
	if audio_ref != null:
		audio_ref.play_pickup()
	_targeted_item = null
	interaction_triggered.emit(payload)
	return true


func _on_water_entered(body: Node3D) -> void:
	if body == self:
		_water_overlap_count += 1


func _on_water_exited(body: Node3D) -> void:
	if body == self:
		_water_overlap_count = maxi(0, _water_overlap_count - 1)
