class_name FirstPersonDiver
extends CharacterBody3D

## Full First-Person Survival & Base-Building Diver Controller:
## - Free mouse look, smooth walk/sprint/stairs & 3D dive/swim
## - Centered hand & tool poses ([1] Empty, [2/F] Torch, [3] Food, [4] Drink, [5] Cutter, [6/B] Build)
## - RayCast3D interaction, modular shelter building (snap/rotate/cancel/dismantle/relocate)
## - Weight-limited bag, chest transfers, campfire/workbench crafting, manual + autosave.

signal state_changed(state: Dictionary)
signal pause_toggled(paused: bool)
signal modal_requested(tab_id: String)
signal status_toast(msg: String)
signal save_requested(is_auto: bool)
signal restart_requested
signal victory_triggered

const WALK_SPEED := 5.5
const SPRINT_SPEED := 8.0
const JUMP_SPEED := 5.2
const GRAVITY := 15.0
const SWIM_SPEED_BASE := 5.6
const FAST_SWIM_BASE := 7.8
const BUILD_REACH_METERS := 6.2
const INTERACT_REACH_METERS := 4.4

var world_ref: IslandReefWorld
var head_pivot: Node3D
var camera: Camera3D
var dive_light: SpotLight3D
var look_ray: RayCast3D
var water_detector: Area3D

var bag: InventoryContainer
var chest: InventoryContainer
var survival: SurvivalModel
var quest: QuestModel
var unlocked_gear: Dictionary = {}
var collected_pickup_uids: Dictionary = {}

var mouse_sensitivity: float = 0.0022
var pitch: float = 0.0
var is_paused: bool = false
var is_modal_open: bool = false
var title_input_locked: bool = false
var is_in_water_body: bool = false
var is_submerged: bool = false

var equipped_slot: int = 0 # 0=empty, 1=torch, 4=cutter, 5=build
var torch_lit: bool = false
var vm_sway: Vector2 = Vector2.ZERO
var vm_bob_phase: float = 0.0
var vm_equip_drop: float = 0.0

# Build mode & relocation state
var build_mode_active: bool = false
var selected_build_id: String = "foundation"
var build_yaw_deg: float = 0.0
var build_preview_pos: Vector3 = Vector3.ZERO
var build_preview_valid: bool = false
var build_preview_reason: String = ""
var _relocate_backup: Dictionary = {} # non-empty when relocating existing piece
var _ghost_mesh: MeshInstance3D
var _ghost_mat: StandardMaterial3D

var current_target: Node = null
var current_prompt: String = ""
var autosave_enabled: bool = true
var _autosave_timer: float = 0.0


func _ready() -> void:
	add_to_group("diver")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.28
	floor_stop_on_slope = true
	safe_margin = 0.015
	max_slides = 6

	bag = InventoryContainer.new(GameConfig.BAG_SLOT_COUNT, GameConfig.MAX_BAG_WEIGHT_KG_BASE, false)
	chest = InventoryContainer.new(GameConfig.CHEST_SLOT_COUNT, 9999.0, true)
	survival = SurvivalModel.new()
	quest = QuestModel.new()

	_ensure_input_actions()
	_build_rig()
	_build_ghost_preview()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _ensure_input_actions() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump_or_up": [KEY_SPACE],
		"dive_down": [KEY_CTRL, KEY_C],
		"interact": [KEY_E],
		"slot_empty": [KEY_1],
		"slot_torch": [KEY_2],
		"slot_food": [KEY_3],
		"slot_drink": [KEY_4],
		"slot_cutter": [KEY_5],
		"slot_build": [KEY_6, KEY_B],
		"toggle_torch": [KEY_F],
		"toggle_bag": [KEY_TAB, KEY_I],
		"build_rotate": [KEY_R],
		"build_dismantle": [KEY_X],
		"build_relocate": [KEY_V],
		"quicksave": [KEY_F5],
		"pause_game": [KEY_ESCAPE],
	}
	for act in bindings.keys():
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		for k in bindings[act]:
			var ev := InputEventKey.new()
			ev.keycode = k
			if not InputMap.action_has_event(act, ev):
				InputMap.action_add_event(act, ev)


