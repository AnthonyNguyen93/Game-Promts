class_name ExpeditionWorld
extends Node3D

const DOCK := Vector3(9.0, 0.22, 5.5)
const REEF_VENT := Vector3(96.0, -20.2, 28.0)
const MAP_CELL := 15.0
const SITE_NAMES := {
	"home": "Vịnh Trú Ẩn", "survey": "Đảo Đông Bắc", "observatory": "Đảo Đá Nam",
	"reef": "Rạn Ngoài", "freighter": "Tàu Hàng", "cave": "Hang Ngầm",
}
const SITES := {
	"home": Vector2(-14.0, 0.0), "survey": GameConfig.NORTHEAST_ISLAND,
	"observatory": GameConfig.SOUTH_ISLAND, "reef": GameConfig.OUTER_REEF,
	"freighter": Vector2(131.0, 23.0), "cave": Vector2(169.0, 45.0),
}
var world: IslandReefWorld
var raft_unlocked := false
var piloting := false
var cargo := InventoryContainer.new(GameConfig.RAFT_SLOT_COUNT, 9999.0, true)
var charts: Dictionary = {}
var explored: Dictionary = {}
var buoys: Array[Vector3] = []
var caches: Array[ExpeditionMarker] = []
var deposits: Dictionary = {}
var thermal_hatch: LockedHatch
var return_hatch: LockedHatch
var clock := 190.0
var _raft_marker: ExpeditionMarker
var _predator: ExpeditionMarker
var _predator_home := Vector3(99.0, -17.1, 24.0)
var _predator_hold := 0.0
var _predator_call := 0.0
var _vent_wait := 0.0
var _raft_speed := 0.0
var _wreck := Node3D.new()


