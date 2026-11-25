extends SceneTree

## Headless smoke & multi-FPS verification suite for VỰC XANH P1.
## Run: godot --headless --path game3d --script res://tests/smoke_test.gd

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("ASSERT FAILED: " + msg)
		push_error("ASSERT FAILED: " + msg)


func _assert_near(a: float, b: float, eps: float, msg: String) -> void:
	if absf(a - b) > eps:
		var detail := "ASSERT NEAR FAILED: %s (got %.6f, expected %.6f, eps %.6f)" % [msg, a, b, eps]
		_failures.append(detail)
		push_error(detail)


func _run_all() -> void:
	print("=== VỰC XANH P1 Headless Smoke Tests ===")
	_test_survival_frame_rate_independence()
	_test_pause_freezes_simulation()
	_test_return_warning_and_gradual_drowning()
	await _test_scene_water_pier_and_raycast()

	if _failures.is_empty():
		print("ALL SMOKE TESTS PASSED (4/4)")
		quit(0)
	else:
		printerr("SMOKE TESTS FAILED (%d failures):" % _failures.size())
		for f in _failures:
			printerr(" - ", f)
		quit(1)


func _test_survival_frame_rate_independence() -> void:
	var m30 := SurvivalModel.new()
	var m120 := SurvivalModel.new()
	var m45 := SurvivalModel.new()

	for i in 900:
		m30.step(1.0 / 30.0, true, true, true, true, 6.0, 15.0)
	for i in 3600:
		m120.step(1.0 / 120.0, true, true, true, true, 6.0, 15.0)
	for i in 1350:
		m45.step(1.0 / 45.0, true, true, true, true, 6.0, 15.0)

	# 6.25s fast swim (100/16) * 1.3 + 23.75s normal * 1.0 = 31.875s air used
	var expected_o2 := GameConfig.BASE_OXYGEN_CAPACITY_SECONDS - 31.875
	_assert_near(m30.oxygen_seconds, expected_o2, 0.01, "30 FPS O2 matches analytical formula")
	_assert_near(m120.oxygen_seconds, expected_o2, 0.01, "120 FPS O2 matches analytical formula")
	_assert_near(m45.oxygen_seconds, expected_o2, 0.01, "45 FPS O2 matches analytical formula")
	_assert_near(m30.oxygen_seconds, m120.oxygen_seconds, 0.002, "30 FPS vs 120 FPS O2 invariant")
	_assert_near(m30.simulation_time_seconds, 30.0, 0.001, "30 FPS simulation time exact")
	print("[PASS] Survival formula & multi-FPS (30/45/120 FPS) invariance")


func _test_pause_freezes_simulation() -> void:
	var m := SurvivalModel.new()
	m.step(5.0, true, true, false, true, 8.0, 20.0)
	var o2_before := m.oxygen_seconds
	var sim_before := m.simulation_time_seconds
	var hp_before := m.health

	m.is_paused = true
	for i in 300:
		m.step(1.0 / 60.0, true, true, true, true, 8.0, 20.0)

	_assert_near(m.oxygen_seconds, o2_before, 0.0001, "Pause freezes O2 drain")
	_assert_near(m.simulation_time_seconds, sim_before, 0.0001, "Pause freezes simulation clock")
	_assert_near(m.health, hp_before, 0.0001, "Pause freezes HP")
	print("[PASS] Pause freezes simulation clock and vitals")


func _test_return_warning_and_gradual_drowning() -> void:
	var m := SurvivalModel.new()
	# Required return time for 45m = (45 / 2.6) * 1.3 = 22.5s
	m.oxygen_seconds = 28.0
	m.step(0.5, true, true, false, true, 12.0, 45.0)
	_assert_true(m.return_warning_active, "Early return warning activates before critical threshold")
	_assert_true(not m.critical_warning_active, "Critical warning not yet active at 27.5s")

	m.oxygen_seconds = 20.0
	m.step(0.5, true, true, false, true, 12.0, 45.0)
	_assert_true(m.critical_warning_active, "Critical return warning activates below required return air")

	# Zero O2 causes gradual HP loss, not instant death
	m.oxygen_seconds = 0.0
	m.step(2.0, true, true, false, false, 12.0, 45.0)
	_assert_true(m.health > 75.0 and m.health < 90.0, "O2 starvation deals gradual HP damage")

	var respawn_triggered := false
	for i in 40:
		var r := m.step(0.5, true, true, false, false, 12.0, 45.0)
		if r["needs_respawn"]:
			respawn_triggered = true
			break
	_assert_true(respawn_triggered, "Continued drowning eventually triggers respawn")
	m.reset_vitals_on_respawn()
	_assert_near(m.health, GameConfig.MAX_HEALTH, 0.001, "Respawn restores health")
	_assert_near(m.oxygen_seconds, GameConfig.BASE_OXYGEN_CAPACITY_SECONDS, 0.001, "Respawn restores O2")
	print("[PASS] Return warning budget & gradual O2 starvation/respawn")


func _test_scene_water_pier_and_raycast() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_assert_true(packed != null, "main.tscn loads cleanly")
	if packed == null:
		return

	var main := packed.instantiate() as MainScene
	root.add_child(main)

	await process_frame
	await physics_frame
	await physics_frame

	var player := main.player
	var world := main.world
	_assert_true(player != null and world != null, "MainScene creates Player and IslandWorld")

	# Verify spawn on island is dry and above ground
	_assert_true(not player.survival.is_head_submerged, "Player spawns above water on island")
	_assert_true(InputMap.has_action("interact") and InputMap.has_action("swim_down"), "InputMap actions registered")

	# Input-driven walk across shore ramp onto wooden pier (verify zero snag!)
	player.global_position = Vector3(-4.5, world.get_terrain_height(-4.5, 0.0) + 0.15, 0.0)
	player.rotation.y = -PI * 0.5 # Face +X toward pier
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	for i in 90:
		await physics_frame
	Input.action_release("move_forward")
	_assert_true(player.global_position.x > -0.5, "Player walks across shore ramp onto pier without snagging (x=%.2f)" % player.global_position.x)
	_assert_true(player.is_on_floor(), "Player stays grounded on pier after crossing shore ramp")

	# Input-driven walk off sea-end ramp into lagoon water Area3D and dive
	player.global_position = Vector3(11.5, GameConfig.PIER_SURFACE_Y_METERS + 0.1, 0.0)
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	for i in 120:
		await physics_frame
	Input.action_release("move_forward")
	_assert_true(player.global_position.x > 14.5, "Player enters water cleanly off pier ramp (x=%.2f)" % player.global_position.x)
	_assert_true(player.survival.is_in_water, "WaterVolume Area3D detects player entering off pier")

	# Dive deeper and verify O2 drains
	var o2_before_dive := player.survival.oxygen_seconds
	player.global_position = Vector3(18.0, -3.5, 0.0)
	player.velocity = Vector3.ZERO
	for i in 24:
		await physics_frame
	_assert_true(player.survival.is_head_submerged, "Head submerged underwater")
	_assert_true(player.survival.depth_meters > 1.5, "Depth meters > 1.5m when submerged")
	_assert_true(player.survival.oxygen_seconds < o2_before_dive, "Oxygen drains underwater in live scene")

	# Input-driven swim back up the sea-end boarding ramp onto the pier deck!
	var o2_after_dive := player.survival.oxygen_seconds
	player.global_position = Vector3(16.2, -1.2, 0.0)
	player.rotation.y = PI * 0.5 # Face -X back toward pier
	player.head_pivot.rotation.x = 0.0
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	Input.action_press("jump_or_swim_up")
	for i in 120:
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("jump_or_swim_up")
	_assert_true(player.global_position.x < 13.0 and not player.survival.is_head_submerged, "Player swims up pier boarding ramp onto deck cleanly (x=%.2f, y=%.2f)" % [player.global_position.x, player.global_position.y])
	_assert_true(player.survival.oxygen_seconds > o2_after_dive, "Oxygen refills after climbing onto pier")

	# Verify RayCast3D look-at detection & pickup
	var item_root := world.get_node_or_null("StarterInteractables")
	_assert_true(item_root != null and item_root.get_child_count() > 0, "Starter interactables exist in world")
	if item_root != null and item_root.get_child_count() > 0:
		var first_item := item_root.get_child(0) as InteractableItem
		# Position player 1.6m south of item and look straight at it
		var item_pos := first_item.global_position
		player.global_position = item_pos + Vector3(0.0, -GameConfig.PLAYER_EYE_HEIGHT_METERS + 0.05, 1.6)
		player.velocity = Vector3.ZERO
		player.rotation.y = 0.0
		player.head_pivot.rotation.x = 0.0
		await physics_frame
		player._update_look_ray()
		var prompt := player.get_targeted_prompt()
		_assert_true(not prompt.is_empty(), "RayCast3D detects InteractableItem in front of camera")
		var picked := player.try_interact_targeted()
		_assert_true(picked, "Player interacts with targeted item")
		_assert_true(player.survival.total_collected_count >= 1, "Collected item count increments")

	main.queue_free()
	print("[PASS] MainScene water Area3D, pier, dive/surface O2, and RayCast3D pickup")