func _build_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.52
	col.shape = cap
	col.position = Vector3(0.0, 0.76, 0.0)
	add_child(col)

	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 1.40, 0.0)
	add_child(head_pivot)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 72.0
	camera.near = 0.06
	camera.far = 260.0
	head_pivot.add_child(camera)

	look_ray = RayCast3D.new()
	look_ray.name = "LookRay"
	look_ray.target_position = Vector3(0.0, 0.0, -INTERACT_REACH_METERS)
	look_ray.collision_mask = 1 | 8
	look_ray.collide_with_areas = false
	look_ray.collide_with_bodies = true
	head_pivot.add_child(look_ray)

	dive_light = SpotLight3D.new()
	dive_light.name = "DiveTorchLight"
	dive_light.position = Vector3(0.0, -0.18, -0.32)
	dive_light.look_at_from_position(dive_light.position, Vector3(0.0, -0.02, -12.0), Vector3.UP)
	dive_light.light_color = Color("#FFF4D4")
	dive_light.light_energy = 3.2
	dive_light.spot_range = 26.0
	dive_light.spot_angle = 28.0
	dive_light.spot_attenuation = 0.68
	dive_light.shadow_enabled = false
	dive_light.visible = false
	head_pivot.add_child(dive_light)

	water_detector = Area3D.new()
	water_detector.name = "WaterDetector"
	water_detector.collision_layer = 0
	water_detector.collision_mask = 4
	var wcol := CollisionShape3D.new()
	var wsph := SphereShape3D.new()
	wsph.radius = 0.36
	wcol.shape = wsph
	wcol.position = Vector3(0.0, 0.85, 0.0)
	water_detector.add_child(wcol)
	water_detector.area_entered.connect(func(_a: Area3D): is_in_water_body = true)
	water_detector.area_exited.connect(func(_a: Area3D):
		if water_detector.get_overlapping_areas().is_empty():
			is_in_water_body = false
	)
	add_child(water_detector)


func _build_ghost_preview() -> void:
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.albedo_color = Color(0.28, 0.85, 0.72, 0.48)
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_ghost_mesh = MeshInstance3D.new()
	_ghost_mesh.name = "BuildGhostPreview"
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.24, 2.4)
	_ghost_mesh.mesh = bm
	_ghost_mesh.material_override = _ghost_mat
	_ghost_mesh.visible = false
	_ghost_mesh.top_level = true
	add_child(_ghost_mesh)


