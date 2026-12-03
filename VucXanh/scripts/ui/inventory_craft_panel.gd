class_name InventoryCraftPanel
extends Control

signal close_requested

const TITLES := {"bag": "Túi đồ", "chest": "Rương", "campfire": "Bếp lửa", "workbench": "Bàn chế tạo"}
const BENEFITS := {
	"cook_fish": "Nấu cá tươi thành bữa ăn dùng cho chuyến lặn.",
	"boil_coconut": "Lọc dừa thành nước sạch để mang theo.",
	"craft_dive_cutter": "Mở cửa khoang tàu đắm. Trang bị bằng phím 5.",
	"craft_tank_mk2": "Tăng dung tích bình khí từ 120 lên 220 giây.",
	"craft_dive_fins": "Tăng tốc độ bơi thường 28% và bơi nhanh 22%.",
	"craft_cargo_pack": "Tăng tải trọng từ 20 lên 32 kg.",
	"craft_torch_mk2": "Tăng tầm chiếu sáng từ 26 lên 36 m.",
}

var _diver: FirstPersonDiver
var _active_tab: String = "bag"
var _selected_slot := -1
var _selected_chest := false
var _selected_recipe := ""
var _tabs: Dictionary = {}
var _weight: Label
var _list: VBoxContainer
var _detail: VBoxContainer
var _feedback: Label
var _title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	_build_ui()


func bind_diver(diver: FirstPersonDiver) -> void:
	_diver = diver


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause_game") or event.is_action_pressed("toggle_bag")):
		get_viewport().set_input_as_handled()
		close_panel()


func open_tab(tab_id: String) -> void:
	if not TITLES.has(tab_id):
		return
	_select_tab(tab_id)
	show()
	refresh()
	(_tabs[tab_id] as Button).grab_focus()


func close_panel() -> void:
	hide()
	close_requested.emit()


func refresh() -> void:
	if not visible or _diver == null:
		return
	_title.text = TITLES[_active_tab]
	_weight.text = "%.1f / %.1f kg" % [_diver.bag.get_total_weight_kg(), _diver.bag.max_weight_kg]
	for key: String in _tabs:
		var tab := _tabs[key] as Button
		tab.self_modulate = DiveTheme.SEA if key == _active_tab else Color.WHITE
		tab.disabled = key != "bag" and not _diver.has_station(key)
		tab.tooltip_text = "Dựng %s bằng phím B để mở." % TITLES[key] if tab.disabled else ""
	_clear(_list)
	_clear(_detail)
	if _active_tab in ["bag", "chest"]:
		_show_items(_diver.bag, false)
		if _active_tab == "chest":
			_show_items(_diver.chest, true)
		_show_item_detail()
	else:
		_show_recipes()
		_show_recipe_detail()


func _select_tab(tab: String) -> void:
	_active_tab = tab
	_selected_slot = -1
	_selected_recipe = ""
	_feedback.text = ""
	refresh()


func _show_items(box: InventoryContainer, in_chest: bool) -> void:
	_list.add_child(DiveTheme.label("Trong rương" if in_chest else "Trong túi", 14, DiveTheme.MIST))
	var occupied := 0
	for index in box.slots.size():
		var entry: Dictionary = box.slots[index]
		if entry.is_empty():
			continue
		occupied += 1
		var spec: Dictionary = GameConfig.ITEMS[entry["item_id"]]
		var button := DiveTheme.button("%s   ×%d" % [spec["name"], entry["qty"]], index == _selected_slot and in_chest == _selected_chest)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = DiveTheme.icon(spec["icon"])
		button.add_theme_constant_override("icon_max_width", 25)
		button.pressed.connect(func():
			_selected_slot = index
			_selected_chest = in_chest
			_feedback.text = ""
			refresh()
			_focus_detail()
		)
		_list.add_child(button)
	if occupied == 0:
		_list.add_child(DiveTheme.label("Trống", 14, DiveTheme.MIST))


func _show_item_detail() -> void:
	var box := _diver.chest if _selected_chest else _diver.bag
	if _selected_slot < 0 or _selected_slot >= box.slots.size() or box.slots[_selected_slot].is_empty():
		_detail.add_child(_wrapped("Chọn một món để xem khối lượng và thao tác có thể dùng."))
		return
	var entry: Dictionary = box.slots[_selected_slot]
	var item: Dictionary = GameConfig.ITEMS[entry["item_id"]]
	_detail.add_child(DiveTheme.label(item["name"], 22))
	_add_preview(DiveTheme.icon(item["icon"]))
	_detail.add_child(DiveTheme.label("%.2f kg mỗi món · %d món" % [item["weight_kg"], entry["qty"]], 14, DiveTheme.MIST))
	var hunger := float(item.get("hunger", 0.0))
	var thirst := float(item.get("thirst", 0.0))
	if hunger > 0.0 or thirst > 0.0:
		_detail.add_child(_wrapped("Hồi %.0f điểm đói và %.0f điểm khát." % [hunger, thirst]))
		if not _selected_chest:
			_action("Ăn / uống một món", func(): _show_result(_diver.use_bag_slot(_selected_slot), "Đã dùng một món."))
	elif item.get("quest_protected", false):
		_detail.add_child(_wrapped("Vật phẩm nhiệm vụ. Xem mục tiêu trên HUD để biết bước tiếp theo."))
	elif entry["item_id"] == "raw_fish":
		_detail.add_child(_wrapped("Nấu ở bếp lửa để làm thức ăn."))
	else:
		_detail.add_child(_wrapped("Nguyên liệu xây dựng hoặc chế tạo."))
	if _active_tab == "chest":
		var destination := _diver.bag if _selected_chest else _diver.chest
		_action("Lấy cả chồng" if _selected_chest else "Cất cả chồng", func():
			_show_result(InventoryContainer.transfer_slot(box, _selected_slot, destination, -1), "Đã chuyển vật phẩm."))
	if int(entry["qty"]) > 1:
		_action("Chia đôi chồng", func():
			_show_result({"ok": box.split_slot(_selected_slot), "reason": "Cần một ô trống để chia chồng."}, "Đã chia đôi chồng."))


