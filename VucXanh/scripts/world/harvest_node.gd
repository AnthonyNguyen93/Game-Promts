class_name HarvestNode
extends StaticBody3D

var uid: String
var display_name: String
var tool: String
var tier: int
var health: int
var max_health: int
var yield_items: Dictionary
var tint: Color
var _model: Node3D
var _shape: CollisionShape3D
var _rest := 0.0

func setup(id: String, label: String, kind: String, level: int, points: int, loot: Dictionary, color: Color) -> void:
	uid = id
	display_name = label
	tool = kind
	tier = level
	max_health = points
	health = points
	yield_items = loot
	tint = color
	collision_layer = 8
	collision_mask = 0
	_model = Node3D.new()
	add_child(_model)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	var size := Vector3(1.3, 1.0, 1.1)
	match tool:
		"axe":
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = 0.26
			log_mesh.bottom_radius = 0.38
			log_mesh.height = 1.65
			_mesh(log_mesh, material, Vector3.UP * 0.38, Vector3(0.1, 0.4, PI * 0.45))
			var pale := material.duplicate() as StandardMaterial3D
			pale.albedo_color = tint.lightened(0.24)
			for i in 4:
				var splinter := BoxMesh.new()
				splinter.size = Vector3(0.08, 0.1, 0.78)
				_mesh(splinter, pale, Vector3(-0.50 + i * 0.26, 0.38 + i * 0.045, 0.17), Vector3(0.3, i * 0.9, 0.0))
			size = Vector3(1.75, 1.1, 1.05)
		"pick":
			var rock := SphereMesh.new()
			rock.radial_segments = 7
			rock.rings = 3
			rock.radius = 0.60
			rock.height = 0.85
			_mesh(rock, material, Vector3.UP * 0.40, Vector3(0.0, 0.2, 0.0))
			var vein := material.duplicate() as StandardMaterial3D
			vein.albedo_color = tint.lightened(0.45)
			vein.emission_enabled = tier == 2
			vein.emission = tint
			for i in 3:
				var shard := BoxMesh.new()
				shard.size = Vector3(0.14, 0.09, 0.34)
				_mesh(shard, vein, Vector3(-0.26 + 0.23 * i, 0.66 - 0.025 * i, 0.24), Vector3(0.3, 0.5, -0.5))
		_:
			for i in 5:
				var stalk := CylinderMesh.new()
				stalk.top_radius = 0.072
				stalk.bottom_radius = 0.14
				stalk.height = 0.55 + i * 0.12
				_mesh(stalk, material, Vector3(-0.4 + i * 0.19, stalk.height * 0.45, cos(i) * 0.22), Vector3(0.22, 0.0, (i - 2) * 0.18))
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	_shape.position.y = size.y * 0.48
	add_child(_shape)


func _mesh(mesh: Mesh, material: Material, at: Vector3, angles: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation = angles
	_model.add_child(part)
	return part


func required_tool() -> String:
	match tool:
		"axe": return "Rìu sắt [7]" if tier == 2 else "Rìu [7]"
		"pick": return "Cuốc hợp kim [8]" if tier == 2 else "Cuốc [8]"
		_: return "Dao lặn [0]"


func strike(power: int, bag: InventoryContainer, impact: Vector3) -> Dictionary:
	if health <= 0 or power <= 0:
		return {"ok": false, "reason": "Cần %s." % required_tool()}
	if health <= power:
		var trial := bag.copy()
		for item_id: String in yield_items:
			var result := trial.add_item(item_id, yield_items[item_id])
			if not result["ok"]:
				return result
		bag.from_array(trial.to_array())
	set_health(maxi(0, health - power))
	impact_chips(impact)
	if health == 0:
		_rest = 180.0 if tier == 1 else 420.0
	return {"ok": true, "done": health == 0}


func impact_chips(impact: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint.lightened(0.28)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.05, 0.06)
	for i in 6:
		var chip := MeshInstance3D.new()
		chip.mesh = mesh
		chip.material_override = material
		get_parent().add_child(chip)
		chip.global_position = impact
		var angle := float(i) * TAU / 6.0
		var tween := chip.create_tween().set_parallel()
		tween.tween_property(chip, "global_position", impact + Vector3(cos(angle) * 0.44, 0.28 - float(i) * 0.06, sin(angle) * 0.44), 0.32)
		tween.tween_property(chip, "scale", Vector3.ZERO, 0.32)
		tween.chain().tween_callback(chip.queue_free)


func set_health(points: int) -> void:
	health = clampi(points, 0, max_health)
	visible = health > 0
	collision_layer = 8 if visible else 0
	if health == 0:
		_rest = 180.0 if tier == 1 else 420.0
	var progress := float(health) / float(max_health)
	_model.scale = Vector3.ONE * lerpf(0.72, 1.0, progress)


func step(delta: float) -> void:
	if health != 0:
		return
	_rest -= delta
	if _rest <= 0.0:
		set_health(max_health)