static func seabed(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var east := smoothstep(61.0, 190.0, x)
	var deep := -12.0 - east * 50.0 + sin(z * 0.068) * 1.6 + cos(x * 0.081) * 1.5
	var reef := -22.0 - 0.4 * sin(z * 0.3)
	deep = lerpf(deep, reef, 1.0 - smoothstep(9.0, 26.0, point.distance_to(GameConfig.OUTER_REEF)))
	var wreck_distance := point.distance_to(Vector2(131.0, 23.0))
	deep = lerpf(deep, -35.0, 1.0 - smoothstep(10.0, 22.0, wreck_distance))
	var cave_center := Vector2(169.0, 45.0)
	var cave := -51.8 - 0.19 * maxf(x - 161.0, 0.0)
	deep = lerpf(deep, cave, 1.0 - smoothstep(15.0, 30.0, point.distance_to(cave_center)))
	for island: Vector2 in [GameConfig.NORTHEAST_ISLAND, GameConfig.SOUTH_ISLAND]:
		var offset := point - island
		var d := Vector2(offset.x, offset.y * 1.13).length()
		var land := lerpf(5.0, -1.2, smoothstep(2.0, 23.0, d)) - smoothstep(23.0, 34.0, d) * 6.0
		deep = lerpf(deep, land, 1.0 - smoothstep(31.0, 48.0, d))
	return deep


func _ready() -> void:
	_build_island(GameConfig.NORTHEAST_ISLAND, "survey_journal", "[E] Đọc nhật ký khảo sát", Color("#D79A61"))
	_build_island(GameConfig.SOUTH_ISLAND, "observatory_blueprint", "[E] Đọc bản vẽ đài quan trắc", Color("#77BDB7"))
	_build_deposits()
	_build_freighter()
	_build_caves()
	_build_reef()
	_raft_marker = _marker(world._dock_raft, "sail_raft", "[E] Lái bè · [K] Khoang hàng", Vector3(0.0, 0.90, 0.0), Vector3(2.1, 0.85, 3.0))
	reset()


func _build_island(center: Vector2, id: String, prompt: String, tint: Color) -> void:
	var at := Vector3(center.x, world.get_terrain_height(center.x, center.y), center.y)
	var wood: Material = load("res://assets/materials/mat_wood_planks.tres")
	var stone: Material = load("res://assets/materials/mat_coastal_stone.tres")
	for i in 13:
		var a := i * 2.39
		var p := center + Vector2(cos(a), sin(a)) * (6.0 + float(i % 4) * 3.4)
		var palm := world._make_palm_node()
		palm.position = Vector3(p.x, world.get_terrain_height(p.x, p.y), p.y)
		palm.rotation.y = a
		palm.scale *= 0.79 + float(i % 4) * 0.11
		add_child(palm)
	for i in 6:
		var p := center + Vector2(cos(i * 2.39), sin(i * 2.39)) * 18.0
		world._add_solid_mesh(self, Vector3(p.x, world.get_terrain_height(p.x, p.y) + 0.05, p.y), Vector3(2.5, 1.7, 1.9), stone, GouacheMeshes.build_coastal_boulder(i % 3 + 1))
	world._add_solid_box(self, "StationDeck", at + Vector3(0.9, 0.10, 0.0), Vector3(5.4, 0.28, 4.0), wood)
	world._add_solid_box(self, "WeatheredCanopy", at + Vector3(0.9, 2.4, 0.0), Vector3(5.3, 0.20, 4.0), _paint(tint))
	for x in [-1.45, 3.25]:
		for z in [-1.77, 1.77]:
			world._add_solid_box(self, "CanopyPost", at + Vector3(x, 1.05, z), Vector3(0.17, 2.65, 0.17), wood)
	_prop_marker(id, prompt, at + Vector3(0.9, 0.90, 0.0), tint, Vector3(0.68, 0.32, 0.48))


func _build_deposits() -> void:
	for i in 8:
		_deposit("home_wood_%d" % i, "Thân gỗ dạt", "axe", 1, 3, {"driftwood": 3, "resin": 1},
			Vector2(-19.0 + i * 1.9, 10.2 + sin(i * 0.85) * 1.15), Color("#856043"))
		_deposit("home_palm_%d" % i, "Bụi cọ", "axe", 1, 2, {"plant_fiber": 4},
			Vector2(-17.0 + i * 1.82, 3.9 + cos(i) * 1.1), Color("#648E44"))
		_deposit("home_rock_%d" % i, "Đá ven bờ", "pick", 1, 3, {"stone": 2, "flint": 2},
			Vector2(-19.2 + i * 2.2, -7.7 + cos(i) * 1.1), Color("#727B7C"))
	for i in 5:
		_deposit("salvage_%d" % i, "Thùng xác thuyền", "axe", 1, 4, {"hardwood": 3, "iron_scrap": 3, "resin": 1},
			GameConfig.NORTHEAST_ISLAND + Vector2(-12.0 + 5.6 * i, 10.5), Color("#AA714A"))
		_deposit("ironwood_%d" % i, "Gỗ già", "axe", 2, 4, {"hardwood": 5, "resin": 3},
			GameConfig.NORTHEAST_ISLAND + Vector2(-12.0 + 5.6 * i, -9.0), Color("#754533"))
		_deposit("copper_%d" % i, "Mạch đồng", "pick", 1, 3, {"copper_scrap": 3},
			Vector2(65.0 + i * 5.0, 16.0 + cos(i) * 3.0), Color("#AD7B59"))
		_deposit("quartz_%d" % i, "Mạch thạch anh", "pick", 1, 3, {"quartz_crystal": 3},
			Vector2(74.0 + i * 5.2, 31.0 + sin(i) * 3.0), Color("#7BA7A3"))
		_deposit("coral_%d" % i, "San hô và rong", "knife", 1, 2, {"coral_sample": 2, "plant_fiber": 2},
			Vector2(88.0 + i * 2.5, 21.0 + sin(i) * 4.0), Color("#D87562"))
	for i in 3:
		_deposit("deep_titan_%d" % i, "Quặng Titan", "pick", 2, 5, {"titanium": 2},
			Vector2(173.5 + 5.0 * i, 41.0), Color("#8A7ABB"))
		_deposit("deep_crystal_%d" % i, "Tinh thể sâu", "pick", 2, 4, {"deep_crystal": 2},
			Vector2(170.0 + 4.5 * i, 49.5), Color("#46B9BE"))


func _deposit(id: String, label: String, tool: String, tier: int, hp: int, loot: Dictionary, at: Vector2, tint: Color) -> void:
	var node := HarvestNode.new()
	node.setup(id, label, tool, tier, hp, loot, tint)
	node.position = Vector3(at.x, world.get_terrain_height(at.x, at.y) + 0.03, at.y)
	node.rotation.y = sin(at.x * 0.8) * 2.0
	add_child(node)
	deposits[id] = node


func _build_freighter() -> void:
	_wreck.position = Vector3(131.0, -35.8, 23.0)
	_wreck.rotation = Vector3(0.0, -0.34, 0.12)
	add_child(_wreck)
	var steel: Material = load("res://assets/materials/mat_wreck_trim.tres")
	var dark: Material = load("res://assets/materials/mat_wreck_bay_dark.tres")
	world._add_solid_box(_wreck, "Keel", Vector3(0, 0.34, 0), Vector3(9.0, 0.8, 17.0), steel)
	var hull := MeshInstance3D.new()
	hull.mesh = GouacheMeshes.build_wreck_hull(16.7, 4.8, 1.75)
	hull.rotation.y = PI / 2.0
	hull.position.y = 0.42
	hull.material_override = steel
	_wreck.add_child(hull)
	world._add_solid_box(_wreck, "CollapsedDeck", Vector3(0, 4.4, 0), Vector3(9.2, 0.58, 17.0), steel)
	for side in [-1.0, 1.0]:
		world._add_solid_box(_wreck, "Hull", Vector3(side * 4.1, 2.21, 0), Vector3(0.9, 4.6, 17.0), dark)
		for end in [-1.0, 1.0]:
			world._add_solid_box(_wreck, "Bulkhead", Vector3(side * 2.78, 1.9, end * 8.0), Vector3(2.66, 2.36, 0.64), steel)
		for i in 4:
			world._add_solid_box(_wreck, "Rib", Vector3(side * 3.48, 1.4, -6 + 4.0 * i), Vector3(0.22, 2.5, 0.24), steel)
	for end in [-1.0, 1.0]:
		world._add_solid_box(_wreck, "Lintel", Vector3(0, 3.67, end * 8.0), Vector3(8.25, 1.22, 0.64), dark)
		world._add_solid_box(_wreck, "Sill", Vector3(0, 0.48, end * 8.0), Vector3(2.95, 0.49, 0.64), dark)
	thermal_hatch = _hatch(8.0, "thermal_cutter")
	return_hatch = _hatch(-8.0, "inside")
	_prop_marker("pressure_blueprint", "[E] Lấy bản vẽ chịu áp suất", _wreck.to_global(Vector3(0.8, 1.55, -4.5)), Color("#60C1C6"), Vector3(0.66, 0.34, 0.47))
	world._add_solid_box(_wreck, "CargoCrates", Vector3(2.5, 1.17, -2.5), Vector3(1.12, 0.85, 1.8), dark)


func _hatch(z: float, gear: String) -> LockedHatch:
	var hatch := LockedHatch.new()
	hatch.position = Vector3(0.0, 1.82, z)
	hatch.required_gear = gear
	hatch.configure()
	_wreck.add_child(hatch)
	return hatch


func inside_freighter(at: Vector3) -> bool:
	var local := _wreck.to_local(at)
	return absf(local.z) < 7.8 and absf(local.x) < 3.7 and local.y > 0.4 and local.y < 4.26


func _build_caves() -> void:
	var basalt: Material = load("res://assets/materials/mat_wreck_bay_dark.tres")
	for i in 8:
		var x := 160.0 + 4.0 * i
		var top := world.get_terrain_height(x, 45.0) + 4.9
		world._add_solid_box(self, "CaveCeiling", Vector3(x, top, 45.0 + sin(i) * 0.45), Vector3(4.65, 3.2 + absf(cos(i)), 15.0), basalt)
		for side in [-1.0, 1.0]:
			world._add_solid_box(self, "CaveWall", Vector3(x, top - 3.05, 45.0 + side * (7.5 + cos(i) * 0.5)),
				Vector3(4.45, 7.3, 2.45), basalt)
		if i in [2, 3, 4, 5, 6]:
			world._add_solid_box(self, "CaveSpine", Vector3(x, top - 3.05, 45.0), Vector3(4.42, 7.3, 2.0), basalt)
	var end_floor := world.get_terrain_height(186.0, 49.0)
	world._add_solid_box(self, "CorePedestal", Vector3(186.0, end_floor + 0.29, 49.0), Vector3(1.4, 0.6, 1.4), basalt)


func _build_reef() -> void:
	var stone: Material = load("res://assets/materials/mat_wreck_trim.tres")
	for i in 9:
		var x := 85.0 + i * 2.6
		var z := 24.0 + sin(i * 2.1) * 5.0
		world._add_solid_box(self, "ReefCover", Vector3(x, world.get_terrain_height(x, z) + 0.6, z), Vector3(1.9, 3.6, 2.8), stone)
	var predator_mesh := SphereMesh.new()
	predator_mesh.radius = 0.5
	predator_mesh.height = 1.70
	predator_mesh.radial_segments = 10
	predator_mesh.rings = 6
	_predator = _marker(self, "predator", "", _predator_home, Vector3(1.6, 0.6, 0.7))
	var body := MeshInstance3D.new()
	body.mesh = predator_mesh
	body.rotation.z = PI / 2.0
	body.scale = Vector3(0.55, 1.2, 0.72)
	body.material_override = _paint(Color("#406677"))
	_predator.add_child(body)
	for offset in [Vector3(-0.65, 0, 0), Vector3(0.03, 0.23, 0)]:
		var fin := MeshInstance3D.new()
		var fin_mesh := PrismMesh.new()
		fin_mesh.size = Vector3(0.46, 0.63, 0.13)
		fin.mesh = fin_mesh
		fin.material_override = body.material_override
		fin.position = offset
		_predator.add_child(fin)
	for i in 4:
		var node := MeshInstance3D.new()
		var jelly := SphereMesh.new()
		jelly.radius = 0.38
		jelly.height = 0.43
		node.mesh = jelly
		node.material_override = _paint(Color("#B774AD"), true)
		node.position = Vector3(90.3 + i * 3.35, -18.8 + sin(i) * 0.6, 33.2 + cos(i) * 2.0)
		add_child(node)
		for leg in 4:
			var strand := MeshInstance3D.new()
			var cord := CylinderMesh.new()
			cord.height = 0.56
			cord.top_radius = 0.025
			cord.bottom_radius = 0.01
			strand.mesh = cord
			strand.position = Vector3(0.18 * cos(leg * TAU / 4), -0.34, 0.18 * sin(leg * TAU / 4))
			strand.material_override = node.material_override
			node.add_child(strand)
		world._jellies.append({"node": node, "base_y": node.position.y, "phase": float(i)})
	for i in 13:
		var bubble := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.05 + (i % 4) * 0.025
		shape.height = shape.radius * 2.0
		bubble.mesh = shape
		bubble.material_override = _paint(Color("#82D9D3"), true)
		bubble.position = REEF_VENT + Vector3(cos(i) * 0.3, -float(i) * 0.27, sin(i) * 0.29)
		add_child(bubble)
		world._bubbles.append({"node": bubble, "speed": 0.54, "phase": float(i), "ox": bubble.position.x, "oy": REEF_VENT.y - 3.4, "top": REEF_VENT.y + 3.4})


func spawn_loot(parent: Node3D, items: Array[PickupItem]) -> void:
	var entries := [
		["freighter_cell", "battery", 2, _wreck.to_global(Vector3(-1.15, 1.1, -2.5))],
		["freighter_parts", "components", 3, _wreck.to_global(Vector3(1.0, 1.05, -3.1))],
		["deep_signal_core", "signal_core", 1, Vector3(186.0, world.get_terrain_height(186.0, 49.0) + 1.05, 49.0)],
		["survey_fruit", "coconut", 2, _ground(Vector2(106, -61))],
		["survey_rocks", "stone", 3, _ground(Vector2(117, -64))],
		["observatory_water", "clean_water", 2, _ground(Vector2(24, 142))],
		["reef_rubber", "rubber", 2, _ground(Vector2(91, 29))],
		["outer_reef_rubber", "rubber", 3, _ground(Vector2(102, 32))],
		["shallow_recon_rubber", "rubber", 2, _ground(Vector2(47.9, 3.6))],
	]
	for entry in entries:
		if world.legacy_route and entry[1] == "signal_core":
			continue
		var item := PickupItem.new()
		item.configure_pickup(entry[0], entry[1], entry[2], -1.0)
		item.position = entry[3]
		parent.add_child(item)
		items.append(item)


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, world.get_terrain_height(at.x, at.y) + 0.33, at.y)


