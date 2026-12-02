class_name PickupItem
extends StaticBody3D

## World interactable pickup or landmark fixture (Freshwater Spring, Signal Tower, Rescue Boat crates, resources).
## Uses collision_layer = 8 (raycast-only) for small items, or 1 | 8 for solid landmarks like Signal Tower.

var interact_kind: String = "item" # "item" | "spring" | "signal_tower"
var item_id: String = "driftwood"
var qty: int = 1
var uid: String = ""
var display_name: String = ""
var renewable_respawn_s: float = -1.0
var _respawn_timer: float = 0.0
var _available: bool = true
var tower_repaired: bool = false
var _beacon_mat: ShaderMaterial


func configure_pickup(p_uid: String, p_item_id: String, p_qty: int = 1, p_respawn_s: float = -1.0) -> void:
	interact_kind = "item"
	uid = p_uid
	item_id = p_item_id
	qty = p_qty
	renewable_respawn_s = p_respawn_s
	display_name = String(GameConfig.ITEMS.get(item_id, {}).get("name", item_id))
	collision_layer = 8
	collision_mask = 0
	_build_item_visual()


func configure_spring() -> void:
	interact_kind = "spring"
	uid = "freshwater_spring"
	display_name = "Suối nước ngọt"
	collision_layer = 1 | 8
	collision_mask = 0
	_build_spring_visual()


func configure_signal_tower(p_repaired: bool = false) -> void:
	interact_kind = "signal_tower"
	uid = "signal_tower"
	tower_repaired = p_repaired
	display_name = "Trạm phát tín hiệu"
	collision_layer = 1 | 8
	collision_mask = 0
	_build_tower_visual()


func set_tower_repaired(repaired: bool) -> void:
	tower_repaired = repaired
	if _beacon_mat != null:
		_beacon_mat.set_shader_parameter("emission_color", Color("#76F2D4") if repaired else Color("#E87755"))
		_beacon_mat.set_shader_parameter("emission_strength", 2.0 if repaired else 0.35)


func is_available() -> bool:
	return _available


func mark_collected() -> void:
	_available = false
	visible = false
	collision_layer = 0
	if renewable_respawn_s > 0.0:
		_respawn_timer = renewable_respawn_s


func step_simulation(dt: float) -> void:
	if _available or renewable_respawn_s <= 0.0:
		return
	_respawn_timer -= dt
	if _respawn_timer <= 0.0:
		_available = true
		visible = true
		collision_layer = 8


func get_prompt_text() -> String:
	match interact_kind:
		"spring":
			return "[E] Uống nước suối mát"
		"signal_tower":
			if tower_repaired:
				return "Trạm phát tín hiệu đang hoạt động"
			return "[E] Gắn Lõi tín hiệu & Sửa trạm"
		_:
			return "[E] Nhặt %s%s" % [display_name, (" x%d" % qty) if qty > 1 else ""]


