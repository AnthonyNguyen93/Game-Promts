class_name IslandWorld
extends Node3D

## Builds the P1 starter island, smooth beach shoreline, wooden pier with ramps,
## shallow lagoon, rock archway, sunken rowboat landmark, WaterVolume Area3D,
## and starter interactable items using deterministic seeded placement.

var water_area: Area3D
var _world_env: WorldEnvironment
var _env: Environment
var _sun_light: DirectionalLight3D
var _water_mat: ShaderMaterial
var _bubbles: Array[Dictionary] = []
var _bubble_root: Node3D
var _beacon_light: OmniLight3D


func _ready() -> void:
	_setup_lighting_and_environment()
	_build_terrain_mesh()
	_build_wooden_pier()
	_build_island_landmarks()
	_build_underwater_landmarks()
	_build_water_surface_and_volume()
	_spawn_starter_interactables()
	_build_ambient_bubbles()


func get_terrain_height(x: float, z: float) -> float:
	# Starter island centered at (-18, 0), sloping smoothly down to shoreline around x = -2
	var dx_island := (x + 18.0) / 15.5
	var dz_island := z / 15.0
	var r2_island := dx_island * dx_island + dz_island * dz_island
	var island_h := 4.4 * exp(-r2_island * 1.15)

	# Lagoon & outer reef basin sloping gently east (+X)
	var reef_slope := 0.0
	if x > -2.0:
		var t_lagoon := clampf((x + 2.0) / 30.0, 0.0, 1.0)
		var t_outer := clampf((x - 24.0) / 34.0, 0.0, 1.0)
		reef_slope = -7.2 * smoothstep(0.0, 1.0, t_lagoon) - 7.8 * smoothstep(0.0, 1.0, t_outer)
	else:
		# Shallow water surround behind the island
		var west_t := clampf((-x - 26.0) / 18.0, 0.0, 1.0)
		reef_slope = -4.5 * smoothstep(0.0, 1.0, west_t)

	# Gentle organic undulation (deterministic, smooth so no step snags)
	var ripple := sin(x * 0.16) * cos(z * 0.18) * 0.45 + sin((x + z) * 0.09) * 0.30

	# Flatten pier landing & camp pad slightly for clean footing
	var camp_dist := Vector2(x + 16.0, z).length()
	var camp_flatten := clampf(1.0 - camp_dist / 8.0, 0.0, 1.0)
	var h := island_h + reef_slope + ripple * (1.0 - camp_flatten * 0.75) - 0.55

	# Keep outer seabed gently sloped down underwater instead of forming a visible pool wall
	var edge_x := maxf(0.0, absf(x - 14.0) - 62.0)
	var edge_z := maxf(0.0, absf(z) - 46.0)
	var outer_drop := (edge_x + edge_z) * 0.22
	return h - minf(outer_drop, 6.0)


func get_spawn_position() -> Vector3:
	var x := GameConfig.ISLAND_SPAWN_POS.x
	var z := GameConfig.ISLAND_SPAWN_POS.z
	return Vector3(x, get_terrain_height(x, z) + 0.25, z)


func update_underwater_atmosphere(camera_y: float, depth_meters: float) -> void:
	if _env == null:
		return
	var submerged := camera_y < GameConfig.WATER_SURFACE_Y_METERS
	if submerged:
		var depth_t := clampf(depth_meters / 16.0, 0.0, 1.0)
		var fog_col := GameConfig.COLOR_SHALLOW_TEAL.lerp(GameConfig.COLOR_DEEP_BLUE, depth_t * 0.85)
		_env.fog_enabled = true
		_env.fog_light_color = fog_col
		_env.fog_density = lerpf(0.026, 0.048, depth_t)
		_env.ambient_light_color = fog_col.lightened(0.25)
		_env.ambient_light_energy = lerpf(0.75, 0.42, depth_t)
		if _sun_light != null:
			_sun_light.light_energy = lerpf(0.75, 0.35, depth_t)
	else:
		_env.fog_enabled = true
		_env.fog_light_color = Color("#C4DFE3")
		_env.fog_density = 0.0018
		_env.ambient_light_color = Color("#D8D0BE")
		_env.ambient_light_energy = 0.42
		if _sun_light != null:
			_sun_light.light_energy = 0.92