func _marker(parent: Node3D, id: String, prompt: String, at: Vector3, size: Vector3) -> ExpeditionMarker:
	var marker := ExpeditionMarker.new()
	marker.setup(id, prompt, size)
	marker.name = id
	marker.position = at
	parent.add_child(marker)
	return marker


func _prop_marker(id: String, prompt: String, at: Vector3, tint: Color, size: Vector3) -> ExpeditionMarker:
	var marker := _marker(self, id, prompt, at, size)
	var model := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	model.mesh = box
	model.material_override = _paint(tint, true)
	marker.add_child(model)
	return marker


func _paint(tint: Color, emissive: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = emissive
	mat.emission = tint * 0.48
	return mat


func reset() -> void:
	for cache in caches:
		if is_instance_valid(cache):
			cache.queue_free()
	caches.clear()
	for buoy in get_tree().get_nodes_in_group("expedition_buoys"):
		if is_ancestor_of(buoy):
			buoy.queue_free()
	buoys.clear()
	cargo = InventoryContainer.new(GameConfig.RAFT_SLOT_COUNT, 9999.0, true)
	charts.clear()
	explored.clear()
	reveal(Vector3(-15.4, 0.0, 3.2))
	clock = 190.0
	piloting = false
	_raft_speed = 0.0
	world._dock_raft.position = DOCK
	world._dock_raft.rotation_degrees = Vector3(0.0, -56.0, 0.0)
	set_raft(false)
	thermal_hatch.set_cut_open(false)
	return_hatch.set_cut_open(false)
	for deposit: HarvestNode in deposits.values():
		deposit.set_health(deposit.max_health)


func daylight() -> float:
	return smoothstep(-0.28, 0.45, sin(clock / GameConfig.DAY_SECONDS * TAU))


func set_raft(enabled: bool) -> void:
	raft_unlocked = enabled
	_raft_marker.prompt = "[E] Lái bè · [K] Khoang hàng" if enabled else "Bè chưa sẵn sàng · Chế Bè buồm tại Bàn chế tạo"


func sail(delta: float, input: Vector2, diver: FirstPersonDiver) -> void:
	var raft := world._dock_raft
	var yaw := raft.rotation.y - input.x * delta * 1.4
	raft.rotation = Vector3.ZERO
	var speed_target := (-input.y * 9.7) if input.y < 0.0 else (-input.y * 3.4)
	_raft_speed = move_toward(_raft_speed, speed_target, 5.0 * delta)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var next := raft.position + forward * _raft_speed * delta
	var edge := GameConfig.WORLD_EDGE - 3.0
	next.x = clampf(next.x, -edge, edge)
	next.z = clampf(next.z, -edge, edge)
	var ahead := next + forward * signf(_raft_speed) * 0.68
	if world.get_terrain_height(ahead.x, ahead.z) < -0.30:
		raft.position = next
	else:
		_raft_speed = 0.0
	raft.rotation.y = yaw
	diver.global_position = raft.to_global(Vector3(0.0, 0.34, 0.80))
	diver.velocity = Vector3.ZERO


func leave_raft(diver: FirstPersonDiver) -> void:
	piloting = false
	_raft_speed = 0.0
	var at := world._dock_raft.to_global(Vector3(1.30, 0.0, 0.65))
	at.y = maxf(-0.15, world.get_terrain_height(at.x, at.z) + 0.12)
	diver.global_position = at


func reveal(at: Vector3) -> void:
	var cell := cell_at(Vector2(at.x, at.z))
	for x in range(-1, 2):
		for z in range(-1, 2):
			explored[cell + Vector2i(x, z)] = true


static func cell_at(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / MAP_CELL), floori(at.y / MAP_CELL))