func _build_item_visual() -> void:
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.42
	col.shape = sph
	add_child(col)

	var mi := MeshInstance3D.new()
	var mat := load("res://assets/materials/mat_wood_warm.tres")
	match item_id:
		"driftwood":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.08
			cm.bottom_radius = 0.11
			cm.height = 0.85
			mi.mesh = cm
			mi.rotation_degrees = Vector3(0.0, 25.0, 90.0)
		"stone":
			mi.mesh = load("res://assets/models/boulder_a.tres")
			mi.scale = Vector3(0.28, 0.25, 0.26)
			mat = load("res://assets/materials/mat_coastal_stone.tres")
		"plant_fiber":
			mi.mesh = load("res://assets/models/leaf_cluster.tres")
			mi.scale = Vector3(0.32, 0.28, 0.32)
			mat = load("res://assets/materials/mat_foliage_bright.tres")
		"coconut":
			var s := SphereMesh.new()
			s.radius = 0.19
			s.height = 0.36
			mi.mesh = s
			mat = load("res://assets/materials/mat_foliage_green.tres")
		"raw_fish":
			mi.mesh = load("res://assets/models/fish.tres")
			mi.scale = Vector3(1.15, 1.15, 1.15)
			mat = load("res://assets/materials/mat_fish_silver.tres")
		"copper_scrap":
			var b := BoxMesh.new()
			b.size = Vector3(0.42, 0.18, 0.32)
			mi.mesh = b
			mat = load("res://assets/materials/mat_coral_orange.tres")
		"rubber":
			var t := TorusMesh.new()
			t.inner_radius = 0.12
			t.outer_radius = 0.26
			mi.mesh = t
			mat = load("res://assets/materials/mat_uw_rock_far.tres")
		"quartz_crystal":
			var p := CylinderMesh.new()
			p.top_radius = 0.02
			p.bottom_radius = 0.16
			p.height = 0.48
			mi.mesh = p
			mat = load("res://assets/materials/mat_jelly_glow.tres")
		"coral_sample":
			mi.mesh = load("res://assets/models/coral_fan.tres")
			mi.scale = Vector3(0.42, 0.42, 0.42)
			mat = load("res://assets/materials/mat_coral_orange.tres")
		"cutter_module", "signal_core":
			var c := BoxMesh.new()
			c.size = Vector3(0.46, 0.34, 0.36)
			mi.mesh = c
			mat = load("res://assets/materials/mat_lantern_warm.tres")
	mi.material_override = mat
	add_child(mi)


func _build_spring_visual() -> void:
	var mat_stone := load("res://assets/materials/mat_coastal_stone.tres")
	var mat_pool := load("res://assets/materials/mat_barrel_teal.tres")
	var rock := MeshInstance3D.new()
	rock.mesh = load("res://assets/models/boulder_b.tres")
	rock.scale = Vector3(1.1, 0.65, 1.0)
	rock.material_override = mat_stone
	add_child(rock)
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.92
	cm.bottom_radius = 0.95
	cm.height = 0.14
	pool.mesh = cm
	pool.position = Vector3(0.4, 0.08, 0.2)
	pool.material_override = mat_pool
	add_child(pool)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, 0.9, 1.8)
	col.shape = bs
	col.position = Vector3(0.0, 0.45, 0.0)
	add_child(col)


func _build_tower_visual() -> void:
	var mat_dark := load("res://assets/materials/mat_wood_dark.tres")
	var mat_trim := load("res://assets/materials/mat_wreck_trim.tres")
	var base := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(1.5, 0.34, 1.5)
	base.mesh = bbm
	base.position = Vector3(0.0, 0.17, 0.0)
	base.material_override = mat_trim
	add_child(base)

	var mast := MeshInstance3D.new()
	var mcm := CylinderMesh.new()
	mcm.top_radius = 0.12
	mcm.bottom_radius = 0.20
	mcm.height = 4.2
	mast.mesh = mcm
	mast.position = Vector3(0.0, 2.25, 0.0)
	mast.material_override = mat_dark
	add_child(mast)

	var dish := MeshInstance3D.new()
	var dcm := BoxMesh.new()
	dcm.size = Vector3(1.3, 0.16, 0.36)
	dish.mesh = dcm
	dish.position = Vector3(0.0, 3.8, 0.0)
	dish.material_override = mat_trim
	add_child(dish)

	var sh := load("res://assets/shaders/gouache_surface.gdshader")
	_beacon_mat = ShaderMaterial.new()
	_beacon_mat.shader = sh
	_beacon_mat.set_shader_parameter("lit_color", Color("#FFD888"))
	_beacon_mat.set_shader_parameter("shadow_color", Color("#8F4636"))
	_beacon_mat.set_shader_parameter("grain_tex", load("res://assets/textures/painterly_grain.png"))
	set_tower_repaired(tower_repaired)

	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	orb.mesh = sm
	orb.position = Vector3(0.0, 4.45, 0.0)
	orb.material_override = _beacon_mat
	add_child(orb)

	var col := CollisionShape3D.new()
	var bcol := BoxShape3D.new()
	bcol.size = Vector3(1.5, 4.4, 1.5)
	col.shape = bcol
	col.position = Vector3(0.0, 2.2, 0.0)
	add_child(col)
