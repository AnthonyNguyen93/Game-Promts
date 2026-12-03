class_name QuestModel
extends RefCounted

## Progression tracker guiding:
## 1. Starter Camp (Shelter structure + Chest + Campfire)
## 2. First Salvage Dive (Shallow Rescue Boat -> Cutter Module + salvage)
## 3. Home Workshop & Air Pump (Workbench + Manual Air Pump + Craft Dive Cutter)
## 4. Deep Wreck Salvage (Cut locked hatch on Hero Shipwreck -> Signal Core)
## 5. Restore Island Signal Tower -> Freeplay!

var stage_id: String = "build_camp"
var signal_repaired: bool = false
var wreck_hatch_cut: bool = false


func compute_objective(
	placed_pieces: Array,
	bag: InventoryContainer,
	chest: InventoryContainer,
	unlocked_gear: Dictionary
) -> Dictionary:
	var has_shelter_part := false
	var has_chest := false
	var has_campfire := false
	var has_workbench := false
	var has_air_pump := false

	for p in placed_pieces:
		var pid := ""
		if p is Dictionary:
			pid = String(p.get("piece_id", ""))
		elif p != null and p.has_method("get_piece_id"):
			pid = p.get_piece_id()
		if pid in ["foundation", "floor", "wall", "doorway", "roof"]:
			has_shelter_part = true
		elif pid == "chest":
			has_chest = true
		elif pid == "campfire":
			has_campfire = true
		elif pid == "workbench":
			has_workbench = true
		elif pid == "air_pump":
			has_air_pump = true

	var has_module := InventoryContainer.count_combined("cutter_module", bag, chest) > 0
	var has_cutter := unlocked_gear.has("dive_cutter")
	var has_core := InventoryContainer.count_combined("signal_core", bag, chest) > 0

	if signal_repaired:
		stage_id = "freeplay"
		return {"id": "freeplay", "text": "Trạm tín hiệu đã hoạt động. Tiếp tục khám phá và xây dựng.", "done": true}
	if has_core:
		stage_id = "repair_tower"
		return {"id": "repair_tower", "text": "Mang Lõi tín hiệu về trạm trên đồi phía Tây [E].", "done": false}
	if wreck_hatch_cut:
		stage_id = "claim_core"
		return {"id": "claim_core", "text": "Bơi vào khoang tàu đắm thu hồi Lõi tín hiệu [E].", "done": false}
	if has_cutter:
		stage_id = "cut_wreck_hatch"
		return {"id": "cut_wreck_hatch", "text": "Qua vòm đá, dùng Máy cắt [5] mở khoang tàu.", "done": false}
	if has_module:
		if not has_workbench or not has_air_pump:
			stage_id = "build_workshop"
			return {"id": "build_workshop", "text": "Dựng bàn chế tạo và trạm bơm khí [B].", "done": false}
		stage_id = "craft_cutter"
		return {"id": "craft_cutter", "text": "Mở Bàn chế tạo [E] để ghép Máy cắt cầm tay.", "done": false}
	if not has_shelter_part or not has_chest or not has_campfire:
		stage_id = "build_camp"
		return {"id": "build_camp", "text": "Gom vật liệu trên bờ. Dựng nền, rương và bếp [B].", "done": false}
	stage_id = "salvage_rescue_boat"
	return {"id": "salvage_rescue_boat", "text": "Lấy mô-đun cắt ở xuồng cứu hộ, sâu khoảng 4 m.", "done": false}
