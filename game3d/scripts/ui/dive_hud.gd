class_name DiveHud
extends CanvasLayer

## Vietnamese Dive-Computer HUD & Pause Menu (Section 17 & 18).
## Reads PlayerController + SurvivalModel state and emits player intents;
## never modifies survival or resource math directly.

var _player: PlayerController
var _font_regular: Font
var _font_bold: Font

var _vitals_panel: PanelContainer
var _hp_bar: ProgressBar
var _hp_label: Label
var _o2_row: VBoxContainer
var _o2_bar: ProgressBar
var _o2_label: Label
var _stamina_bar: ProgressBar
var _stamina_label: Label
var _depth_label: Label
var _mode_badge: Label

var _compass_panel: PanelContainer
var _compass_label: Label
var _return_bearing_label: Label

var _telemetry_label: Label
var _bag_summary_label: Label
var _warning_panel: PanelContainer
var _warning_label: Label

var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _pause_backdrop: ColorRect
var _pause_sim_time_label: Label
var _btn_bob: Button
var _btn_fps: Button
var _fps_cap_index: int = 0
const FPS_CAPS := [0, 60, 30]


func _ready() -> void:
	layer = 10
	_font_regular = load("res://assets/fonts/NotoSans-Regular.ttf") as Font
	_font_bold = load("res://assets/fonts/NotoSans-Bold.ttf") as Font
	_build_ui()


func bind_player(player: PlayerController) -> void:
	_player = player
	if _player != null:
		if not _player.interaction_triggered.is_connected(_on_interaction):
			_player.interaction_triggered.connect(_on_interaction)
		if not _player.status_message.is_connected(_show_toast):
			_player.status_message.connect(_show_toast)
		if not _player.pause_toggled.is_connected(_on_pause_toggled):
			_player.pause_toggled.connect(_on_pause_toggled)
	_sync_pause_buttons()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	if _player == null:
		return

	var s := _player.survival
	_hp_bar.value = s.health
	_hp_label.text = "Máu: %d / %d" % [roundi(s.health), roundi(s.max_health)]

	_stamina_bar.value = s.stamina
	_stamina_label.text = "Thể lực: %d%%" % roundi((s.stamina / maxf(s.max_stamina, 1.0)) * 100.0)

	var o2_pct := roundi(s.get_oxygen_ratio() * 100.0)
	_o2_bar.max_value = s.oxygen_capacity_seconds
	_o2_bar.value = s.oxygen_seconds
	_o2_label.text = "Khí thở: %ds (%d%%)" % [ceili(s.oxygen_seconds), o2_pct]

	_depth_label.text = "Độ sâu: %.1f m" % s.depth_meters
	if s.is_head_submerged:
		_mode_badge.text = "DƯỚI BIỂN"
		_mode_badge.add_theme_color_override("font_color", GameConfig.COLOR_SHALLOW_TEAL.lightened(0.35))
		_o2_row.modulate = Color(1, 1, 1, 1)
	elif s.is_in_water:
		_mode_badge.text = "MẶT NƯỚC"
		_mode_badge.add_theme_color_override("font_color", GameConfig.COLOR_IVORY_WHITE)
		_o2_row.modulate = Color(1, 1, 1, 0.92)
	else:
		_mode_badge.text = "TRÊN ĐẢO"
		_mode_badge.add_theme_color_override("font_color", GameConfig.COLOR_SAND_CREAM)
		_o2_row.modulate = Color(1, 1, 1, 0.72)

	# Compass & return bearing toward pier beacon
	_update_compass_and_bearing()

	# Return warning card (never flashes; high-contrast icon + text)
	if s.return_warning_active:
		_warning_panel.visible = true
		var req_s := ceili(s.required_return_air_seconds)
		if s.oxygen_seconds <= 0.0:
			_warning_label.text = "▲ HẾT KHÍ THỞ — Hãy nổi lên mặt nước ngay!"
			_set_panel_border(_warning_panel, GameConfig.COLOR_WARNING_RED)
		elif s.critical_warning_active:
			_warning_label.text = "▲ CẦN QUAY VỀ NGAY — Còn %ds khí (cần ~%ds về bến)" % [ceili(s.oxygen_seconds), req_s]
			_set_panel_border(_warning_panel, GameConfig.COLOR_WARNING_RED)
		else:
			_warning_label.text = "▲ Nhắc quay về — Còn %ds khí (ước tính về bến ~%ds)" % [ceili(s.oxygen_seconds), req_s]
			_set_panel_border(_warning_panel, GameConfig.COLOR_CORAL_ORANGE)
	else:
		_warning_panel.visible = false

	# Telemetry (FPS & Simulation Clock)
	_telemetry_label.text = "FPS: %d  |  Mô phỏng: %s" % [
		Engine.get_frames_per_second(),
		_format_clock(s.simulation_time_seconds),
	]

	# Starter collected item summary
	_bag_summary_label.text = _format_collected_summary(s.collected_counts)

	# Look-at prompt
	var prompt := _player.get_targeted_prompt()
	if prompt.is_empty() or s.is_paused:
		_prompt_panel.visible = false
	else:
		_prompt_panel.visible = true
		_prompt_label.text = prompt

	if _pause_backdrop.visible:
		_pause_sim_time_label.text = "Thời gian mô phỏng đã tạm dừng: %s" % _format_clock(s.simulation_time_seconds)