func _process(delta: float) -> void:
	if _bubble_root == null:
		return
	for b in _bubbles:
		var node: Node3D = b["node"]
		node.position.y += float(b["speed"]) * delta
		node.position.x += sin(Time.get_ticks_msec() * 0.002 + float(b["phase"])) * 0.12 * delta
		if node.position.y >= GameConfig.WATER_SURFACE_Y_METERS - 0.15:
			node.position.y = float(b["origin_y"])
			node.position.x = float(b["origin_x"])


func _setup_lighting_and_environment() -> void:
	_world_env = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#5CA8B6")
	sky_mat.sky_horizon_color = Color("#DCE9E2")
	sky_mat.ground_bottom_color = GameConfig.COLOR_DEEP_BLUE
	sky_mat.ground_horizon_color = GameConfig.COLOR_SHALLOW_TEAL
	sky.sky_material = sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("#E8E2D4")
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_world_env.environment = _env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	_sun_light.light_color = Color("#FFF0D4")
	_sun_light.light_energy = 0.92
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_max_distance = 48.0
	add_child(_sun_light)


func _build_terrain_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var min_x := -52.0
	var max_x := 82.0
	var min_z := -48.0
	var max_z := 48.0
	var step := 2.0
	var cols := int((max_x - min_x) / step)
	var rows := int((max_z - min_z) / step)

	for ix in cols:
		var x0 := min_x + ix * step
		var x1 := x0 + step
		for iz in rows:
			var z0 := min_z + iz * step
			var z1 := z0 + step
			var p00 := Vector3(x0, get_terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, get_terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, get_terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, get_terrain_height(x1, z1), z1)

			_add_tri(st, p00, p10, p11)
			_add_tri(st, p00, p11, p01)

	st.generate_normals()
	var terrain_mesh := st.commit()
	var terrain_inst := MeshInstance3D.new()
	terrain_inst.name = "IslandAndSeabed"
	terrain_inst.mesh = terrain_mesh

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	terrain_inst.material_override = mat
	add_child(terrain_inst)
	terrain_inst.create_trimesh_collision()


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.set_color(_terrain_color_at(v.y))
		st.add_vertex(v)


func _terrain_color_at(y: float) -> Color:
	if y >= 1.45:
		return Color("#5F7E62").lerp(Color("#73906E"), clampf((y - 1.45) / 2.4, 0.0, 1.0))
	if y >= -0.45:
		return Color("#DFCFAF")
	if y >= -6.5:
		var t := clampf((-y - 0.45) / 6.05, 0.0, 1.0)
		return Color("#CCC29F").lerp(Color("#548A84"), t)
	var deep_t := clampf((-y - 6.5) / 10.0, 0.0, 1.0)
	return Color("#548A84").lerp(Color("#1A4352"), deep_t)


