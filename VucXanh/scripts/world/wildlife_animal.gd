class_name WildlifeAnimal
extends AnimatableBody3D

const SPECIES := {
	"boar": {"name": "Lợn rừng", "tier": 1, "hp": 4, "food": "raw_boar", "qty": 3, "speed": 2.0, "alert": 6.0, "territory": 15.0, "land": true, "damage": 11.0, "respawn": 220.0},
	"deer": {"name": "Hươu", "tier": 2, "hp": 3, "food": "raw_venison", "qty": 3, "speed": 2.7, "alert": 9.0, "territory": 18.0, "land": true, "damage": 0.0, "respawn": 260.0},
	"squid": {"name": "Mực ống", "tier": 1, "hp": 2, "food": "raw_squid", "qty": 2, "speed": 2.9, "alert": 4.2, "territory": 15.0, "min_depth": 7.0, "max_depth": 22.0, "damage": 0.0, "respawn": 150.0},
	"octopus": {"name": "Bạch tuộc", "tier": 2, "hp": 4, "food": "raw_octopus", "qty": 2, "speed": 1.4, "alert": 4.0, "territory": 9.0, "min_depth": 15.0, "max_depth": 41.0, "damage": 0.0, "respawn": 210.0},
	"shark": {"name": "Cá mập rạn", "tier": 3, "hp": 8, "food": "raw_shark", "qty": 4, "speed": 3.2, "alert": 12.0, "territory": 27.0, "min_depth": 12.0, "max_depth": 36.0, "damage": 18.0, "respawn": 330.0},
}

enum Behavior { FORAGE, FLEE, WARN, CHARGE, RECOVER }
var uid: String
var species: String
var spec: Dictionary
var home: Vector3
var health: int
var harvested := false
var respawn_left := 0.0
var _state := Behavior.FORAGE
var _state_time := 0.0
var _clock := 0.0
var _phase := 0.0
var _model: MeshInstance3D
var _shape: CollisionShape3D


func configure(id: String, kind: String, at: Vector3, seed_phase: float) -> void:
	uid = id
	species = kind
	spec = SPECIES[kind]
	home = at
	_phase = seed_phase
	name = id
	sync_to_physics = false
	collision_layer = ReefFish.HIT_LAYER
	collision_mask = 0
	_model = WildlifeArt.build(kind)
	add_child(_model)
	_shape = CollisionShape3D.new()
	var hitbox := BoxShape3D.new()
	match kind:
		"boar": hitbox.size = Vector3(1.65, 0.91, 0.66)
		"deer": hitbox.size = Vector3(1.56, 1.65, 0.57)
		"squid": hitbox.size = Vector3(1.81, 0.52, 0.64)
		"octopus": hitbox.size = Vector3(1.24, 0.60, 1.20)
		"shark": hitbox.size = Vector3(3.23, 1.10, 0.75)
	_shape.shape = hitbox
	_shape.position.y = hitbox.size.y * 0.50 if on_land() else 0.0
	add_child(_shape)
	reset()


func on_land() -> bool:
	return bool(spec.get("land", false))


func reset() -> void:
	position = home
	rotation.y = _phase
	health = int(spec["hp"])
	_state = Behavior.FORAGE
	_state_time = 0.0
	_clock = 0.0
	respawn_left = 0.0
	harvested = false
	_refresh_model()


func prompt() -> String:
	var label := String(spec["name"])
	if health <= 0:
		return "[E] Lấy thịt · " + label
	return "%s · Cấp %d · %d/%d" % [label, spec["tier"], health, spec["hp"]]


func strike(damage: int, away: Vector3) -> bool:
	if health <= 0 or damage <= 0:
		return false
	health = maxi(0, health - damage)
	_state = Behavior.FLEE
	_state_time = (0.9 if species == "shark" else 4.0)
	if away.length_squared() > 0.01:
		rotation.y = atan2(-away.z, away.x)
	_refresh_model()
	return true


func collect(bag: InventoryContainer) -> Dictionary:
	if health > 0 or harvested:
		return {"ok": false, "reason": "Chưa thể lấy thịt."}
	var result := bag.add_item(String(spec["food"]), int(spec["qty"]))
	if result["ok"]:
		harvested = true
		respawn_left = float(spec["respawn"])
		_refresh_model()
	return result


func _refresh_model() -> void:
	visible = not harvested
	collision_layer = 0 if harvested else ReefFish.HIT_LAYER
	if health == 0:
		_model.rotation.z = 1.17 if on_land() else 0.16
		_model.position.y = -0.20 if on_land() else -0.06
	else:
		_model.rotation = Vector3.ZERO
		_model.position = Vector3.ZERO