func _update_compass_and_bearing() -> void:
	# Convert player forward vector to compass bearing (North = -Z)
	var fwd := -_player.global_basis.z
	var yaw_deg := fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var cardinal := _cardinal_vi(yaw_deg)

	var to_pier := GameConfig.PIER_ANCHOR_POS - _player.global_position
	var dist_m := to_pier.length()
	var horiz_to_pier := Vector2(to_pier.x, to_pier.z)
	var fwd_2d := Vector2(fwd.x, fwd.z).normalized()
	var arrow := "▲"
	if horiz_to_pier.length() > 0.5:
		var dir_2d := horiz_to_pier.normalized()
		var dot_f := fwd_2d.dot(dir_2d)
		var cross_y := fwd_2d.x * dir_2d.y - fwd_2d.y * dir_2d.x
		if dot_f > 0.72:
			arrow = "▲ Thẳng"
		elif dot_f < -0.65:
			arrow = "▼ Sau lưng"
		elif cross_y > 0.0:
			arrow = "▶ Phải"
		else:
			arrow = "◀ Trái"
	else:
		arrow = "● Tại bến"

	_compass_label.text = "Hướng: %s (%03d°)" % [cardinal, roundi(yaw_deg)]
	_return_bearing_label.text = "Về cầu tàu: %s · %.0f m" % [arrow, dist_m]


func _cardinal_vi(deg: float) -> String:
	if deg >= 337.5 or deg < 22.5:
		return "Bắc"
	if deg < 67.5:
		return "Đông Bắc"
	if deg < 112.5:
		return "Đông"
	if deg < 157.5:
		return "Đông Nam"
	if deg < 202.5:
		return "Nam"
	if deg < 247.5:
		return "Tây Nam"
	if deg < 292.5:
		return "Tây"
	return "Tây Bắc"


func _format_clock(seconds: float) -> String:
	var total := int(floorf(maxf(0.0, seconds)))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func _format_collected_summary(counts: Dictionary) -> String:
	if counts.is_empty():
		return "Đã nhặt: Chưa có mẫu vật"
	var parts: Array[String] = []
	for item_id in counts.keys():
		var qty := int(counts[item_id])
		var spec: Dictionary = GameConfig.STARTER_ITEMS.get(item_id, {})
		var item_name := String(spec.get("name", item_id))
		parts.append("%s ×%d" % [item_name, qty])
	return "Đã nhặt: " + "  •  ".join(parts)


func _on_interaction(payload: Dictionary) -> void:
	var note := String(payload.get("inspect_note", ""))
	if not note.is_empty():
		_show_toast(note, 5.5)
	else:
		var qty := int(payload.get("quantity", 1))
		var name_str := String(payload.get("display_name", "Vật phẩm"))
		_show_toast("Đã nhặt +%d %s" % [qty, name_str], 2.8)


func _show_toast(msg: String, duration: float = 3.2) -> void:
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = duration


func _on_pause_toggled(paused: bool) -> void:
	_pause_backdrop.visible = paused
	_sync_pause_buttons()