func _show_recipes() -> void:
	for id: String in GameConfig.RECIPES:
		var recipe: Dictionary = GameConfig.RECIPES[id]
		if recipe["station"] != _active_tab:
			continue
		var button := DiveTheme.button(recipe["name"], id == _selected_recipe)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = DiveTheme.icon(recipe["icon"])
		button.add_theme_constant_override("icon_max_width", 25)
		button.pressed.connect(func():
			_selected_recipe = id
			_feedback.text = ""
			refresh()
			_focus_detail()
		)
		_list.add_child(button)


func _show_recipe_detail() -> void:
	if _selected_recipe.is_empty():
		_detail.add_child(_wrapped("Chọn công thức để xem công dụng và nguyên liệu còn thiếu."))
		return
	var recipe: Dictionary = GameConfig.RECIPES[_selected_recipe]
	_detail.add_child(DiveTheme.label(recipe["name"], 22))
	_add_preview(DiveTheme.icon(recipe["icon"]))
	_detail.add_child(_wrapped(BENEFITS[_selected_recipe]))
	_detail.add_child(DiveTheme.label("Nguyên liệu trong túi và rương", 14, DiveTheme.MIST))
	var ready := true
	for id: String in recipe["ingredients"]:
		var have := InventoryContainer.count_combined(id, _diver.bag, _diver.chest)
		var need := int(recipe["ingredients"][id])
		var enough := have >= need
		ready = ready and enough
		var label := "%s   %d / %d%s" % [GameConfig.ITEMS[id]["name"], have, need, "" if enough else "   ·   Thiếu"]
		_detail.add_child(DiveTheme.label(label, 15, DiveTheme.SEA if enough else DiveTheme.CORAL))
	var owned: bool = recipe["kind"] == "gear" and _diver.unlocked_gear.has(recipe.get("gear_id", ""))
	var button := _action("Đã sở hữu" if owned else "Chế tạo", func():
		_show_result(_diver.craft_recipe(_selected_recipe), "Đã chế tạo %s." % recipe["name"]))
	button.disabled = owned or not ready


func _add_preview(texture: Texture2D) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.custom_minimum_size = Vector2(68, 68)
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_detail.add_child(image)


func _action(text: String, callback: Callable) -> Button:
	var button := DiveTheme.button(text, true)
	button.pressed.connect(callback)
	_detail.add_child(button)
	return button


func _show_result(result: Dictionary, success: String) -> void:
	var ok := bool(result.get("ok", false))
	_feedback.text = success if ok else String(result.get("reason", "Không thể thực hiện thao tác này."))
	_feedback.add_theme_color_override("font_color", DiveTheme.SEA if ok else DiveTheme.CORAL)
	refresh()
	_focus_detail()


func _focus_detail() -> void:
	for child in _detail.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return
	(_tabs[_active_tab] as Button).grab_focus()


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _wrapped(text: String) -> Label:
	var label := DiveTheme.label(text, 15, DiveTheme.MIST)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _build_ui() -> void:
	var veil := ColorRect.new()
	veil.color = Color("#081C29", 0.68)
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	veil.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(840, 494)
	panel.add_theme_stylebox_override("panel", DiveTheme.panel(DiveTheme.INK, Color("#4A766F"), 20))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	_title = DiveTheme.label("Túi đồ", 28)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_weight = DiveTheme.label("", 15, DiveTheme.MIST)
	header.add_child(_weight)
	var close := DiveTheme.button("Đóng  [Tab / Esc]")
	close.pressed.connect(close_panel)
	header.add_child(close)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	for id: String in TITLES:
		var button := DiveTheme.button(TITLES[id])
		button.pressed.connect(func(): _select_tab(id))
		tabs.add_child(button)
		_tabs[id] = button
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	column.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	scroll.add_child(_list)
	var details := PanelContainer.new()
	details.custom_minimum_size.x = 345
	details.add_theme_stylebox_override("panel", DiveTheme.panel(Color("#173845"), Color("#355760"), 16))
	body.add_child(details)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	details.add_child(_detail)
	_feedback = _wrapped("")
	_feedback.custom_minimum_size.y = 22
	column.add_child(_feedback)