func tick(delta: float, diver: FirstPersonDiver, world: IslandReefWorld) -> void:
	if harvested:
		respawn_left -= delta
		if respawn_left <= 0.0 and global_position.distance_squared_to(diver.global_position) > 22.0 * 22.0:
			reset()
		return
	if health <= 0 or global_position.distance_squared_to(diver.global_position) > 95.0 * 95.0:
		return
	_clock += delta
	_state_time = maxf(0.0, _state_time - delta)
	var eye := diver.head_pivot.global_position if not on_land() else diver.global_position
	var distance := global_position.distance_to(eye)
	var hears := distance < float(spec["alert"]) and (diver.is_submerged != on_land())
	var speed := float(spec["speed"])
	var territory := float(spec["territory"])
	var walk := _clock * 0.21 + _phase
	var target := home + Vector3(cos(walk), sin(walk * 1.6) * 0.12, sin(walk)) * territory * 0.56
	var bait: Variant = world.expedition.active_bait() if species == "shark" else null
	if bait != null and Vector3(bait).distance_to(home) < territory:
		_state = Behavior.RECOVER
		_state_time = 0.6
		target = bait
	elif _state == Behavior.WARN:
		target = eye
		speed = 0.0
		if _state_time <= 0.0:
			_state = Behavior.CHARGE
			_state_time = 1.25
	elif _state == Behavior.CHARGE:
		target = eye
		speed *= 2.4
		if distance < (1.45 if species == "shark" else 1.0):
			diver.apply_wildlife_hit(eye - global_position, float(spec["damage"]))
			_state_time = 0.0
		if _state_time <= 0.0 or not hears:
			_state = Behavior.RECOVER
			_state_time = 4.0
	elif _state == Behavior.FLEE and _state_time > 0.0:
		target = position + (position - eye).normalized() * territory
		speed *= 2.3
	elif (_state == Behavior.FORAGE or _state_time <= 0.0) and hears and home.distance_to(eye) < territory:
		if float(spec["damage"]) > 0.0:
			_state = Behavior.WARN
			_state_time = 0.95 if on_land() else 1.15
			diver.status_toast.emit("%s đang cảnh giới. Giữ khoảng cách." % spec["name"])
			diver.sound_cue.emit("predator")
		else:
			_state = Behavior.FLEE
			_state_time = 3.5
	elif _state_time <= 0.0:
		_state = Behavior.FORAGE

	var offset := target - home
	offset.y = 0.0
	if offset.length() > territory:
		var edge := offset.limit_length(territory)
		target.x = home.x + edge.x
		target.z = home.z + edge.z
	_travel(target, speed, delta, world)
	_model.position.y = sin(_clock * (7.0 if on_land() else 3.4)) * (0.04 if on_land() else 0.07)
	_model.rotation.x = sin(_clock * 3.2) * (0.02 if on_land() else 0.085)


func _travel(target: Vector3, speed: float, delta: float, world: IslandReefWorld) -> void:
	var direction := target - position
	if on_land():
		direction.y = 0.0
	if direction.length_squared() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.z, direction.x), minf(1.0, 5.5 * delta))
	var next := position + direction.limit_length(speed * delta)
	var ground := world.get_terrain_height(next.x, next.z)
	if on_land():
		if ground < 0.42 or absf(ground - position.y) > 0.6:
			return
		next.y = ground
	else:
		var lower := maxf(ground + (0.38 if species == "octopus" else 0.85), -float(spec["max_depth"]))
		var upper := -float(spec["min_depth"])
		if lower > upper:
			return
		next.y = clampf(next.y, lower, upper)
		if species == "octopus":
			next.y = move_toward(next.y, lower + 0.05, delta * 1.2)
	var from := position + Vector3.UP * (0.55 if on_land() else 0.0)
	var to := next + Vector3.UP * (0.55 if on_land() else 0.0)
	if from.distance_squared_to(to) > 0.0001:
		var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return
	position = next


func save_record() -> Dictionary:
	if health == int(spec["hp"]) and not harvested:
		return {}
	return {"health": health, "harvested": harvested, "rest": maxf(0.0, respawn_left),
		"at": [position.x, position.y, position.z]}


func load_record(record: Dictionary) -> void:
	reset()
	health = clampi(int(record.get("health", spec["hp"])), 0, int(spec["hp"]))
	harvested = bool(record.get("harvested", false)) and health == 0
	respawn_left = clampf(float(record.get("rest", 0.0)), 0.0, float(spec["respawn"]))
	if record.has("at"):
		var at: Array = record["at"]
		position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	_refresh_model()