func _sync_pause_buttons() -> void:
	if _player == null:
		return
	_btn_bob.text = "Rung camera nhẹ: %s" % ("BẬT" if _player.head_bob_enabled else "TẮT")
	var cap: int = FPS_CAPS[_fps_cap_index]
	_btn_fps.text = "Giới hạn FPS thử nghiệm: %s" % ("Tự động" if cap == 0 else "%d FPS" % cap)


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_regular != null:
		var ui_theme := Theme.new()
		ui_theme.default_font = _font_regular
		root.theme = ui_theme
	add_child(root)

	# 1. Top-Center Compass & Return Bearing
	_compass_panel = _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_SHALLOW_TEAL)
	_compass_panel.anchor_left = 0.5
	_compass_panel.anchor_right = 0.5
	_compass_panel.offset_left = -220
	_compass_panel.offset_right = 220
	_compass_panel.offset_top = 14
	_compass_panel.offset_bottom = 68
	root.add_child(_compass_panel)

	var comp_box := HBoxContainer.new()
	comp_box.alignment = BoxContainer.ALIGNMENT_CENTER
	comp_box.add_theme_constant_override("separation", 22)
	_compass_panel.add_child(comp_box)

	_compass_label = _make_label("Hướng: Đông (090°)", 15, GameConfig.COLOR_IVORY_WHITE, true)
	_return_bearing_label = _make_label("Về cầu tàu: ▲ Thẳng · 30 m", 15, GameConfig.COLOR_SAND_CREAM, true)
	comp_box.add_child(_compass_label)
	comp_box.add_child(_return_bearing_label)

	# 2. Top-Left Dive Computer Vitals Panel
	_vitals_panel = _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_SHALLOW_TEAL)
	_vitals_panel.offset_left = 18
	_vitals_panel.offset_top = 14
	_vitals_panel.offset_right = 310
	_vitals_panel.offset_bottom = 228
	root.add_child(_vitals_panel)

	var v_col := VBoxContainer.new()
	v_col.add_theme_constant_override("separation", 8)
	_vitals_panel.add_child(v_col)

	var header_row := HBoxContainer.new()
	v_col.add_child(header_row)
	_depth_label = _make_label("Độ sâu: 0.0 m", 17, GameConfig.COLOR_IVORY_WHITE, true)
	_depth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_badge = _make_label("TRÊN ĐẢO", 13, GameConfig.COLOR_SAND_CREAM, true)
	header_row.add_child(_depth_label)
	header_row.add_child(_mode_badge)

	_o2_row = VBoxContainer.new()
	_o2_row.add_theme_constant_override("separation", 3)
	_o2_label = _make_label("Khí thở: 360s (100%)", 15, GameConfig.COLOR_IVORY_WHITE, true)
	_o2_bar = _make_bar(GameConfig.COLOR_SHALLOW_TEAL, GameConfig.BASE_OXYGEN_CAPACITY_SECONDS)
	_o2_row.add_child(_o2_label)
	_o2_row.add_child(_o2_bar)
	v_col.add_child(_o2_row)

	_hp_label = _make_label("Máu: 100 / 100", 14, GameConfig.COLOR_IVORY_WHITE, false)
	_hp_bar = _make_bar(GameConfig.COLOR_CORAL_ORANGE, GameConfig.MAX_HEALTH)
	v_col.add_child(_hp_label)
	v_col.add_child(_hp_bar)

	_stamina_label = _make_label("Thể lực: 100%", 14, GameConfig.COLOR_IVORY_WHITE, false)
	_stamina_bar = _make_bar(GameConfig.COLOR_SAFE_GREEN, GameConfig.MAX_STAMINA)
	v_col.add_child(_stamina_label)
	v_col.add_child(_stamina_bar)

	# 3. Top-Right Telemetry & Collected Sample Counter
	var right_panel := _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_SHALLOW_TEAL)
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -350
	right_panel.offset_right = -18
	right_panel.offset_top = 14
	right_panel.offset_bottom = 92
	root.add_child(right_panel)

	var r_col := VBoxContainer.new()
	r_col.add_theme_constant_override("separation", 6)
	right_panel.add_child(r_col)
	_telemetry_label = _make_label("FPS: 60 | Mô phỏng: 00:00", 13, GameConfig.COLOR_SAND_CREAM, false)
	_bag_summary_label = _make_label("Đã nhặt: Chưa có mẫu vật", 13, GameConfig.COLOR_IVORY_WHITE, false)
	_bag_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_col.add_child(_telemetry_label)
	r_col.add_child(_bag_summary_label)

	# 4. Warning Banner (non-flashing, top below compass)
	_warning_panel = _make_panel(Color("#3B1C1E"), GameConfig.COLOR_CORAL_ORANGE)
	_warning_panel.anchor_left = 0.5
	_warning_panel.anchor_right = 0.5
	_warning_panel.offset_left = -250
	_warning_panel.offset_right = 250
	_warning_panel.offset_top = 80
	_warning_panel.offset_bottom = 124
	_warning_panel.visible = false
	root.add_child(_warning_panel)
	_warning_label = _make_label("▲ Nhắc quay về", 15, GameConfig.COLOR_IVORY_WHITE, true)
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_panel.add_child(_warning_label)

	# 5. Center Crosshair & Look-At Prompt
	var crosshair := ColorRect.new()
	crosshair.color = Color(0.96, 0.94, 0.90, 0.85)
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -2
	crosshair.offset_right = 2
	crosshair.offset_top = -2
	crosshair.offset_bottom = 2
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)

	_prompt_panel = _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_CORAL_ORANGE)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 0.5
	_prompt_panel.anchor_bottom = 0.5
	_prompt_panel.offset_left = -170
	_prompt_panel.offset_right = 170
	_prompt_panel.offset_top = 26
	_prompt_panel.offset_bottom = 66
	_prompt_panel.visible = false
	root.add_child(_prompt_panel)
	_prompt_label = _make_label("[E] Nhặt", 15, GameConfig.COLOR_IVORY_WHITE, true)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	# 6. Toast Banner & Bottom Controls Hint
	_toast_panel = _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_CORAL_ORANGE)
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = -112
	_toast_panel.offset_bottom = -64
	_toast_panel.visible = false
	root.add_child(_toast_panel)
	_toast_label = _make_label("", 14, GameConfig.COLOR_IVORY_WHITE, false)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)

	var hint_panel := _make_panel(GameConfig.COLOR_DEEP_BLUE, Color(0.227, 0.620, 0.604, 0.45))
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = -430
	hint_panel.offset_right = 430
	hint_panel.offset_top = -50
	hint_panel.offset_bottom = -12
	root.add_child(hint_panel)
	var hint_label := _make_label(
		"WASD: Di chuyển/Bơi  •  Chuột: Nhìn  •  Shift: Nhanh  •  Space: Nhảy/Lên  •  Ctrl: Xuống  •  E: Nhặt/Khảo sát  •  Esc: Tạm dừng",
		13,
		GameConfig.COLOR_SAND_CREAM,
		false
	)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_panel.add_child(hint_label)

	# 7. Pause Overlay (Esc)
	_pause_backdrop = ColorRect.new()
	_pause_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_backdrop.color = Color(0.04, 0.11, 0.15, 0.72)
	_pause_backdrop.visible = false
	root.add_child(_pause_backdrop)

	var pause_card := _make_panel(GameConfig.COLOR_DEEP_BLUE, GameConfig.COLOR_CORAL_ORANGE)
	pause_card.anchor_left = 0.5
	pause_card.anchor_right = 0.5
	pause_card.anchor_top = 0.5
	pause_card.anchor_bottom = 0.5
	pause_card.offset_left = -220
	pause_card.offset_right = 220
	pause_card.offset_top = -185
	pause_card.offset_bottom = 185
	pause_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_backdrop.add_child(pause_card)

	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 12)
	pause_card.add_child(p_col)

	var title := _make_label("VỰC XANH — TẠM DỪNG", 20, GameConfig.COLOR_IVORY_WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_sim_time_label = _make_label("Thời gian mô phỏng đã tạm dừng: 00:00", 13, GameConfig.COLOR_SAND_CREAM, false)
	_pause_sim_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_col.add_child(title)
	p_col.add_child(_pause_sim_time_label)

	var btn_resume := _make_button("Tiếp tục")
	btn_resume.pressed.connect(func():
		if _player != null:
			_player.set_paused(false)
	)
	var btn_respawn := _make_button("Quay về điểm trú")
	btn_respawn.pressed.connect(func():
		if _player != null:
			_player.respawn_at_camp()
			_player.set_paused(false)
	)
	_btn_bob = _make_button("Rung camera nhẹ: TẮT")
	_btn_bob.pressed.connect(func():
		if _player != null:
			_player.head_bob_enabled = not _player.head_bob_enabled
			_sync_pause_buttons()
	)
	_btn_fps = _make_button("Giới hạn FPS thử nghiệm: Tự động")
	_btn_fps.pressed.connect(func():
		_fps_cap_index = (_fps_cap_index + 1) % FPS_CAPS.size()
		Engine.max_fps = FPS_CAPS[_fps_cap_index]
		_sync_pause_buttons()
	)
	var btn_quit := _make_button("Thoát trò chơi")
	btn_quit.pressed.connect(func(): get_tree().quit())

	for btn in [btn_resume, btn_respawn, _btn_bob, _btn_fps, btn_quit]:
		p_col.add_child(btn)


func _make_panel(bg: Color, border: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.86)
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _set_panel_border(panel: PanelContainer, border: Color) -> void:
	var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = border


func _make_label(txt: String, size: int, col: Color, bold: bool) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	if bold and _font_bold != null:
		lbl.add_theme_font_override("font", _font_bold)
	return lbl


func _make_bar(fill_col: Color, max_val: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_val
	bar.value = max_val
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.09, 0.13, 0.9)
	bg.set_corner_radius_all(5)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(5)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _make_button(label_text: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 40)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", GameConfig.COLOR_IVORY_WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#1B4759")
	normal.border_color = GameConfig.COLOR_SHALLOW_TEAL
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#286478")
	hover.border_color = GameConfig.COLOR_CORAL_ORANGE
	hover.set_border_width_all(2)
	hover.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn
