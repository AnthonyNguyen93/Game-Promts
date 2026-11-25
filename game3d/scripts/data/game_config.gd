class_name GameConfig
extends RefCounted

## Single source of truth for VỰC XANH P1 balance constants (with explicit units)
## and visual palette. Keep decoupled from UI and rendering nodes.

const GAME_VERSION := "prototype-p1-0.1"
const WORLD_SEED := 18421
const WORLD_GEN_VERSION := 1
const SAVE_SCHEMA_VERSION := 1

# Isolated from the preserved root 2.5D prototype (abyss_haven_save_v1)
const SAVE_FILE_PATH := "user://vuc_xanh_save_v1.json"
const SAVE_BACKUP_PATH := "user://vuc_xanh_save_v1.bak.json"

# Palette from Section 17.2
const COLOR_SAND_CREAM := Color("#EADFC8")
const COLOR_SHALLOW_TEAL := Color("#3A9E9A")
const COLOR_DEEP_BLUE := Color("#102C3A")
const COLOR_SOFT_GREEN := Color("#69866B")
const COLOR_CORAL_ORANGE := Color("#D98969")
const COLOR_IVORY_WHITE := Color("#F5F1E7")
const COLOR_WARM_ROCK := Color("#7E7A72")
const COLOR_WOOD_LIGHT := Color("#A87C51")
const COLOR_WRECK_HULL := Color("#534842")
const COLOR_WARNING_RED := Color("#D9534F")
const COLOR_SAFE_GREEN := Color("#58B37C")

# World geometry & landmarks (units: meters)
const WATER_SURFACE_Y_METERS: float = 0.0
const PIER_SURFACE_Y_METERS: float = 0.65
const ISLAND_SPAWN_POS := Vector3(-18.0, 2.2, 0.0)
const PIER_START_X_METERS: float = -1.5
const PIER_END_X_METERS: float = 12.5
const PIER_ANCHOR_POS := Vector3(11.5, 1.0, 0.0)
const LAGOON_WRECK_POS := Vector3(44.0, -13.0, 10.0)

# Locomotion (units: m/s, m/s^2, meters)
const WALK_SPEED_MPS: float = 4.6
const SPRINT_SPEED_MPS: float = 6.8
const JUMP_VELOCITY_MPS: float = 5.6
const GRAVITY_MPS2: float = 15.0

const SWIM_SPEED_MPS: float = 3.8
const FAST_SWIM_SPEED_MPS: float = 5.6
const SWIM_VERTICAL_SPEED_MPS: float = 3.2
const SWIM_DRAG_PER_SEC: float = 7.0
const CONSERVATIVE_RETURN_SWIM_MPS: float = 2.6
const PIER_EXIT_BOOST_MPS: float = 4.8

const PLAYER_EYE_HEIGHT_METERS: float = 1.62
const PLAYER_RADIUS_METERS: float = 0.36
const PLAYER_HEIGHT_METERS: float = 1.75
const INTERACT_RANGE_METERS: float = 3.4
const TRAIL_STEP_METERS: float = 1.8

# Survival & Oxygen (units: seconds, HP, stamina)
const MAX_HEALTH: float = 100.0
const MAX_STAMINA: float = 100.0
const BASE_OXYGEN_CAPACITY_SECONDS: float = 360.0 # ~6 minutes normal underwater activity
const BASE_AIR_PER_SECOND: float = 1.0
const ACTIVITY_FACTOR_NORMAL: float = 1.0
const ACTIVITY_FACTOR_FAST_SWIM: float = 1.3
const EQUIPMENT_FACTOR_DEFAULT: float = 1.0

const SURFACE_O2_REFILL_PER_SECOND: float = 60.0
const O2_STARVE_DAMAGE_PER_SECOND: float = 9.0
const SURFACE_HEALTH_RECOVERY_PER_SECOND: float = 4.5
const STAMINA_SPRINT_DRAIN_PER_SECOND: float = 18.0
const STAMINA_FAST_SWIM_DRAIN_PER_SECOND: float = 16.0
const STAMINA_RECOVERY_PER_SECOND: float = 24.0
const RETURN_SAFETY_MARGIN: float = 1.3 # +30% conservative buffer

# P1 Starter Items for look-at interaction test (full inventory/weight arrives in P2)
const STARTER_ITEMS := {
	"coconut": {
		"name": "Dừa tươi",
		"unit": "quả",
		"color": Color("#5C7238"),
		"radius_m": 0.20,
	},
	"driftwood": {
		"name": "Gỗ trôi",
		"unit": "thanh",
		"color": Color("#B68854"),
		"radius_m": 0.24,
	},
	"copper_scrap": {
		"name": "Phế liệu đồng",
		"unit": "mảnh",
		"color": Color("#D98969"),
		"radius_m": 0.22,
	},
	"coral_sample": {
		"name": "Mẫu san hô",
		"unit": "mẫu",
		"color": Color("#E07E77"),
		"radius_m": 0.22,
	},
	"quartz_crystal": {
		"name": "Khoáng thạch rạn",
		"unit": "mảnh",
		"color": Color("#6AD7CB"),
		"radius_m": 0.21,
	},
}
