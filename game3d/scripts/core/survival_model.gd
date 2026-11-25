class_name SurvivalModel
extends RefCounted

## Pure simulation-time survival & oxygen rules (decoupled from SceneTree/UI).
## Formula: air_used = base_air_per_second * activity_factor * equipment_factor * simulation_dt

var simulation_time_seconds: float = 0.0
var is_paused: bool = false

var health: float = GameConfig.MAX_HEALTH
var max_health: float = GameConfig.MAX_HEALTH
var stamina: float = GameConfig.MAX_STAMINA
var max_stamina: float = GameConfig.MAX_STAMINA

var oxygen_seconds: float = GameConfig.BASE_OXYGEN_CAPACITY_SECONDS
var oxygen_capacity_seconds: float = GameConfig.BASE_OXYGEN_CAPACITY_SECONDS
var equipment_factor: float = GameConfig.EQUIPMENT_FACTOR_DEFAULT

var depth_meters: float = 0.0
var max_depth_reached_meters: float = 0.0
var is_head_submerged: bool = false
var is_in_water: bool = false

var return_distance_meters: float = 0.0
var required_return_air_seconds: float = 0.0
var return_warning_active: bool = false
var critical_warning_active: bool = false

var collected_counts: Dictionary = {}
var total_collected_count: int = 0
var respawn_count: int = 0
var _stamina_exhausted: bool = false


func reset_vitals_on_respawn() -> void:
	health = max_health
	stamina = max_stamina
	_stamina_exhausted = false
	oxygen_seconds = oxygen_capacity_seconds
	is_head_submerged = false
	is_in_water = false
	depth_meters = 0.0
	return_warning_active = false
	critical_warning_active = false
	respawn_count += 1


func record_pickup(item_id: String, quantity: int = 1) -> void:
	if quantity <= 0:
		return
	collected_counts[item_id] = int(collected_counts.get(item_id, 0)) + quantity
	total_collected_count += quantity


func step(
	raw_dt: float,
	in_water: bool,
	head_submerged: bool,
	wants_fast_move: bool,
	is_moving: bool,
	current_depth_meters: float,
	route_return_distance_meters: float
) -> Dictionary:
	var result := {
		"dt_applied": 0.0,
		"air_used": 0.0,
		"needs_respawn": false,
		"is_fast_moving": false,
	}

	if is_paused or raw_dt <= 0.0:
		return result

	var dt := raw_dt
	simulation_time_seconds += dt
	is_in_water = in_water
	is_head_submerged = head_submerged
	depth_meters = maxf(0.0, current_depth_meters)
	if depth_meters > max_depth_reached_meters:
		max_depth_reached_meters = depth_meters

	# Compute exact fraction of dt spent sprinting/fast-swimming for frame-rate independence.
	# Once stamina hits 0 while holding Shift, stay in normal speed until Shift is released.
	if not wants_fast_move:
		_stamina_exhausted = false

	var fast_time := 0.0
	var normal_time := dt
	if wants_fast_move and is_moving and not _stamina_exhausted and stamina > 0.0:
		var drain_rate := (
			GameConfig.STAMINA_FAST_SWIM_DRAIN_PER_SECOND
			if in_water
			else GameConfig.STAMINA_SPRINT_DRAIN_PER_SECOND
		)
		var max_drainable := drain_rate * dt
		if stamina > max_drainable:
			fast_time = dt
			normal_time = 0.0
			stamina -= max_drainable
		else:
			fast_time = stamina / drain_rate
			normal_time = dt - fast_time
			stamina = 0.0
			_stamina_exhausted = true
		result["is_fast_moving"] = fast_time > 0.0
	else:
		stamina = minf(max_stamina, stamina + GameConfig.STAMINA_RECOVERY_PER_SECOND * dt)

	# Oxygen & HP update (exact sub-step split for O2->0 boundary consistency across FPS)
	if head_submerged:
		var air_rate_normal := GameConfig.BASE_AIR_PER_SECOND * GameConfig.ACTIVITY_FACTOR_NORMAL * equipment_factor
		var air_rate_fast := GameConfig.BASE_AIR_PER_SECOND * GameConfig.ACTIVITY_FACTOR_FAST_SWIM * equipment_factor
		var air_needed := air_rate_fast * fast_time + air_rate_normal * normal_time

		if oxygen_seconds >= air_needed:
			oxygen_seconds -= air_needed
			result["air_used"] = air_needed
		else:
			# O2 hits 0 partway through this step; apply starvation only on remaining time
			var avg_rate := air_needed / maxf(dt, 0.000001)
			var time_with_air := oxygen_seconds / maxf(avg_rate, 0.000001)
			var starve_time := maxf(0.0, dt - time_with_air)
			result["air_used"] = oxygen_seconds
			oxygen_seconds = 0.0
			health = maxf(0.0, health - GameConfig.O2_STARVE_DAMAGE_PER_SECOND * starve_time)
	else:
		oxygen_seconds = minf(
			oxygen_capacity_seconds,
			oxygen_seconds + GameConfig.SURFACE_O2_REFILL_PER_SECOND * dt
		)
		if health < max_health:
			health = minf(max_health, health + GameConfig.SURFACE_HEALTH_RECOVERY_PER_SECOND * dt)

	# Conservative return estimate using known route distance + 30% safety buffer (Section 09.3)
	return_distance_meters = maxf(0.0, route_return_distance_meters)
	var base_return_time := return_distance_meters / GameConfig.CONSERVATIVE_RETURN_SWIM_MPS
	required_return_air_seconds = base_return_time * GameConfig.RETURN_SAFETY_MARGIN

	if head_submerged:
		return_warning_active = oxygen_seconds <= required_return_air_seconds + 8.0 or oxygen_seconds <= 25.0
		critical_warning_active = oxygen_seconds <= required_return_air_seconds or oxygen_seconds <= 12.0
	else:
		return_warning_active = false
		critical_warning_active = false

	if health <= 0.0:
		result["needs_respawn"] = true

	result["dt_applied"] = dt
	return result


func get_oxygen_ratio() -> float:
	if oxygen_capacity_seconds <= 0.0:
		return 0.0
	return clampf(oxygen_seconds / oxygen_capacity_seconds, 0.0, 1.0)