func step(delta: float, diver: FirstPersonDiver) -> void:
	clock = fposmod(clock + delta, GameConfig.DAY_SECONDS)
	reveal(diver.global_position)
	for deposit: HarvestNode in deposits.values():
		deposit.step(delta)
	_vent_wait = maxf(0.0, _vent_wait - delta)
	var eye := diver.head_pivot.global_position
	if diver.is_submerged and _vent_wait <= 0.0:
		var offset := eye - REEF_VENT
		if Vector2(offset.x, offset.z).length() < 1.4 and absf(offset.y) < 1.8 and diver.survival.receive_vent_air(27.0):
			_vent_wait = 25.0
			diver.status_toast.emit("Rạn Ngoài · Bọt khí nạp thêm 27 giây bình O2.")
			diver.sound_cue.emit("surface")
	_update_predator(delta, diver, eye)


func _update_predator(delta: float, diver: FirstPersonDiver, eye: Vector3) -> void:
	_predator_hold = maxf(0.0, _predator_hold - delta)
	_predator_call = maxf(0.0, _predator_call - delta)
	var patrol := _predator_home + Vector3(cos(clock * 0.43) * 7.8, sin(clock * 0.35) * 1.3, sin(clock * 0.43) * 4.4)
	var gap := eye.distance_to(_predator.position)
	var chase := diver.is_submerged and gap < (14.0 if diver.torch_lit else 5.2) and eye.distance_to(_predator_home) < 22.0 and _predator_hold <= 0.0
	if chase:
		var query := PhysicsRayQueryParameters3D.create(_predator.position, eye, 1)
		chase = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	var target := eye if chase else patrol
	var toward := target - _predator.position
	if toward.length_squared() > 0.0001:
		_predator.rotation.y = atan2(-toward.z, toward.x)
		_predator.position = _predator.position.move_toward(target, (4.3 if chase else 2.0) * delta)
	if chase and _predator_call <= 0.0:
		_predator_call = 5.0
		diver.sound_cue.emit("predator")
		diver.status_toast.emit("Cá săn mồi · Núp sau đá hoặc tắt đèn [F].")
	if chase and gap < 0.95:
		_predator_hold = 2.3
		diver.apply_predator_bite(eye - _predator.position)


