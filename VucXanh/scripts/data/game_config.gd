class_name GameConfig
extends RefCounted

## Centralized gameplay, survival, crafting, and building constants (explicit units).

const BUILD_GRID_SIZE_METERS := 2.4
const FOUNDATION_DECK_Y_OFFSET_METERS := 0.72
const WALL_HEIGHT_METERS := 2.20
const MAX_BAG_WEIGHT_KG_BASE := 20.0
const MAX_BAG_WEIGHT_KG_UPGRADED := 32.0
const CHEST_SLOT_COUNT := 18
const BAG_SLOT_COUNT := 14

# Survival & Pacing (targeted for 2-3 hour exploration + shelter within 15-25 min)
const MAX_HEALTH := 100.0
const MAX_HUNGER := 100.0
const MAX_THIRST := 100.0
const HUNGER_DRAIN_PER_SEC := 0.0085     # ~0.51% / min
const THIRST_DRAIN_PER_SEC := 0.0115     # ~0.69% / min
const STARVATION_HP_LOSS_PER_SEC := 1.4
const DEHYDRATION_HP_LOSS_PER_SEC := 1.8
const BREATH_HOLD_MAX_SECONDS := 28.0    # Surface lungs reserve (distinct from Air Tank!)
const TANK_AIR_BASE_SECONDS := 120.0
const TANK_AIR_MK2_SECONDS := 220.0
const BREATH_REFILL_RATE_MPS := 18.0
const COLLECTOR_BOTTLE_INTERVAL_SECONDS := 55.0
const COLLECTOR_MAX_BOTTLES := 3
const AUTOSAVE_INTERVAL_SECONDS := 90.0

const WATER_SURFACE_Y := 0.0
const FRESHWATER_SPRING_POS := Vector3(-20.5, 1.3, -9.5)
const SIGNAL_TOWER_POS := Vector3(-23.5, 2.3, 1.5)
const RESCUE_BOAT_POS := Vector3(23.5, -4.4, -4.5)
const HERO_WRECK_POS := Vector3(46.8, -7.4, 2.0)

const ITEMS := {
	"driftwood": {"name": "Gỗ trôi", "weight_kg": 0.8, "max_stack": 12, "kind": "resource", "icon": "icon_wood"},
	"stone": {"name": "Đá cuội", "weight_kg": 1.2, "max_stack": 10, "kind": "resource", "icon": "icon_stone"},
	"plant_fiber": {"name": "Sợi dừa", "weight_kg": 0.25, "max_stack": 20, "kind": "resource", "icon": "icon_fiber"},
	"coconut": {"name": "Dừa tươi", "weight_kg": 0.9, "max_stack": 6, "kind": "drink", "thirst": 24.0, "hunger": 14.0, "icon": "icon_coconut"},
	"raw_fish": {"name": "Cá tươi", "weight_kg": 0.6, "max_stack": 8, "kind": "raw", "icon": "icon_raw_fish"},
	"cooked_fish": {"name": "Cá nướng", "weight_kg": 0.5, "max_stack": 8, "kind": "food", "hunger": 38.0, "icon": "icon_cooked_fish"},
	"clean_water": {"name": "Nước sạch", "weight_kg": 0.5, "max_stack": 8, "kind": "drink", "thirst": 42.0, "icon": "icon_water"},
	"copper_scrap": {"name": "Mảnh đồng", "weight_kg": 1.0, "max_stack": 10, "kind": "resource", "icon": "icon_copper"},
	"rubber": {"name": "Cao su", "weight_kg": 0.6, "max_stack": 10, "kind": "resource", "icon": "icon_rubber"},
	"quartz_crystal": {"name": "Thạch anh", "weight_kg": 0.8, "max_stack": 10, "kind": "resource", "icon": "icon_quartz"},
	"coral_sample": {"name": "San hô đỏ", "weight_kg": 0.7, "max_stack": 8, "kind": "resource", "icon": "icon_coral"},
	"cutter_module": {"name": "Mô-đun cắt", "weight_kg": 1.4, "max_stack": 1, "kind": "key", "quest_protected": true, "icon": "icon_module"},
	"signal_core": {"name": "Lõi tín hiệu", "weight_kg": 2.0, "max_stack": 1, "kind": "key", "quest_protected": true, "icon": "icon_core"},
}

