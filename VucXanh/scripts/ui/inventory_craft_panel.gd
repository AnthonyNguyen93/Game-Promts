class_name InventoryCraftPanel
extends Control

## Compact gouache modal for Weight-Limited Bag, Chest Transfers, Split Stacks,
## Campfire Cooking, and Workbench Gear Crafting (showing exact Have / Need per ingredient).

signal close_requested

var _diver: FirstPersonDiver
var _active_tab: String = "bag"

var _backdrop: ColorRect
var _tab_buttons: Dictionary = {}
var _weight_lbl: Label
var _bag_grid: GridContainer
var _chest_box: VBoxContainer
var _chest_grid: GridContainer
var _recipe_list: VBoxContainer
var _info_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func bind_diver(d: FirstPersonDiver) -> void:
	_diver = d


func open_tab(tab_id: String) -> void:
	if tab_id.is_empty():
		visible = false
		return
	_active_tab = tab_id
	visible = true
	refresh()


func close_panel() -> void:
	visible = false
	close_requested.emit()


func refresh() -> void:
	if not visible or _diver == null:
		return
	for k in _tab_buttons.keys():
		(_tab_buttons[k] as Button).modulate = Color("#FFE39F") if k == _active_tab else Color(0.84, 0.92, 0.94, 0.85)

	_weight_lbl.text = "Túi: %.1f / %.1f kg" % [_diver.bag.get_total_weight_kg(), _diver.bag.max_weight_kg]
	_populate_grid(_bag_grid, _diver.bag, true)
	_chest_box.visible = (_active_tab == "chest")
	if _chest_box.visible:
		_populate_grid(_chest_grid, _diver.chest, false)
	_populate_recipes()


func _populate_grid(grid: GridContainer, box: InventoryContainer, is_bag: bool) -> void:
	for c in grid.get_children():
		c.queue_free()
	for i in box.slots.size():
		var slot: Dictionary = box.slots[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 42)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if slot.is_empty():
			btn.text = "· Trống ·"
			btn.disabled = true
		else:
			var iid := String(slot["item_id"])
			var spec: Dictionary = GameConfig.ITEMS[iid]
			btn.icon = load("res://assets/sprites/%s.png" % String(spec["icon"]))
			btn.expand_icon = true
			btn.text = "%s x%d" % [String(spec["name"]), int(slot["qty"])]
			var idx := i
			btn.pressed.connect(func():
				if _active_tab == "chest":
					var dst := _diver.chest if is_bag else _diver.bag
					var res := InventoryContainer.transfer_slot(box, idx, dst, -1)
					_info_lbl.text = String(res["reason"])
				elif is_bag:
					var res := _diver.use_bag_slot(idx)
					if not bool(res["ok"]):
						if box.split_slot(idx):
							_info_lbl.text = "Đã chia đôi ngăn."
						else:
							_info_lbl.text = String(res["reason"])
				refresh()
			)
		grid.add_child(btn)


func _populate_recipes() -> void:
	for c in _recipe_list.get_children():
		c.queue_free()
	var filter_station := "campfire" if _active_tab == "campfire" else ("workbench" if _active_tab == "workbench" else "all")
	for rid in GameConfig.RECIPES.keys():
		var rec: Dictionary = GameConfig.RECIPES[rid]
		var st_req := String(rec["station"])
		if filter_station != "all" and st_req != filter_station:
			continue
		var is_owned := String(rec["kind"]) == "gear" and _diver.unlocked_gear.has(String(rec["gear_id"]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var ico := TextureRect.new()
		ico.texture = load("res://assets/sprites/%s.png" % String(rec["icon"]))
		ico.custom_minimum_size = Vector2(28, 28)
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		row.add_child(ico)

		var parts: Array[String] = []
		var can_craft := not is_owned
		var ing: Dictionary = rec["ingredients"]
		for k in ing.keys():
			var have := InventoryContainer.count_combined(String(k), _diver.bag, _diver.chest)
			var need := int(ing[k])
			if have < need:
				can_craft = false
			parts.append("%s %d/%d" % [String(GameConfig.ITEMS[k]["name"]), have, need])

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st_tag := "[Bếp]" if st_req == "campfire" else "[Bàn chế tạo]"
		lbl.text = "%s %s — %s" % [st_tag, String(rec["name"]), ", ".join(parts)]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#9EEAE0") if is_owned else (Color("#EBF7E6") if can_craft else Color("#F49D88")))
		row.add_child(lbl)

		var cbtn := Button.new()
		cbtn.custom_minimum_size = Vector2(96, 30)
		cbtn.text = "Đã có" if is_owned else "Chế tạo"
		cbtn.disabled = is_owned or not can_craft
		var r_key := String(rid)
		cbtn.pressed.connect(func():
			var res := _diver.craft_recipe(r_key)
			_info_lbl.text = String(res.get("reason", "Đã chế tạo xong!")) if not bool(res["ok"]) else "Đã chế tạo thành công!"
			refresh()
		)
		row.add_child(cbtn)
		_recipe_list.add_child(row)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.04, 0.14, 0.21, 0.62)
	add_child(_backdrop)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(cc)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#102C3A", 0.95)
	sb.border_color = Color("#46B2AA")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(820, 480)
	cc.add_child(panel)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 10)
	panel.add_child(root_col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_col.add_child(top_bar)
	for td in [["bag", "Túi đồ"], ["chest", "Rương"], ["campfire", "Bếp lửa"], ["workbench", "Bàn chế tạo"]]:
		var tb := Button.new()
		tb.text = td[1]
		tb.custom_minimum_size = Vector2(115, 32)
		var t_id := String(td[0])
		tb.pressed.connect(func():
			_active_tab = t_id
			refresh()
		)
		top_bar.add_child(tb)
		_tab_buttons[t_id] = tb

	_weight_lbl = Label.new()
	_weight_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weight_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_bar.add_child(_weight_lbl)

	var close_btn := Button.new()
	close_btn.text = "Đóng [Tab/Esc]"
	close_btn.pressed.connect(close_panel)
	top_bar.add_child(close_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_col.add_child(body)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left_col)
	var bag_hdr := Label.new()
	bag_hdr.text = "Túi cá nhân (Click: dùng / chuyển Rương / chia ngăn)"
	left_col.add_child(bag_hdr)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 2
	left_col.add_child(_bag_grid)

	_chest_box = VBoxContainer.new()
	_chest_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_chest_box)
	var ch_hdr := Label.new()
	ch_hdr.text = "Rương chứa đồ (Click để rút về Túi)"
	_chest_box.add_child(ch_hdr)
	_chest_grid = GridContainer.new()
	_chest_grid.columns = 2
	_chest_box.add_child(_chest_grid)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right_col)
	var rec_hdr := Label.new()
	rec_hdr.text = "Công thức (Đang có / Cần)"
	right_col.add_child(rec_hdr)
	_recipe_list = VBoxContainer.new()
	_recipe_list.add_theme_constant_override("separation", 6)
	right_col.add_child(_recipe_list)

	_info_lbl = Label.new()
	_info_lbl.text = "Mẹo: Nguyên liệu từ Túi và Rương đều được gộp sẵn khi chế tạo & xây nhà."
	_info_lbl.add_theme_color_override("font_color", Color("#E9DBC0"))
	root_col.add_child(_info_lbl)
