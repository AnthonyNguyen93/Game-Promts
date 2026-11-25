class_name InteractableItem
extends StaticBody3D

## World interactable node detected by player RayCast3D (layer 2: Interactables).
## Uses collision_layer = 2 so it never snags player walking/swimming movement.

@export var item_id: String = "driftwood"
@export var display_name: String = "Gỗ trôi"
@export var action_verb: String = "Nhặt"
@export var quantity: int = 1
@export var is_consumable_pickup: bool = true
@export var inspect_note: String = ""

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _is_highlighted: bool = false
var _bob_phase: float = 0.0
var _base_mesh_y: float = 0.0


func configure(
	p_item_id: String,
	p_display_name: String,
	p_color: Color,
	p_shape_kind: String = "box",
	p_action_verb: String = "Nhặt",
	p_quantity: int = 1,
	p_consumable: bool = true,
	p_inspect_note: String = ""
) -> void:
	item_id = p_item_id
	display_name = p_display_name
	action_verb = p_action_verb
	quantity = p_quantity
	is_consumable_pickup = p_consumable
	inspect_note = p_inspect_note

	collision_layer = 2
	collision_mask = 0

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	col.shape = sphere
	add_child(col)

	_mesh = MeshInstance3D.new()
	_mesh.mesh = _build_mesh(p_shape_kind)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = p_color
	_mat.roughness = 0.72
	_mesh.material_override = _mat
	add_child(_mesh)
	_base_mesh_y = _mesh.position.y
	_bob_phase = randf() * TAU


func _build_mesh(kind: String) -> Mesh:
	match kind:
		"coconut":
			var s := SphereMesh.new()
			s.radius = 0.19
			s.height = 0.36
			s.radial_segments = 10
			s.rings = 6
			return s
		"crystal":
			var c := CylinderMesh.new()
			c.top_radius = 0.02
			c.bottom_radius = 0.16
			c.height = 0.46
			c.radial_segments = 6
			return c
		"coral":
			var c2 := CylinderMesh.new()
			c2.top_radius = 0.22
			c2.bottom_radius = 0.11
			c2.height = 0.42
			c2.radial_segments = 7
			return c2
		"wreck_log":
			var b2 := BoxMesh.new()
			b2.size = Vector3(0.45, 0.28, 0.35)
			return b2
		_:
			var b := BoxMesh.new()
			b.size = Vector3(0.54, 0.15, 0.22)
			return b


func set_highlighted(active: bool) -> void:
	if _is_highlighted == active:
		return
	_is_highlighted = active
	if _mat != null:
		if active:
			_mat.emission_enabled = true
			_mat.emission = GameConfig.COLOR_CORAL_ORANGE
			_mat.emission_energy_multiplier = 0.55
		else:
			_mat.emission_enabled = false


func _process(delta: float) -> void:
	if _mesh == null:
		return
	_bob_phase += delta * 2.2
	if is_consumable_pickup:
		_mesh.position.y = _base_mesh_y + sin(_bob_phase) * 0.035
		_mesh.rotation.y += delta * 0.45


func get_prompt_text(distance_m: float) -> String:
	if is_consumable_pickup:
		return "[E] %s %s (%.1f m)" % [action_verb, display_name, distance_m]
	return "[E] %s %s (%.1f m)" % [action_verb, display_name, distance_m]


func interact() -> Dictionary:
	var payload := {
		"item_id": item_id,
		"display_name": display_name,
		"quantity": quantity,
		"consumed": is_consumable_pickup,
		"inspect_note": inspect_note,
	}
	if is_consumable_pickup:
		queue_free()
	return payload