const BUILD_ORDER := [
	"foundation", "floor", "wall", "doorway", "roof", "stairs",
	"chest", "campfire", "workbench", "water_collector", "air_pump"
]

const BUILD_PIECES := {
	"foundation": {"name": "Nền gỗ", "category": "structure", "cost": {"driftwood": 3, "stone": 1}},
	"floor": {"name": "Sàn gỗ", "category": "structure", "cost": {"driftwood": 2}},
	"wall": {"name": "Tường gỗ", "category": "structure", "cost": {"driftwood": 2, "plant_fiber": 1}},
	"doorway": {"name": "Khung cửa", "category": "structure", "cost": {"driftwood": 2, "plant_fiber": 1}},
	"roof": {"name": "Mái bạt", "category": "structure", "cost": {"driftwood": 2, "plant_fiber": 2}},
	"stairs": {"name": "Cầu thang", "category": "structure", "cost": {"driftwood": 3}},
	"chest": {"name": "Rương đồ", "category": "station", "cost": {"driftwood": 4, "plant_fiber": 2}},
	"campfire": {"name": "Bếp lửa", "category": "station", "cost": {"driftwood": 3, "stone": 3}},
	"workbench": {"name": "Bàn chế tạo", "category": "station", "cost": {"driftwood": 4, "stone": 2, "copper_scrap": 2}},
	"water_collector": {"name": "Bồn hứng nước", "category": "station", "cost": {"driftwood": 3, "plant_fiber": 2, "rubber": 1}},
	"air_pump": {"name": "Trạm bơm khí tay", "category": "station", "cost": {"driftwood": 3, "stone": 2, "rubber": 1}},
}

const RECIPES := {
	"cook_fish": {
		"name": "Cá nướng", "station": "campfire", "kind": "item", "out_id": "cooked_fish", "out_qty": 1,
		"ingredients": {"raw_fish": 1, "driftwood": 1}, "icon": "icon_cooked_fish",
	},
	"boil_coconut": {
		"name": "Lọc nước dừa", "station": "campfire", "kind": "item", "out_id": "clean_water", "out_qty": 1,
		"ingredients": {"coconut": 1}, "icon": "icon_water",
	},
	"craft_dive_cutter": {
		"name": "Máy cắt cầm tay", "station": "workbench", "kind": "gear", "gear_id": "dive_cutter",
		"ingredients": {"cutter_module": 1, "copper_scrap": 2, "quartz_crystal": 1}, "icon": "icon_cutter",
	},
	"craft_tank_mk2": {
		"name": "Bình khí lớn (+O₂)", "station": "workbench", "kind": "gear", "gear_id": "tank_o2_mk2",
		"ingredients": {"copper_scrap": 3, "rubber": 2}, "icon": "icon_o2",
	},
	"craft_dive_fins": {
		"name": "Chân vịt lặn nhanh", "station": "workbench", "kind": "gear", "gear_id": "dive_fins",
		"ingredients": {"rubber": 2, "plant_fiber": 3}, "icon": "icon_fins",
	},
	"craft_cargo_pack": {
		"name": "Balo mở rộng (+12 kg)", "station": "workbench", "kind": "gear", "gear_id": "cargo_pack",
		"ingredients": {"plant_fiber": 4, "rubber": 2}, "icon": "icon_bag",
	},
	"craft_torch_mk2": {
		"name": "Đèn lặn sáng mạnh", "station": "workbench", "kind": "gear", "gear_id": "dive_torch_mk2",
		"ingredients": {"copper_scrap": 2, "quartz_crystal": 2}, "icon": "icon_torch",
	},
}