func _build_wooden_pier() -> void:
	var pier_root := Node3D.new()
	pier_root.name = "WoodenPier"
	add_child(pier_root)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = GameConfig.COLOR_WOOD_LIGHT
	wood_mat.roughness = 0.85

	var dark_wood_mat := StandardMaterial3D.new()
	dark_wood_mat.albedo_color = Color("#6B4E34")
	dark_wood_mat.roughness = 0.9

	# Main horizontal pier deck (x: -1.5 -> 12.5, width Z: 3.2m, top at y = 0.65m)
	var deck_len := GameConfig.PIER_END_X_METERS - (-1.5)
	_create_solid_box(
		pier_root,
		"PierDeck",
		Vector3((-1.5 + GameConfig.PIER_END_X_METERS) * 0.5, GameConfig.PIER_SURFACE_Y_METERS - 0.12, 0.0),
		Vector3(deck_len, 0.24, 3.2),
		wood_mat
	)

	# Shore-side flush ramp connecting sandy beach (-3.8) to pier deck (-1.45)
	var shore_ramp_y := get_terrain_height(-3.8, 0.0) - 0.04
	_create_sloped_ramp(
		pier_root,
		"PierShoreRamp",
		Vector3(-3.8, shore_ramp_y, 0.0),
		Vector3(-1.45, GameConfig.PIER_SURFACE_Y_METERS - 0.09, 0.0),
		3.0,
		0.18,
		wood_mat
	)

	# Sea-end submerged boarding ramp (x: 12.35 -> 15.4, y: 0.56 -> -0.85) so climbing out NEVER snags
	_create_sloped_ramp(
		pier_root,
		"PierSeaExitRamp",
		Vector3(12.35, GameConfig.PIER_SURFACE_Y_METERS - 0.09, 0.0),
		Vector3(15.4, -0.85, 0.0),
		2.8,
		0.18,
		wood_mat
	)

	# Pier pilings
	for px in [0.0, 4.0, 8.0, 12.0]:
		for pz in [-1.35, 1.35]:
			_create_solid_cylinder(
				pier_root,
				"Piling",
				Vector3(px, -1.5, pz),
				0.14,
				4.4,
				dark_wood_mat
			)

	# Return landmark lantern post at end of pier (visible from underwater!)
	_create_solid_cylinder(pier_root, "LanternPost", Vector3(11.8, 1.65, -1.35), 0.09, 2.3, dark_wood_mat)
	var lantern_bulb := MeshInstance3D.new()
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.22
	bulb_mesh.height = 0.44
	lantern_bulb.mesh = bulb_mesh
	lantern_bulb.position = Vector3(11.8, 2.85, -1.35)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = GameConfig.COLOR_CORAL_ORANGE
	bulb_mat.emission_enabled = true
	bulb_mat.emission = GameConfig.COLOR_CORAL_ORANGE
	bulb_mat.emission_energy_multiplier = 2.0
	lantern_bulb.material_override = bulb_mat
	pier_root.add_child(lantern_bulb)

	_beacon_light = OmniLight3D.new()
	_beacon_light.position = Vector3(11.8, 2.75, -1.35)
	_beacon_light.light_color = Color("#FFB88C")
	_beacon_light.light_energy = 1.6
	_beacon_light.omni_range = 14.0
	pier_root.add_child(_beacon_light)


func _build_island_landmarks() -> void:
	var props := Node3D.new()
	props.name = "IslandProps"
	add_child(props)

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#8D6E52")
	trunk_mat.roughness = 0.9

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = GameConfig.COLOR_SOFT_GREEN
	leaf_mat.roughness = 0.85

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = GameConfig.COLOR_WARM_ROCK
	rock_mat.roughness = 0.92

	# Tropical trees around island
	var tree_coords := [
		Vector2(-24.0, -7.0),
		Vector2(-26.0, 6.0),
		Vector2(-15.0, -9.5),
		Vector2(-13.0, 8.5),
		Vector2(-20.0, 11.0),
	]
	for tc in tree_coords:
		var ty := get_terrain_height(tc.x, tc.y)
		_create_solid_cylinder(props, "PalmTrunk", Vector3(tc.x, ty + 2.0, tc.y), 0.24, 4.2, trunk_mat)
		for offset in [Vector3(0, 4.3, 0), Vector3(0.9, 3.9, 0.3), Vector3(-0.9, 3.8, -0.4), Vector3(0.2, 3.9, -0.9)]:
			var canopy := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 1.35
			sph.height = 1.7
			sph.radial_segments = 8
			sph.rings = 5
			canopy.mesh = sph
			canopy.position = Vector3(tc.x, ty, tc.y) + offset
			canopy.material_override = leaf_mat
			props.add_child(canopy)

	# Starter Camp Windbreak Frame & Campfire Ring (visual anchor on shore)
	var camp_y := get_terrain_height(-16.0, -3.5)
	_create_solid_cylinder(props, "CampPostA", Vector3(-17.2, camp_y + 1.0, -4.5), 0.08, 2.1, trunk_mat)
	_create_solid_cylinder(props, "CampPostB", Vector3(-14.8, camp_y + 1.0, -4.5), 0.08, 2.1, trunk_mat)
	_create_solid_box(props, "CampRoof", Vector3(-16.0, camp_y + 2.0, -4.1), Vector3(2.8, 0.12, 1.8), trunk_mat)

	var ember := MeshInstance3D.new()
	var ember_sph := SphereMesh.new()
	ember_sph.radius = 0.26
	ember_sph.height = 0.22
	ember.mesh = ember_sph
	ember.position = Vector3(-15.5, camp_y + 0.12, -1.8)
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = GameConfig.COLOR_CORAL_ORANGE
	ember_mat.emission_enabled = true
	ember_mat.emission = Color("#E87A42")
	ember_mat.emission_energy_multiplier = 1.5
	ember.material_override = ember_mat
	props.add_child(ember)

	# Warm boulders along shoreline
	for rc in [Vector2(-8.0, -10.0), Vector2(-6.0, 9.0), Vector2(-29.0, -1.0)]:
		var ry := get_terrain_height(rc.x, rc.y)
		_create_solid_rock(props, Vector3(rc.x, ry + 0.4, rc.y), Vector3(1.8, 1.1, 1.5), rock_mat)