func repel_predator(away: Vector3) -> void:
	_predator_hold = 8.0
	_predator.position += away.normalized() * 3.2


func deploy_buoy(at: Vector3) -> void:
	buoys.append(at)
	var buoy := _prop_marker("nav_buoy", "Phao %d · Xem bản đồ [M]" % buoys.size(), at, Color("#F1AA68"), Vector3(0.32, 0.65, 0.32))
	buoy.add_to_group("expedition_buoys")


func drop_cache(at: Vector3, items: InventoryContainer) -> void:
	var location := Vector3(at.x, 0.23, at.z) if at.y < 0.0 else at
	var cache := _prop_marker("recovery", "[E] Lấy lại túi đồ trôi", location, Color("#E4A874"), Vector3(0.62, 0.46, 0.52))
	cache.set_meta("storage", items)
	caches.append(cache)


func save_state() -> Dictionary:
	var chart_cells: Array = []
	for cell: Vector2i in explored:
		chart_cells.append([cell.x, cell.y])
	var points: Array = []
	for point in buoys:
		points.append(_pack(point))
	var bags: Array = []
	for cache in caches:
		var contents := cache.get_meta("storage") as InventoryContainer
		if not contents.is_empty_all():
			bags.append({"at": _pack(cache.position), "items": contents.to_array()})
	var nodes := {}
	for id: String in deposits:
		var node := deposits[id] as HarvestNode
		if node.health != node.max_health:
			nodes[id] = [node.health, maxf(0.0, node._rest)]
	return {"clock": clock, "charts": charts.duplicate(), "explored": chart_cells, "buoys": points, "caches": bags, "nodes": nodes,
		"thermal_open": thermal_hatch.is_cut, "return_open": return_hatch.is_cut, "cargo": cargo.to_array(),
		"raft_position": _pack(world._dock_raft.position), "raft_yaw": world._dock_raft.rotation.y, "piloting": piloting}