func _unhandled_input(event: InputEvent) -> void:
	if title_input_locked:
		return
	if event.is_action_pressed("pause_game"):
		if is_modal_open:
			set_modal_open(false)
			modal_requested.emit("")
		elif build_mode_active:
			cancel_build_mode()
		else:
			set_paused(not is_paused)
		return
	if is_paused:
		return

	if event.is_action_pressed("toggle_bag"):
		set_modal_open(not is_modal_open)
		modal_requested.emit("bag" if is_modal_open else "")
		return

	if is_modal_open:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		rotation.y -= mm.relative.x * mouse_sensitivity
		pitch = clampf(pitch - mm.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
		head_pivot.rotation.x = pitch
		vm_sway.x = clampf(vm_sway.x - mm.relative.x * 0.28, -16.0, 16.0)
		vm_sway.y = clampf(vm_sway.y - mm.relative.y * 0.22, -14.0, 14.0)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if build_mode_active and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var index := GameConfig.BUILD_ORDER.find(selected_build_id)
			var direction := -1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			select_build_piece(GameConfig.BUILD_ORDER[posmod(index + direction, GameConfig.BUILD_ORDER.size())])
			get_viewport().set_input_as_handled()
			return
		elif DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if build_mode_active:
				try_place_selected_building()
			elif equipped_slot == 4 and current_target is LockedHatch:
				try_interact_targeted()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and build_mode_active:
			cancel_build_mode()

	if event.is_action_pressed("slot_empty"):
		select_empty_hand()
	elif event.is_action_pressed("slot_torch"):
		equip_torch(true if equipped_slot != 1 else not torch_lit)
	elif event.is_action_pressed("toggle_torch"):
		toggle_torch()
	elif event.is_action_pressed("slot_food"):
		consume_quick_food()
	elif event.is_action_pressed("slot_drink"):
		consume_quick_drink()
	elif event.is_action_pressed("slot_cutter"):
		select_cutter_tool()
	elif event.is_action_pressed("slot_build"):
		set_build_mode(not build_mode_active)
	elif event.is_action_pressed("interact"):
		try_interact_targeted()
	elif event.is_action_pressed("build_rotate") and build_mode_active:
		rotate_build_preview()
	elif event.is_action_pressed("build_dismantle") and not build_mode_active:
		try_dismantle_targeted()
	elif event.is_action_pressed("build_relocate") and not build_mode_active:
		try_relocate_targeted()
	elif event.is_action_pressed("quicksave"):
		save_requested.emit(false)


func set_paused(paused: bool) -> void:
	is_paused = paused
	_sync_mouse_mode()
	pause_toggled.emit(paused)


func set_modal_open(open_now: bool) -> void:
	is_modal_open = open_now
	if open_now and build_mode_active:
		cancel_build_mode()
	_sync_mouse_mode()


func _sync_mouse_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var free_mouse := is_paused or is_modal_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free_mouse else Input.MOUSE_MODE_CAPTURED


func select_empty_hand() -> void:
	if build_mode_active:
		cancel_build_mode()
	if equipped_slot != 0:
		vm_equip_drop = 1.0
	equipped_slot = 0
	torch_lit = false
	dive_light.visible = false
	_emit_state()


func equip_torch(lit: bool) -> void:
	if build_mode_active:
		cancel_build_mode()
	if equipped_slot != 1:
		vm_equip_drop = 1.0
	equipped_slot = 1
	torch_lit = lit
	dive_light.visible = lit
	_emit_state()


func toggle_torch() -> void:
	if equipped_slot != 1:
		equip_torch(true)
	else:
		equip_torch(not torch_lit)


func select_cutter_tool() -> void:
	if not unlocked_gear.has("dive_cutter"):
		status_toast.emit("Chưa có Máy cắt — ghép tại Bàn chế tạo sau khi tìm Mô-đun cắt!")
		return
	if build_mode_active:
		cancel_build_mode()
	if equipped_slot != 4:
		vm_equip_drop = 1.0
	equipped_slot = 4
	torch_lit = false
	dive_light.visible = false
	_emit_state()


func set_build_mode(active: bool) -> void:
	if not active:
		cancel_build_mode()
		return
	build_mode_active = true
	equipped_slot = 5
	torch_lit = false
	dive_light.visible = false
	vm_equip_drop = 1.0
	_update_ghost_shape()
	_update_build_preview()
	_emit_state()


func select_build_piece(piece_id: String) -> void:
	if not GameConfig.BUILD_PIECES.has(piece_id):
		return
	selected_build_id = piece_id
	if not build_mode_active:
		set_build_mode(true)
	else:
		_update_ghost_shape()
		_update_build_preview()
		_emit_state()


func rotate_build_preview() -> void:
	build_yaw_deg = fposmod(build_yaw_deg + 90.0, 360.0)
	_update_build_preview()
	_emit_state()


func cancel_build_mode() -> void:
	# If cancelling during a relocation, restore original piece intact!
	if not _relocate_backup.is_empty() and world_ref != null:
		world_ref.spawn_placed_piece(
			String(_relocate_backup["piece_id"]),
			_relocate_backup["pos"],
			float(_relocate_backup["yaw"]),
			String(_relocate_backup["uid"]),
			int(_relocate_backup["water_stored"]),
			float(_relocate_backup["water_prog"])
		)
		_relocate_backup.clear()
		status_toast.emit("Đã hủy di dời — giữ nguyên vị trí cũ.")
	build_mode_active = false
	if _ghost_mesh != null:
		_ghost_mesh.visible = false
	if equipped_slot == 5:
		equipped_slot = 0
	_emit_state()


func _update_ghost_shape() -> void:
	if _ghost_mesh == null:
		return
	var bm := BoxMesh.new()
	match selected_build_id:
		"foundation":
			bm.size = Vector3(2.4, 0.72, 2.4)
		"floor", "roof":
			bm.size = Vector3(2.4, 0.16, 2.4)
		"wall", "doorway":
			bm.size = Vector3(2.4, 2.2, 0.24)
		"stairs":
			bm.size = Vector3(1.62, 0.72, 2.4)
		_:
			bm.size = Vector3(1.1, 0.9, 1.0)
	_ghost_mesh.mesh = bm


func _update_build_preview() -> void:
	if not build_mode_active or world_ref == null or _ghost_mesh == null:
		if _ghost_mesh != null:
			_ghost_mesh.visible = false
		return
	var cam_fwd := -camera.global_basis.z
	var aim_pt := camera.global_position + cam_fwd * 4.4
	if look_ray != null and look_ray.is_colliding():
		aim_pt = look_ray.get_collision_point()
	elif aim_pt.y < 0.0:
		aim_pt.y = world_ref.get_terrain_height(aim_pt.x, aim_pt.z)

	build_preview_pos = world_ref.compute_build_snap(selected_build_id, aim_pt, build_yaw_deg)
	var vcheck := world_ref.validate_build_placement(selected_build_id, build_preview_pos, build_yaw_deg, global_position)
	build_preview_valid = bool(vcheck["ok"])
	build_preview_reason = String(vcheck["reason"])

	if build_preview_valid and _relocate_backup.is_empty():
		var cost: Dictionary = GameConfig.BUILD_PIECES[selected_build_id]["cost"]
		for k in cost.keys():
			var have := InventoryContainer.count_combined(String(k), bag, chest)
			var need := int(cost[k])
			if have < need:
				build_preview_valid = false
				build_preview_reason = "Thiếu %s (%d/%d)" % [String(GameConfig.ITEMS[k]["name"]), have, need]
				break

	var y_off := 0.0
	if selected_build_id == "foundation":
		y_off = 0.36
	elif selected_build_id in ["wall", "doorway"]:
		y_off = 1.10
	elif selected_build_id == "stairs":
		y_off = 0.36
	elif selected_build_id in ["chest", "campfire", "workbench", "water_collector", "air_pump"]:
		y_off = 0.45

	_ghost_mesh.position = build_preview_pos + Vector3(0.0, y_off, 0.0)
	_ghost_mesh.rotation_degrees = Vector3(0.0, build_yaw_deg, 0.0)
	_ghost_mesh.visible = true
	_ghost_mat.albedo_color = Color(0.28, 0.85, 0.72, 0.50) if build_preview_valid else Color(0.92, 0.36, 0.34, 0.55)


func try_place_selected_building() -> Dictionary:
	if not build_mode_active or world_ref == null:
		return {"ok": false, "reason": "Không ở chế độ xây."}
	_update_build_preview()
	if not build_preview_valid:
		status_toast.emit(build_preview_reason)
		return {"ok": false, "reason": build_preview_reason}

	# Atomic cost check & deduction ONLY if this is a fresh build (NOT relocation!)
	var is_relocating := not _relocate_backup.is_empty()
	var uid := ""
	var w_stored := 0
	var w_prog := 0.0
	if is_relocating:
		uid = String(_relocate_backup["uid"])
		w_stored = int(_relocate_backup["water_stored"])
		w_prog = float(_relocate_backup["water_prog"])
	else:
		var cost: Dictionary = GameConfig.BUILD_PIECES[selected_build_id]["cost"]
		if not InventoryContainer.consume_combined(cost, bag, chest):
			status_toast.emit("Không đủ nguyên liệu!")
			return {"ok": false, "reason": "Không đủ nguyên liệu!"}

	var placed := world_ref.spawn_placed_piece(selected_build_id, build_preview_pos, build_yaw_deg, uid, w_stored, w_prog)
	_relocate_backup.clear()
	if is_relocating:
		build_mode_active = false
		_ghost_mesh.visible = false
		equipped_slot = 0
		status_toast.emit("Đã dời %s tới vị trí mới." % String(GameConfig.BUILD_PIECES[placed.piece_id]["name"]))
	else:
		status_toast.emit("Đã dựng %s." % String(GameConfig.BUILD_PIECES[placed.piece_id]["name"]))
	_emit_state()
	return {"ok": true, "piece": placed}


func try_dismantle_targeted() -> Dictionary:
	_update_look_ray()
	if not (current_target is PlacedPiece) or world_ref == null:
		return {"ok": false, "reason": "Hãy nhìn vào mảnh nhà hoặc trạm cần tháo."}
	var p := current_target as PlacedPiece
	if p.piece_id == "chest" and not chest.is_empty_all():
		var chest_count := 0
		for op in world_ref.placed_pieces:
			if is_instance_valid(op) and op.piece_id == "chest":
				chest_count += 1
		if chest_count <= 1:
			status_toast.emit("Rương vẫn còn đồ — hãy lấy bớt đồ hoặc đặt Rương mới trước!")
			return {"ok": false, "reason": "Rương còn đồ."}

	var cost: Dictionary = GameConfig.BUILD_PIECES[p.piece_id]["cost"]
	# Verify bag or chest can absorb 100% refund cleanly (zero item loss!)
	for k in cost.keys():
		var item_id := String(k)
		var q := int(cost[k])
		var can_bag := bag.can_add_item(item_id, q)
		if not bool(can_bag["ok"]):
			# Put overflow in chest ONLY if another chest remains after dismantle
			var allow_chest := (p.piece_id != "chest") or not chest.is_empty_all()
			if not allow_chest or not bool(chest.can_add_item(item_id, q)["ok"]):
				status_toast.emit("Túi đầy/quá nặng — hãy dọn túi trước khi tháo %s!" % String(GameConfig.BUILD_PIECES[p.piece_id]["name"]))
				return {"ok": false, "reason": "Túi đầy."}

	var pname := String(GameConfig.BUILD_PIECES[p.piece_id]["name"])
	world_ref.remove_placed_piece(p)
	for k in cost.keys():
		var item_id := String(k)
		var q := int(cost[k])
		if bool(bag.can_add_item(item_id, q)["ok"]):
			bag.add_item(item_id, q)
		else:
			chest.add_item(item_id, q)
	status_toast.emit("Đã tháo %s và hoàn lại nguyên liệu." % pname)
	_emit_state()
	return {"ok": true}


func try_relocate_targeted() -> Dictionary:
	_update_look_ray()
	if not (current_target is PlacedPiece) or world_ref == null:
		return {"ok": false, "reason": "Hãy nhìn vào mảnh nhà hoặc trạm cần di dời."}
	var p := current_target as PlacedPiece
	_relocate_backup = {
		"piece_id": p.piece_id,
		"pos": p.global_position,
		"yaw": p.grid_yaw_deg,
		"uid": p.uid,
		"water_stored": p.water_stored,
		"water_prog": p.water_progress,
	}
	selected_build_id = p.piece_id
	build_yaw_deg = p.grid_yaw_deg
	world_ref.remove_placed_piece(p)
	set_build_mode(true)
	status_toast.emit("Đang di dời %s — [Click] đặt mới, [Chuột phải] hủy." % String(GameConfig.BUILD_PIECES[selected_build_id]["name"]))
	return {"ok": true}


func try_interact_targeted() -> bool:
	_update_look_ray()
	if current_target == null:
		return false

	if current_target is PickupItem:
		var item := current_target as PickupItem
		if item.interact_kind == "spring":
			survival.thirst = minf(GameConfig.MAX_THIRST, survival.thirst + 45.0)
			status_toast.emit("Đã uống nước suối mát (+45% Nước).")
			_emit_state()
			return true
		elif item.interact_kind == "signal_tower":
			if item.tower_repaired:
				status_toast.emit("Trạm phát tín hiệu đang phát sóng ổn định!")
				return true
			if InventoryContainer.count_combined("signal_core", bag, chest) <= 0:
				status_toast.emit("Cần Lõi tín hiệu từ Tàu hàng đắm để sửa trạm!")
				return false
			InventoryContainer.consume_combined({"signal_core": 1}, bag, chest)
			item.set_tower_repaired(true)
			quest.signal_repaired = true
			status_toast.emit("Đã khôi phục Trạm phát tín hiệu! Chúc mừng bạn hoàn thành tuyến chính!")
			victory_triggered.emit()
			_emit_state()
			return true
		else:
			if not item.is_available():
				return false
			var res := bag.add_item(item.item_id, item.qty)
			if not bool(res["ok"]):
				status_toast.emit(String(res["reason"]))
				return false
			item.mark_collected()
			if item.renewable_respawn_s <= 0.0:
				collected_pickup_uids[item.uid] = true
			status_toast.emit("Đã nhặt +%d %s." % [item.qty, item.display_name])
			_emit_state()
			return true

	if current_target is LockedHatch:
		var hatch := current_target as LockedHatch
		if hatch.is_cut:
			return false
		if not unlocked_gear.has("dive_cutter"):
			status_toast.emit("Cửa khoang bị khóa — cần ghép Máy cắt tại Bàn chế tạo!")
			return false
		if equipped_slot != 4:
			select_cutter_tool()
		hatch.set_cut_open(true)
		quest.wreck_hatch_cut = true
		status_toast.emit("Đã cắt mở cửa khoang Tàu đắm! Hãy bơi vào lấy Lõi tín hiệu.")
		_emit_state()
		return true

	if current_target is PlacedPiece:
		var p := current_target as PlacedPiece
		match p.piece_id:
			"chest":
				set_modal_open(true)
				modal_requested.emit("chest")
				return true
			"campfire":
				set_modal_open(true)
				modal_requested.emit("campfire")
				return true
			"workbench":
				set_modal_open(true)
				modal_requested.emit("workbench")
				return true
			"water_collector":
				if not p.take_water_bottle():
					status_toast.emit("Bồn đang hứng nước — quay lại sau ít phút.")
					return false
				var add_res := bag.add_item("clean_water", 1)
				if not bool(add_res["ok"]):
					p.water_stored += 1
					status_toast.emit(String(add_res["reason"]))
					return false
				status_toast.emit("Đã lấy +1 Nước sạch từ Bồn hứng nước.")
				_emit_state()
				return true
			"air_pump":
				survival.refill_air_tank()
				status_toast.emit("Đã bơm đầy bình khí O₂ (%ds)!" % roundi(survival.max_tank_air_seconds))
				_emit_state()
				return true
	return false


func consume_quick_food() -> Dictionary:
	for fid in ["cooked_fish", "coconut"]:
		for i in bag.slots.size():
			if not bag.slots[i].is_empty() and String(bag.slots[i]["item_id"]) == fid:
				return use_bag_slot(i)
	status_toast.emit("Không còn thức ăn trong túi (hãy nướng Cá ở Bếp lửa hoặc hái Dừa).")
	return {"ok": false}


func consume_quick_drink() -> Dictionary:
	for wid in ["clean_water", "coconut"]:
		for i in bag.slots.size():
			if not bag.slots[i].is_empty() and String(bag.slots[i]["item_id"]) == wid:
				return use_bag_slot(i)
	status_toast.emit("Hết nước uống! Tìm Suối nước ngọt phía Tây Bắc đảo hoặc Dừa/Bồn hứng nước.")
	return {"ok": false}


func use_bag_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= bag.slots.size() or bag.slots[slot_idx].is_empty():
		return {"ok": false, "reason": "Ô trống."}
	var iid := String(bag.slots[slot_idx]["item_id"])
	var spec: Dictionary = GameConfig.ITEMS.get(iid, {})
	var h_gain := float(spec.get("hunger", 0.0))
	var t_gain := float(spec.get("thirst", 0.0))
	if h_gain <= 0.0 and t_gain <= 0.0:
		return {"ok": false, "reason": "Món này không ăn/uống trực tiếp được."}
	if (h_gain <= 0.0 or survival.hunger >= GameConfig.MAX_HUNGER) and (t_gain <= 0.0 or survival.thirst >= GameConfig.MAX_THIRST):
		return {"ok": false, "reason": "Chưa cần dùng món này."}
	bag.remove_at(slot_idx, 1)
	if h_gain > 0.0:
		survival.hunger = minf(GameConfig.MAX_HUNGER, survival.hunger + h_gain)
	if t_gain > 0.0:
		survival.thirst = minf(GameConfig.MAX_THIRST, survival.thirst + t_gain)
	status_toast.emit("Đã dùng %s." % String(spec["name"]))
	_emit_state()
	return {"ok": true}


func craft_recipe(recipe_id: String) -> Dictionary:
	if not GameConfig.RECIPES.has(recipe_id):
		return {"ok": false, "reason": "Công thức không tồn tại."}
	var rec: Dictionary = GameConfig.RECIPES[recipe_id]
	if not has_station(rec["station"]):
		return {"ok": false, "reason": "Cần dựng %s trước." % GameConfig.BUILD_PIECES[rec["station"]]["name"]}
	if String(rec["kind"]) == "gear":
		var gid := String(rec["gear_id"])
		if unlocked_gear.has(gid):
			return {"ok": false, "reason": "Đã sở hữu trang bị này."}
	else:
		var out_id := String(rec["out_id"])
		var out_q := int(rec["out_qty"])
		if not bool(bag.can_add_item(out_id, out_q)["ok"]):
			return {"ok": false, "reason": String(bag.can_add_item(out_id, out_q)["reason"])}

	var ing: Dictionary = rec["ingredients"]
	for k in ing.keys():
		if InventoryContainer.count_combined(String(k), bag, chest) < int(ing[k]):
			return {"ok": false, "reason": "Thiếu nguyên liệu!"}

	InventoryContainer.consume_combined(ing, bag, chest)
	if String(rec["kind"]) == "gear":
		var gid := String(rec["gear_id"])
		unlocked_gear[gid] = true
		_apply_gear_upgrades(gid == "tank_o2_mk2")
	else:
		bag.add_item(String(rec["out_id"]), int(rec["out_qty"]))
	status_toast.emit("Đã chế tạo %s!" % String(rec["name"]))
	_emit_state()
	return {"ok": true}


func has_station(station_id: String) -> bool:
	if world_ref == null:
		return false
	for piece in world_ref.placed_pieces:
		if is_instance_valid(piece) and piece.piece_id == station_id:
			return true
	return false


func _apply_gear_upgrades(new_tank: bool = false) -> void:
	bag.max_weight_kg = GameConfig.MAX_BAG_WEIGHT_KG_UPGRADED if unlocked_gear.has("cargo_pack") else GameConfig.MAX_BAG_WEIGHT_KG_BASE
	var tank_capacity := GameConfig.TANK_AIR_MK2_SECONDS if unlocked_gear.has("tank_o2_mk2") else GameConfig.TANK_AIR_BASE_SECONDS
	survival.set_tank_capacity(tank_capacity, new_tank)
	if dive_light != null:
		dive_light.light_energy = 4.5 if unlocked_gear.has("dive_torch_mk2") else 3.2
		dive_light.spot_range = 36.0 if unlocked_gear.has("dive_torch_mk2") else 26.0


func _physics_process(delta: float) -> void:
	if is_paused or is_modal_open:
		return

	if not is_modal_open:
		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var fast := Input.is_action_pressed("sprint")
		var in_water := is_in_water_body or global_position.y < (GameConfig.WATER_SURFACE_Y - 0.25)
		if in_water:
			_process_swim(delta, input_vec, fast)
		else:
			_process_walk(delta, input_vec, fast)
		move_and_slide()
		var speed_horiz := Vector2(velocity.x, velocity.z).length()
		if speed_horiz > 0.35:
			vm_bob_phase += delta * (6.2 if not in_water else 4.2)

	var eye_y := head_pivot.global_position.y
	is_submerged = eye_y < (GameConfig.WATER_SURFACE_Y - 0.04)
	var depth_m := maxf(0.0, GameConfig.WATER_SURFACE_Y - eye_y) if is_submerged else 0.0
	var drink_n := bag.count_item("clean_water") + bag.count_item("coconut")
	survival.step(delta, is_submerged, depth_m, drink_n)
	if survival.health <= 0.0:
		_respawn_at_beach()

	if world_ref != null:
		world_ref.step_world_simulation(delta)

	_update_look_ray()
	if build_mode_active:
		_update_build_preview()

	vm_sway = vm_sway.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	vm_equip_drop = lerpf(vm_equip_drop, 0.0, clampf(delta * 10.0, 0.0, 1.0))

	if autosave_enabled and DisplayServer.get_name() != "headless":
		_autosave_timer += delta
		if _autosave_timer >= GameConfig.AUTOSAVE_INTERVAL_SECONDS:
			_autosave_timer = 0.0
			save_requested.emit(true)

	_emit_state()


func _process_walk(delta: float, input_vec: Vector2, fast: bool) -> void:
	var spd := SPRINT_SPEED if fast else WALK_SPEED
	var wish_dir := (global_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	velocity.x = lerpf(velocity.x, wish_dir.x * spd, clampf(delta * 12.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, wish_dir.z * spd, clampf(delta * 12.0, 0.0, 1.0))
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump_or_up"):
		velocity.y = JUMP_SPEED


func _process_swim(delta: float, input_vec: Vector2, fast: bool) -> void:
	var swim_s := (SWIM_SPEED_BASE * 1.28) if unlocked_gear.has("dive_fins") else SWIM_SPEED_BASE
	var fast_s := (FAST_SWIM_BASE * 1.22) if unlocked_gear.has("dive_fins") else FAST_SWIM_BASE
	var spd := fast_s if fast else swim_s
	var cam_basis := camera.global_basis
	var wish := (-cam_basis.z * (-input_vec.y) + cam_basis.x * input_vec.x)
	if Input.is_action_pressed("jump_or_up"):
		wish.y += 0.85
	if Input.is_action_pressed("dive_down"):
		wish.y -= 0.85
	if wish.length_squared() > 0.001:
		wish = wish.normalized()
	velocity = velocity.lerp(wish * spd, clampf(delta * 6.5, 0.0, 1.0))
	if global_position.y > GameConfig.WATER_SURFACE_Y - 0.65 and velocity.y > 0.0 and not Input.is_action_pressed("jump_or_up"):
		velocity.y *= 0.4


func _update_look_ray() -> void:
	current_target = null
	current_prompt = ""
	if look_ray == null or build_mode_active:
		return
	look_ray.force_raycast_update()
	if not look_ray.is_colliding():
		return
	var col := look_ray.get_collider()
	if col is PickupItem:
		current_target = col
		current_prompt = (col as PickupItem).get_prompt_text()
	elif col is PlacedPiece:
		current_target = col
		current_prompt = (col as PlacedPiece).get_prompt_text()
	elif col is LockedHatch:
		current_target = col
		current_prompt = (col as LockedHatch).get_prompt_text(unlocked_gear.has("dive_cutter"), equipped_slot == 4)


func _respawn_at_beach() -> void:
	if world_ref != null:
		global_transform = world_ref.get_spawn_transform()
	velocity = Vector3.ZERO
	survival.health = 70.0
	survival.hunger = maxf(survival.hunger, 45.0)
	survival.thirst = maxf(survival.thirst, 45.0)
	survival.breath_hold_seconds = GameConfig.BREATH_HOLD_MAX_SECONDS
	status_toast.emit("Bạn đã dạt về bãi cát an toàn! Hãy nghỉ ngơi và nạp thêm khí/nước.")


func get_hud_state() -> Dictionary:
	var fwd := -global_basis.z
	var yaw_deg := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var placed_list: Array = world_ref.placed_pieces if world_ref != null else []
	var obj := quest.compute_objective(placed_list, bag, chest, unlocked_gear)
	var objective_offset := Vector2.ZERO
	if obj["id"] == "salvage_rescue_boat":
		var to_boat := GameConfig.RESCUE_BOAT_POS - global_position
		objective_offset = Vector2(to_boat.x, to_boat.z)
	return {
		"equipped_slot": equipped_slot,
		"torch_lit": torch_lit,
		"submerged": survival.submerged,
		"depth_m": survival.depth_meters,
		"o2_seconds": survival.get_total_o2_seconds(),
		"max_o2_seconds": survival.get_max_total_o2_seconds(),
		"tank_seconds": survival.tank_air_seconds,
		"max_tank_seconds": survival.max_tank_air_seconds,
		"has_air_pump": survival.tank_air_seconds <= 22.0 and has_station("air_pump"),
		"health_pct": survival.health,
		"hunger_pct": survival.hunger,
		"thirst_pct": survival.thirst,
		"bag_weight": bag.get_total_weight_kg(),
		"bag_max_weight": bag.max_weight_kg,
		"food_count": bag.count_item("cooked_fish") + bag.count_item("coconut"),
		"drink_count": bag.count_item("clean_water") + bag.count_item("coconut"),
		"has_cutter": unlocked_gear.has("dive_cutter"),
		"low_water_guide": survival.low_water_guide_active,
		"objective_text": String(obj["text"]),
		"objective_offset": objective_offset,
		"prompt_text": current_prompt,
		"build_active": build_mode_active,
		"build_piece_id": selected_build_id,
		"build_valid": build_preview_valid,
		"build_reason": build_preview_reason,
		"is_relocating": not _relocate_backup.is_empty(),
		"yaw_deg": yaw_deg,
		"vm_sway": vm_sway,
		"vm_bob_y": sin(vm_bob_phase * 2.0) * (5.0 if Vector2(velocity.x, velocity.z).length() > 0.4 else 1.5),
		"vm_equip_drop": vm_equip_drop,
	}


func serialize_all() -> Dictionary:
	var pieces_arr: Array = []
	if world_ref != null:
		for p in world_ref.placed_pieces:
			if is_instance_valid(p):
				pieces_arr.append({
					"piece_id": p.piece_id,
					"uid": p.uid,
					"pos": [p.global_position.x, p.global_position.y, p.global_position.z],
					"yaw": p.grid_yaw_deg,
					"water_stored": p.water_stored,
					"water_prog": p.water_progress,
				})
	var collected_arr: Array = collected_pickup_uids.keys()
	return {
		"version": 2,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
		"pitch": pitch,
		"equipped_slot": equipped_slot,
		"torch_lit": torch_lit,
		"bag": bag.to_array(),
		"chest": chest.to_array(),
		"survival": survival.serialize(),
		"unlocked_gear": unlocked_gear.duplicate(),
		"wreck_hatch_cut": quest.wreck_hatch_cut,
		"signal_repaired": quest.signal_repaired,
		"collected_uids": collected_arr,
		"placed_pieces": pieces_arr,
	}


func deserialize_all(data: Dictionary) -> void:
	if data.is_empty():
		return
	var p_arr: Array = data.get("pos", [-15.4, 0.9, 3.2])
	global_position = Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
	rotation.y = float(data.get("yaw", deg_to_rad(-72.0)))
	pitch = float(data.get("pitch", 0.0))
	head_pivot.rotation.x = pitch
	velocity = Vector3.ZERO

	unlocked_gear = (data.get("unlocked_gear", {}) as Dictionary).duplicate()
	survival.deserialize(data.get("survival", {}))
	_apply_gear_upgrades()
	bag.from_array(data.get("bag", []))
	chest.from_array(data.get("chest", []))

	quest.wreck_hatch_cut = bool(data.get("wreck_hatch_cut", false))
	quest.signal_repaired = bool(data.get("signal_repaired", false))
	collected_pickup_uids.clear()
	for u in data.get("collected_uids", []):
		collected_pickup_uids[String(u)] = true

	if world_ref != null:
		world_ref.clear_placed_pieces()
		for pd in data.get("placed_pieces", []):
			var pa: Array = pd["pos"]
			world_ref.spawn_placed_piece(
				String(pd["piece_id"]),
				Vector3(float(pa[0]), float(pa[1]), float(pa[2])),
				float(pd.get("yaw", 0.0)),
				String(pd.get("uid", "")),
				int(pd.get("water_stored", 0)),
				float(pd.get("water_prog", 0.0))
			)
		if world_ref.wreck_hatch != null:
			world_ref.wreck_hatch.set_cut_open(quest.wreck_hatch_cut)
		if world_ref.signal_tower != null:
			world_ref.signal_tower.set_tower_repaired(quest.signal_repaired)
		for wi in world_ref.world_items:
			if is_instance_valid(wi) and wi.interact_kind == "item" and collected_pickup_uids.has(wi.uid):
				wi.mark_collected()

	var eq := int(data.get("equipped_slot", 0))
	if eq == 1:
		equip_torch(bool(data.get("torch_lit", false)))
	elif eq == 4 and unlocked_gear.has("dive_cutter"):
		select_cutter_tool()
	else:
		select_empty_hand()
	_emit_state()


func _emit_state() -> void:
	state_changed.emit(get_hud_state())