func _build_underwater_landmarks() -> void:
	var uw := Node3D.new()
	uw.name = "UnderwaterLandmarks"
	add_child(uw)

	var reef_rock_mat := StandardMaterial3D.new()
	reef_rock_mat.albedo_color = Color("#5C6B6C")
	reef_rock_mat.roughness = 0.9

	var coral_mat := StandardMaterial3D.new()
	coral_mat.albedo_color = GameConfig.COLOR_CORAL_ORANGE
	coral_mat.roughness = 0.75

	var kelp_mat := StandardMaterial3D.new()
	kelp_mat.albedo_color = Color("#4E886D")
	kelp_mat.roughness = 0.8

	# Organic Rock Archway guiding eye from lagoon into outer reef (around x = 26, z = 4)
	var arch_y := get_terrain_height(26.0, 4.0)
	_create_solid_rock(uw, Vector3(26.0, arch_y + 2.0, 0.9), Vector3(2.4, 4.6, 2.1), reef_rock_mat)
	_create_solid_rock(uw, Vector3(26.0, arch_y + 2.0, 7.1), Vector3(2.4, 4.6, 2.1), reef_rock_mat)
	_create_solid_rock(uw, Vector3(25.8, arch_y + 4.4, 2.5), Vector3(2.5, 1.8, 3.6), reef_rock_mat)
	_create_solid_rock(uw, Vector3(26.1, arch_y + 4.8, 4.2), Vector3(2.4, 1.7, 3.4), reef_rock_mat)
	_create_solid_rock(uw, Vector3(25.9, arch_y + 4.3, 5.7), Vector3(2.5, 1.8, 3.4), reef_rock_mat)

	# Reef Coral Clusters & Kelp Columns in shallow lagoon for visual depth clues
	var rng := RandomNumberGenerator.new()
	rng.seed = GameConfig.WORLD_SEED
	for i in 18:
		var cx := rng.randf_range(6.0, 46.0)
		var cz := rng.randf_range(-20.0, 22.0)
		var cy := get_terrain_height(cx, cz)
		if cy > -1.0:
			continue
		if i % 2 == 0:
			_create_solid_cylinder(uw, "CoralCluster", Vector3(cx, cy + 0.45, cz), rng.randf_range(0.35, 0.75), rng.randf_range(0.7, 1.5), coral_mat)
		else:
			_create_solid_cylinder(uw, "KelpStalk", Vector3(cx, cy + 1.4, cz), 0.14, rng.randf_range(2.2, 3.6), kelp_mat)

	# Sunken Rowboat / Small Cargo Hull silhouette in outer reef (curiosity hook from lagoon!)
	var wx := GameConfig.LAGOON_WRECK_POS.x
	var wz := GameConfig.LAGOON_WRECK_POS.z
	var wy := get_terrain_height(wx, wz)
	var wreck_root := Node3D.new()
	wreck_root.name = "SunkenRowboat"
	wreck_root.position = Vector3(wx, wy + 0.8, wz)
	wreck_root.rotation_degrees = Vector3(8.0, -28.0, -14.0)
	uw.add_child(wreck_root)

	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = GameConfig.COLOR_WRECK_HULL
	hull_mat.roughness = 0.88

	_create_solid_box(wreck_root, "HullFloor", Vector3(0, 0, 0), Vector3(6.2, 0.35, 2.6), hull_mat)
	_create_solid_box(wreck_root, "HullSideL", Vector3(0, 0.8, -1.2), Vector3(5.8, 1.4, 0.25), hull_mat)
	_create_solid_box(wreck_root, "HullSideR", Vector3(0, 0.8, 1.2), Vector3(5.8, 1.4, 0.25), hull_mat)
	_create_solid_box(wreck_root, "HullBow", Vector3(-2.9, 0.75, 0), Vector3(0.4, 1.3, 2.3), hull_mat)
	_create_solid_box(wreck_root, "CargoCrate", Vector3(1.2, 0.55, 0.2), Vector3(1.1, 0.8, 1.0), coral_mat)