func load_state(state: Dictionary, has_raft: bool) -> void:
	reset()
	clock = float(state.get("clock", clock))
	charts = (state.get("charts", {}) as Dictionary).duplicate()
	for cell in state.get("explored", []):
		explored[Vector2i(int(cell[0]), int(cell[1]))] = true
	for point in state.get("buoys", []):
		deploy_buoy(_unpack(point))
	for entry in state.get("caches", []):
		var box := InventoryContainer.new(GameConfig.BAG_SLOT_COUNT, 9999.0, true)
		box.from_array(entry["items"])
		drop_cache(_unpack(entry["at"]), box)
	for id in state.get("nodes", {}):
		if deposits.has(id):
			var node := deposits[id] as HarvestNode
			node.set_health(int(state["nodes"][id][0]))
			node._rest = float(state["nodes"][id][1])
	thermal_hatch.set_cut_open(bool(state.get("thermal_open", false)))
	return_hatch.set_cut_open(bool(state.get("return_open", false)))
	cargo.from_array(state.get("cargo", []))
	set_raft(has_raft)
	if has_raft:
		world._dock_raft.position = _unpack(state.get("raft_position", _pack(DOCK)))
		world._dock_raft.rotation = Vector3(0.0, float(state.get("raft_yaw", deg_to_rad(-56.0))), 0.0)
		piloting = bool(state.get("piloting", false))


static func _pack(at: Vector3) -> Array:
	return [at.x, at.y, at.z]


static func _unpack(at: Array) -> Vector3:
	return Vector3(float(at[0]), float(at[1]), float(at[2]))