func _build_water_surface_and_volume() -> void:
	# Distant ocean floor backdrop extending to horizon so water never shows a cut edge
	var horizon_floor := MeshInstance3D.new()
	horizon_floor.name = "OceanHorizonBackdrop"
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(520.0, 520.0)
	horizon_floor.mesh = floor_plane
	horizon_floor.position = Vector3(40.0, -24.0, 0.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = GameConfig.COLOR_DEEP_BLUE
	floor_mat.roughness = 0.95
	horizon_floor.material_override = floor_mat
	add_child(horizon_floor)

	# Translucent double-sided water surface plane at y = 0.0 extending cleanly toward horizon
	var surf := MeshInstance3D.new()
	surf.name = "WaterSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(480.0, 480.0)
	plane.subdivide_width = 36
	plane.subdivide_depth = 36
	surf.mesh = plane
	surf.position = Vector3(40.0, GameConfig.WATER_SURFACE_Y_METERS, 0.0)

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

uniform vec4 shallow_color : source_color = vec4(0.227, 0.620, 0.604, 0.62);
uniform vec4 deep_color : source_color = vec4(0.063, 0.173, 0.227, 0.78);

void vertex() {
	float wave = sin(VERTEX.x * 0.45 + TIME * 1.4) * 0.045 + cos(VERTEX.z * 0.55 + TIME * 1.1) * 0.035;
	VERTEX.y += wave;
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, clamp(fres * 0.85, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.18;
	METALLIC = 0.05;
	ALPHA = mix(shallow_color.a, 0.88, fres * 0.6);
}
"""
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = shader
	surf.material_override = _water_mat
	add_child(surf)

	# Water detection Area3D (layer 4 -> layer_3 "WaterVolume")
	water_area = Area3D.new()
	water_area.name = "WaterVolume"
	water_area.collision_layer = 4
	water_area.collision_mask = 1
	water_area.monitoring = true
	water_area.monitorable = true

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(140.0, 28.0, 100.0)
	col.shape = box
	water_area.position = Vector3(15.0, -14.0, 0.0)
	water_area.add_child(col)
	add_child(water_area)


func _spawn_starter_interactables() -> void:
	var item_root := Node3D.new()
	item_root.name = "StarterInteractables"
	add_child(item_root)

	var spawns := [
		# On Island & Beach
		{"id": "coconut", "pos": Vector2(-21.5, -5.0), "y_off": 0.22, "shape": "coconut"},
		{"id": "coconut", "pos": Vector2(-13.5, 6.2), "y_off": 0.22, "shape": "coconut"},
		{"id": "driftwood", "pos": Vector2(-5.5, -3.8), "y_off": 0.16, "shape": "box"},
		{"id": "driftwood", "pos": Vector2(-4.2, 4.5), "y_off": 0.16, "shape": "box"},
		# Shallow Lagoon (0-8m)
		{"id": "driftwood", "pos": Vector2(10.0, 5.2), "y_off": 0.35, "shape": "box"},
		{"id": "coral_sample", "pos": Vector2(17.5, -4.0), "y_off": 0.32, "shape": "coral"},
		{"id": "copper_scrap", "pos": Vector2(21.0, 3.5), "y_off": 0.28, "shape": "box"},
		{"id": "coral_sample", "pos": Vector2(27.5, 4.2), "y_off": 0.35, "shape": "coral"},
		# Outer Reef / Sunken Rowboat (~9-12m)
		{"id": "copper_scrap", "pos": Vector2(41.5, 8.2), "y_off": 0.35, "shape": "box"},
		{"id": "quartz_crystal", "pos": Vector2(46.2, 11.4), "y_off": 0.36, "shape": "crystal"},
		{"id": "quartz_crystal", "pos": Vector2(44.0, 6.5), "y_off": 0.36, "shape": "crystal"},
	]

	for i in spawns.size():
		var s: Dictionary = spawns[i]
		var spec: Dictionary = GameConfig.STARTER_ITEMS[s["id"]]
		var node := InteractableItem.new()
		node.name = "Item_%s_%d" % [s["id"], i]
		var p2: Vector2 = s["pos"]
		node.position = Vector3(p2.x, get_terrain_height(p2.x, p2.y) + float(s["y_off"]), p2.y)
		node.configure(s["id"], spec["name"], spec["color"], s["shape"], "Nhặt", 1, true)
		item_root.add_child(node)

	# Inspectable log plaque inside the sunken rowboat (non-consumable clue)
	var wx := GameConfig.LAGOON_WRECK_POS.x - 0.8
	var wz := GameConfig.LAGOON_WRECK_POS.z - 0.2
	var plaque := InteractableItem.new()
	plaque.name = "WreckCluePlaque"
	plaque.position = Vector3(wx, get_terrain_height(wx, wz) + 1.25, wz)
	plaque.configure(
		"wreck_clue_01",
		"Hộp nhật ký tàu đắm",
		GameConfig.COLOR_IVORY_WHITE,
		"wreck_log",
		"Khảo sát",
		0,
		false,
		"Ghi chú cũ: Thân tàu hàng bị mắc cạn ngoài rạn sâu — khoang thiết bị đã khóa, cần đèn và máy cắt."
	)
	item_root.add_child(plaque)


func _build_ambient_bubbles() -> void:
	_bubble_root = Node3D.new()
	_bubble_root.name = "AmbientBubbles"
	add_child(_bubble_root)

	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.albedo_color = Color(0.85, 0.96, 1.0, 0.55)
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_mat.roughness = 0.1

	var vents: Array[Vector2] = [
		Vector2(26.0, 4.0),
		Vector2(43.5, 9.5),
	]
	for v in vents:
		var base_y := get_terrain_height(v.x, v.y) + 0.4
		for k in 6:
			var m := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.08 + float(k % 3) * 0.03
			sph.height = sph.radius * 2.0
			sph.radial_segments = 6
			sph.rings = 4
			m.mesh = sph
			m.material_override = bubble_mat
			var ox := v.x + randf_range(-0.6, 0.6)
			var oz := v.y + randf_range(-0.6, 0.6)
			m.position = Vector3(ox, lerpf(base_y, -0.4, float(k) / 6.0), oz)
			_bubble_root.add_child(m)
			_bubbles.append({
				"node": m,
				"origin_x": ox,
				"origin_y": base_y,
				"speed": randf_range(1.1, 1.8),
				"phase": randf() * TAU,
			})


func _create_solid_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	var mesh_inst := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh_inst.mesh = bm
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	body.add_child(col)
	parent.add_child(body)
	return body


func _create_sloped_ramp(
	parent: Node3D,
	node_name: String,
	start_p: Vector3,
	end_p: Vector3,
	width_z: float,
	thickness: float,
	mat: Material
) -> StaticBody3D:
	var delta := end_p - start_p
	var length := delta.length()
	var center := (start_p + end_p) * 0.5
	var angle_z := atan2(delta.y, delta.x)
	var ramp := _create_solid_box(parent, node_name, center, Vector3(length, thickness, width_z), mat)
	ramp.rotation.z = angle_z
	return ramp


func _create_solid_cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	var mesh_inst := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.85
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	mesh_inst.mesh = cm
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = radius
	cs.height = height
	col.shape = cs
	body.add_child(col)
	parent.add_child(body)
	return body


func _create_solid_rock(parent: Node3D, pos: Vector3, scale_v: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	var mesh_inst := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 7
	sph.rings = 4
	mesh_inst.mesh = sph
	mesh_inst.scale = scale_v
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = scale_v * 0.82
	col.shape = bs
	body.add_child(col)
	parent.add_child(body)
	return body
