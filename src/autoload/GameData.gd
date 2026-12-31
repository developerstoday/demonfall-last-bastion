extends Node
## Central balance, entity, level, wave, ability, and progression definitions.

const PLAYFIELD_W := 1280.0
const PLAYFIELD_H := 720.0
const SELL_REFUND_RATIO := 0.75
const MAX_ARMORY_LEVEL := 5
const ARMORY_STEP_PCT := 0.08  # +8% per level (up to +40%)

const ENVIRONMENTS := {
	"cursed_forest": {
		"name": "Cursed Forest",
		"bg": "res://assets/textures/backgrounds/bg_cursed_forest.jpg",
		"music": "music_forest",
		"road_outer": Color(0.18, 0.21, 0.16, 0.96),
		"road_main": Color(0.36, 0.34, 0.28, 0.98),
		"road_hi": Color(0.49, 0.46, 0.37, 0.72),
		"rune_color": Color(0.42, 0.88, 0.72, 0.35),
		"particle_color": Color(0.55, 0.95, 0.75, 0.45),
		"unlock_crystals": 0,
		"unlock_after_level": 0,
		"desc": "Ancient twilight woods overrun by scouts of the underworld rift.",
		"accent": Color(0.42, 0.86, 0.56),
	},
	"burning_wasteland": {
		"name": "Burning Wasteland",
		"bg": "res://assets/textures/backgrounds/bg_burning_wasteland.jpg",
		"music": "music_wasteland",
		"road_outer": Color(0.24, 0.11, 0.08, 0.96),
		"road_main": Color(0.33, 0.25, 0.22, 0.98),
		"road_hi": Color(0.50, 0.36, 0.28, 0.70),
		"rune_color": Color(1.0, 0.48, 0.16, 0.42),
		"particle_color": Color(1.0, 0.56, 0.18, 0.65),
		"unlock_crystals": 120,
		"unlock_after_level": 7,
		"desc": "Cracked obsidian flats scorched by hellfire fissures and brutal siege beasts.",
		"accent": Color(1.0, 0.52, 0.20),
	},
	"frozen_underworld": {
		"name": "Frozen Underworld",
		"bg": "res://assets/textures/backgrounds/bg_frozen_underworld.jpg",
		"music": "music_underworld",
		"road_outer": Color(0.11, 0.20, 0.29, 0.96),
		"road_main": Color(0.32, 0.42, 0.52, 0.98),
		"road_hi": Color(0.56, 0.72, 0.84, 0.72),
		"rune_color": Color(0.46, 0.90, 1.0, 0.45),
		"particle_color": Color(0.84, 0.96, 1.0, 0.65),
		"unlock_crystals": 240,
		"unlock_after_level": 14,
		"desc": "Glacial caverns before the Archfiend's throne where only consecrated steel endures.",
		"accent": Color(0.48, 0.86, 1.0),
	},
}

const TOWER_ORDER := ["archer", "fire", "ice", "cannon", "lightning", "holy"]

const TOWERS := {
	"archer": {
		"name": "Archer Tower",
		"short": "Archer",
		"desc": "Fast arrows, long range, hits flying demons.",
		"damage_type": "physical",
		"unlock_cost": 0,
		"can_hit_flying": true,
		"projectile": "arrow",
		"sfx": "sfx_arrow",
		"color": Color(0.56, 0.82, 0.48),
		"proj_speed": 620.0,
		"armor_pierce": 0.0,
		"boss_mult": 1.0,
		"levels": [
			{"cost": 65,  "damage": 18.0, "range": 195.0, "fire_rate": 1.55, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 95,  "damage": 30.0, "range": 220.0, "fire_rate": 1.90, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 145, "damage": 48.0, "range": 245.0, "fire_rate": 2.35, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
		],
	},
	"fire": {
		"name": "Fire Tower",
		"short": "Fire",
		"desc": "AoE flame bolts that burn enemies over time.",
		"damage_type": "fire",
		"unlock_cost": 0,
		"can_hit_flying": true,
		"projectile": "fireball",
		"sfx": "sfx_fire",
		"color": Color(1.0, 0.52, 0.20),
		"proj_speed": 390.0,
		"armor_pierce": 0.25,
		"boss_mult": 1.0,
		"levels": [
			{"cost": 90,  "damage": 20.0, "range": 165.0, "fire_rate": 0.90, "splash": 56.0, "burn_dps": 8.0,  "burn_dur": 3.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 125, "damage": 34.0, "range": 182.0, "fire_rate": 1.05, "splash": 68.0, "burn_dps": 14.0, "burn_dur": 3.5, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 180, "damage": 54.0, "range": 200.0, "fire_rate": 1.22, "splash": 82.0, "burn_dps": 23.0, "burn_dur": 4.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
		],
	},
	"ice": {
		"name": "Ice Tower",
		"short": "Ice",
		"desc": "Chills & slows hordes; freezes weaker demons.",
		"damage_type": "ice",
		"unlock_cost": 0,
		"can_hit_flying": true,
		"projectile": "ice",
		"sfx": "sfx_ice",
		"color": Color(0.42, 0.86, 1.0),
		"proj_speed": 460.0,
		"armor_pierce": 0.30,
		"boss_mult": 1.0,
		"levels": [
			{"cost": 80,  "damage": 14.0, "range": 170.0, "fire_rate": 0.95, "splash": 58.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.38, "slow_dur": 2.4, "freeze_chance": 0.22, "chains": 0},
			{"cost": 115, "damage": 24.0, "range": 188.0, "fire_rate": 1.10, "splash": 72.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.48, "slow_dur": 2.8, "freeze_chance": 0.32, "chains": 0},
			{"cost": 165, "damage": 38.0, "range": 206.0, "fire_rate": 1.28, "splash": 86.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.56, "slow_dur": 3.2, "freeze_chance": 0.42, "chains": 0},
		],
	},
	"cannon": {
		"name": "Cannon Tower",
		"short": "Cannon",
		"desc": "Heavy explosive splash vs ground packs.",
		"damage_type": "physical",
		"unlock_cost": 40,
		"can_hit_flying": false,
		"projectile": "cannon",
		"sfx": "sfx_cannon",
		"color": Color(0.86, 0.72, 0.42),
		"proj_speed": 310.0,
		"armor_pierce": 0.20,
		"boss_mult": 1.05,
		"levels": [
			{"cost": 110, "damage": 52.0,  "range": 185.0, "fire_rate": 0.54, "splash": 78.0,  "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 150, "damage": 84.0,  "range": 205.0, "fire_rate": 0.62, "splash": 94.0,  "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 215, "damage": 132.0, "range": 225.0, "fire_rate": 0.72, "splash": 112.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
		],
	},
	"lightning": {
		"name": "Lightning Tower",
		"short": "Lightning",
		"desc": "Chains armor-piercing arcs through demons & air.",
		"damage_type": "lightning",
		"unlock_cost": 75,
		"can_hit_flying": true,
		"projectile": "lightning",
		"sfx": "sfx_lightning",
		"color": Color(0.66, 0.58, 1.0),
		"proj_speed": 9999.0,
		"armor_pierce": 0.85,
		"boss_mult": 1.0,
		"levels": [
			{"cost": 120, "damage": 38.0, "range": 188.0, "fire_rate": 0.82, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 3},
			{"cost": 165, "damage": 62.0, "range": 210.0, "fire_rate": 0.94, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 4},
			{"cost": 235, "damage": 94.0, "range": 235.0, "fire_rate": 1.08, "splash": 0.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 5},
		],
	},
	"holy": {
		"name": "Holy Tower",
		"short": "Holy",
		"desc": "Divine magic; devastating vs Shadows & Bosses.",
		"damage_type": "holy",
		"unlock_cost": 110,
		"can_hit_flying": true,
		"projectile": "holy",
		"sfx": "sfx_holy",
		"color": Color(1.0, 0.86, 0.36),
		"proj_speed": 540.0,
		"armor_pierce": 0.75,
		"boss_mult": 1.45,
		"levels": [
			{"cost": 135, "damage": 58.0,  "range": 210.0, "fire_rate": 0.88, "splash": 32.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 185, "damage": 94.0,  "range": 232.0, "fire_rate": 1.02, "splash": 42.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
			{"cost": 260, "damage": 148.0, "range": 258.0, "fire_rate": 1.16, "splash": 54.0, "burn_dps": 0.0, "burn_dur": 0.0, "slow_pct": 0.0, "slow_dur": 0.0, "freeze_chance": 0.0, "chains": 0},
		],
	},
}

const ENEMIES := {
	"imp": {
		"name": "Imp", "sprite": "imp", "size": 46.0,
		"hp": 42.0, "speed": 98.0, "armor": 0.0, "phys_resist": 0.0, "magic_resist": 0.0,
		"gold": 9, "crystals": 1, "damage": 1, "is_flying": false, "is_shadow": false, "is_boss": false, "is_healer": false, "freezable": true,
	},
	"skeleton": {
		"name": "Skeleton Warrior", "sprite": "skeleton", "size": 52.0,
		"hp": 88.0, "speed": 68.0, "armor": 6.0, "phys_resist": 0.05, "magic_resist": 0.0,
		"gold": 13, "crystals": 1, "damage": 1, "is_flying": false, "is_shadow": false, "is_boss": false, "is_healer": false, "freezable": true,
	},
	"hell_hound": {
		"name": "Hell Hound", "sprite": "hell_hound", "size": 50.0,
		"hp": 68.0, "speed": 138.0, "armor": 2.0, "phys_resist": 0.0, "magic_resist": 0.1,
		"gold": 14, "crystals": 1, "damage": 1, "is_flying": false, "is_shadow": false, "is_boss": false, "is_healer": false, "freezable": true,
	},
	"armored_brute": {
		"name": "Armored Brute", "sprite": "armored_brute", "size": 62.0,
		"hp": 265.0, "speed": 46.0, "armor": 24.0, "phys_resist": 0.25, "magic_resist": -0.1,
		"gold": 26, "crystals": 2, "damage": 2, "is_flying": false, "is_shadow": false, "is_boss": false, "is_healer": false, "freezable": false,
	},
	"shadow_demon": {
		"name": "Shadow Demon", "sprite": "shadow_demon", "size": 54.0,
		"hp": 150.0, "speed": 84.0, "armor": 4.0, "phys_resist": 0.55, "magic_resist": 0.0,
		"gold": 24, "crystals": 2, "damage": 2, "is_flying": false, "is_shadow": true, "is_boss": false, "is_healer": false, "freezable": true,
	},
	"flying_demon": {
		"name": "Flying Demon", "sprite": "flying_demon", "size": 56.0,
		"hp": 118.0, "speed": 94.0, "armor": 4.0, "phys_resist": 0.0, "magic_resist": 0.0,
		"gold": 22, "crystals": 2, "damage": 2, "is_flying": true, "is_shadow": false, "is_boss": false, "is_healer": false, "freezable": true,
	},
	"demon_priest": {
		"name": "Demon Priest", "sprite": "demon_priest", "size": 54.0,
		"hp": 135.0, "speed": 62.0, "armor": 6.0, "phys_resist": 0.05, "magic_resist": 0.25,
		"gold": 28, "crystals": 3, "damage": 2, "is_flying": false, "is_shadow": false, "is_boss": false, "is_healer": true, "freezable": true,
	},
	"boss_forest": {
		"name": "Baelor the Dread", "sprite": "boss_forest", "size": 88.0,
		"hp": 1450.0, "speed": 42.0, "armor": 20.0, "phys_resist": 0.20, "magic_resist": 0.10,
		"gold": 120, "crystals": 35, "damage": 6, "is_flying": false, "is_shadow": false, "is_boss": true, "is_healer": false, "freezable": false,
		"special": "summon_imps",
	},
	"boss_wasteland": {
		"name": "Ignis Doomlord", "sprite": "boss_wasteland", "size": 92.0,
		"hp": 2550.0, "speed": 44.0, "armor": 28.0, "phys_resist": 0.25, "magic_resist": 0.15,
		"gold": 160, "crystals": 50, "damage": 8, "is_flying": false, "is_shadow": false, "is_boss": true, "is_healer": false, "freezable": false,
		"special": "infernal_shield",
	},
	"boss_frozen": {
		"name": "Glacius Archfiend", "sprite": "boss_frozen", "size": 94.0,
		"hp": 3250.0, "speed": 42.0, "armor": 32.0, "phys_resist": 0.25, "magic_resist": 0.20,
		"gold": 190, "crystals": 60, "damage": 8, "is_flying": false, "is_shadow": false, "is_boss": true, "is_healer": false, "freezable": false,
		"special": "frost_heal",
	},
	"infernal_boss": {
		"name": "Malakor, Lord of Demonfall", "sprite": "infernal_boss", "size": 100.0,
		"hp": 4400.0, "speed": 40.0, "armor": 35.0, "phys_resist": 0.30, "magic_resist": 0.20,
		"gold": 250, "crystals": 100, "damage": 12, "is_flying": false, "is_shadow": true, "is_boss": true, "is_healer": false, "freezable": false,
		"special": "apocalypse_slam",
	},
}

const ABILITY_ORDER := ["holy_explosion", "time_freeze", "meteor_strike"]

const ABILITIES := {
	"holy_explosion": {
		"name": "Holy Explosion",
		"icon": "res://assets/textures/ui/ability_holy.png",
		"desc": "Blasts demons in an area with radiant damage.",
		"cooldown": 16.0,
		"radius": 135.0,
		"damage": 145.0,
		"duration": 0.0,
		"unlock_cost": 0,
		"targeted": true,
		"sfx": "sfx_ability_holy",
		"color": Color(1.0, 0.88, 0.40),
	},
	"time_freeze": {
		"name": "Time Freeze",
		"icon": "res://assets/textures/ui/ability_freeze.png",
		"desc": "Halts all demons across the battlefield for 4.5s.",
		"cooldown": 26.0,
		"radius": 2000.0,
		"damage": 20.0,
		"duration": 4.5,
		"unlock_cost": 35,
		"targeted": false,
		"sfx": "sfx_ability_freeze",
		"color": Color(0.42, 0.88, 1.0),
	},
	"meteor_strike": {
		"name": "Meteor Strike",
		"icon": "res://assets/textures/ui/ability_meteor.png",
		"desc": "Calls down a blazing meteor for massive AoE fire damage.",
		"cooldown": 34.0,
		"radius": 155.0,
		"damage": 380.0,
		"duration": 0.0,
		"unlock_cost": 65,
		"targeted": true,
		"sfx": "sfx_ability_meteor",
		"color": Color(1.0, 0.42, 0.16),
	},
}

const ACHIEVEMENTS := [
	{"id": "first_blood", "title": "First Blood", "desc": "Defeat your first demon.", "goal": 1, "stat": "total_kills", "reward": 15},
	{"id": "slayer_100", "title": "Bastion Guard", "desc": "Defeat 100 demons.", "goal": 100, "stat": "total_kills", "reward": 40},
	{"id": "slayer_500", "title": "Demon Hunter", "desc": "Defeat 500 demons.", "goal": 500, "stat": "total_kills", "reward": 90},
	{"id": "builder_10", "title": "Tower Architect", "desc": "Construct 10 towers.", "goal": 10, "stat": "towers_built", "reward": 25},
	{"id": "builder_50", "title": "Master Engineer", "desc": "Construct 50 towers.", "goal": 50, "stat": "towers_built", "reward": 65},
	{"id": "upgrader_15", "title": "Forged in Fire", "desc": "Upgrade towers 15 times.", "goal": 15, "stat": "towers_upgraded", "reward": 35},
	{"id": "ability_10", "title": "Arcane Commander", "desc": "Cast 10 commander abilities.", "goal": 10, "stat": "abilities_cast", "reward": 35},
	{"id": "forest_clear", "title": "Forest Warden", "desc": "Clear Level 7: Baelor the Dread.", "goal": 7, "stat": "highest_level_cleared", "reward": 60},
	{"id": "waste_clear", "title": "Ash Conqueror", "desc": "Clear Level 14: Ignis Doomlord.", "goal": 14, "stat": "highest_level_cleared", "reward": 90},
	{"id": "frozen_clear", "title": "Savior of the Realm", "desc": "Clear Level 20: Malakor.", "goal": 20, "stat": "highest_level_cleared", "reward": 160},
	{"id": "boss_slayer", "title": "Boss Slayer", "desc": "Defeat 3 demon bosses.", "goal": 3, "stat": "bosses_killed", "reward": 75},
	{"id": "flawless_1", "title": "Untouched Wall", "desc": "Earn 3 stars on any level.", "goal": 1, "stat": "three_star_levels", "reward": 30},
	{"id": "flawless_10", "title": "Iron Bastion", "desc": "Earn 3 stars on 10 levels.", "goal": 10, "stat": "three_star_levels", "reward": 100},
	{"id": "endless_10", "title": "Hold the Line", "desc": "Survive Wave 10 in Endless.", "goal": 10, "stat": "endless_highest_wave", "reward": 65},
	{"id": "endless_20", "title": "Eternal Sentinel", "desc": "Survive Wave 20 in Endless.", "goal": 20, "stat": "endless_highest_wave", "reward": 140},
	{"id": "daily_1", "title": "Daily Vigil", "desc": "Complete a Daily Challenge.", "goal": 1, "stat": "daily_completed", "reward": 50},
]

# 6 clean, visually distinct meandering path templates (all verified >=48px pad clearance & safe HUD margins!)
const PATH_TEMPLATES := [
	# 0: Gentle S-curve (Tutorial / classic)
	{
		"waypoints": [Vector2(80, 260), Vector2(360, 260), Vector2(460, 430), Vector2(820, 430), Vector2(920, 240), Vector2(1180, 240)],
		"pads": [Vector2(215, 175), Vector2(215, 345), Vector2(335, 385), Vector2(545, 330), Vector2(640, 520), Vector2(760, 330), Vector2(915, 385), Vector2(1045, 155), Vector2(1045, 340)],
	},
	# 1: Wide U-bend canyon
	{
		"waypoints": [Vector2(80, 180), Vector2(960, 180), Vector2(1020, 340), Vector2(280, 340), Vector2(240, 505), Vector2(1180, 505)],
		"pads": [Vector2(250, 260), Vector2(480, 260), Vector2(710, 260), Vector2(900, 260), Vector2(410, 422), Vector2(640, 422), Vector2(870, 422), Vector2(1060, 422), Vector2(1110, 240), Vector2(140, 385)],
	},
	# 2: Twin Hairpin Serpent
	{
		"waypoints": [Vector2(80, 470), Vector2(290, 470), Vector2(290, 195), Vector2(600, 195), Vector2(600, 485), Vector2(920, 485), Vector2(920, 200), Vector2(1180, 200)],
		"pads": [Vector2(180, 360), Vector2(180, 215), Vector2(445, 310), Vector2(445, 420), Vector2(445, 118), Vector2(760, 355), Vector2(760, 215), Vector2(1055, 310), Vector2(1055, 440), Vector2(760, 562)],
	},
	# 3: Central Citadel Loop
	{
		"waypoints": [Vector2(80, 340), Vector2(270, 340), Vector2(360, 180), Vector2(900, 180), Vector2(960, 495), Vector2(430, 495), Vector2(430, 340), Vector2(1180, 340)],
		"pads": [Vector2(180, 240), Vector2(180, 440), Vector2(540, 260), Vector2(720, 260), Vector2(860, 415), Vector2(675, 415), Vector2(535, 415), Vector2(1065, 235), Vector2(1065, 455), Vector2(310, 490)],
	},
	# 4: Diagonal Zigzag Pass
	{
		"waypoints": [Vector2(80, 165), Vector2(420, 165), Vector2(240, 485), Vector2(670, 485), Vector2(560, 175), Vector2(960, 175), Vector2(860, 475), Vector2(1180, 475)],
		"pads": [Vector2(210, 260), Vector2(455, 365), Vector2(455, 560), Vector2(755, 350), Vector2(755, 255), Vector2(1065, 295), Vector2(1065, 385), Vector2(640, 118), Vector2(130, 455)],
	},
	# 5: Boss Arena Gauntlet
	{
		"waypoints": [Vector2(80, 340), Vector2(240, 340), Vector2(240, 170), Vector2(640, 170), Vector2(640, 505), Vector2(980, 505), Vector2(980, 210), Vector2(1180, 210)],
		"pads": [Vector2(145, 240), Vector2(355, 270), Vector2(505, 270), Vector2(505, 415), Vector2(340, 445), Vector2(785, 390), Vector2(785, 255), Vector2(870, 130), Vector2(1090, 340), Vector2(1090, 455), Vector2(790, 570)],
	},
]

const LEVEL_NAMES := [
	"Whispering Gate", "Mossy Hollow", "Bramble Crossroads", "Moonlit Shrine", "Goblin Gulch", "Cryptwood March", "Baelor's Clearing",
	"Cinder Approach", "Obsidian Ridge", "Ashen Trench", "Ember Cauldron", "Slagbridge Keep", "Brimstone Steps", "Ignis' Throne",
	"Frostmouth Pass", "Rimeveil Cavern", "Shiverbone Rift", "Glacius' Sanctum", "Abyssal Glacier", "The Last Bastion",
]

var _levels_cache: Array = []

func _ready() -> void:
	_build_levels()

func get_levels() -> Array:
	if _levels_cache.is_empty():
		_build_levels()
	return _levels_cache

func get_level(level_num: int) -> Dictionary:
	var lvls := get_levels()
	var idx := clampi(level_num - 1, 0, lvls.size() - 1)
	return lvls[idx]

func _build_levels() -> void:
	_levels_cache.clear()
	for i in range(20):
		var num := i + 1
		var env_id := "cursed_forest" if num <= 7 else ("burning_wasteland" if num <= 14 else "frozen_underworld")
		var tmpl: Dictionary = PATH_TEMPLATES[i % PATH_TEMPLATES.size()]
		var wave_count := 4 + int(floor(float(i) / 3.0))  # L1:4 ... L20:10
		if num in [7, 14, 18, 20]:
			wave_count = maxi(wave_count, 7 if num < 20 else 9)
		var start_gold := 240 + i * 18
		var crystal_reward := 25 + i * 7
		var boss_id := ""
		if num == 7: boss_id = "boss_forest"
		elif num == 14: boss_id = "boss_wasteland"
		elif num == 18: boss_id = "boss_frozen"
		elif num == 20: boss_id = "infernal_boss"
		var map_pos := _compute_campaign_pin(num)
		var waves := _generate_campaign_waves(num, wave_count, boss_id)
		_levels_cache.append({
			"number": num,
			"name": LEVEL_NAMES[i],
			"env": env_id,
			"waypoints": tmpl["waypoints"].duplicate(),
			"pads": tmpl["pads"].duplicate(),
			"start_gold": start_gold,
			"lives": 20,
			"crystal_reward": crystal_reward,
			"boss_id": boss_id,
			"waves": waves,
			"map_pos": map_pos,
			"is_tutorial": (num == 1),
		})

func _compute_campaign_pin(num: int) -> Vector2:
	# Normalized 0..1 across Campaign Map art (Forest left, Wasteland center, Frozen right)
	if num <= 7:
		var t := float(num - 1) / 6.0
		var y_off: float = [0.76, 0.58, 0.42, 0.62, 0.32, 0.48, 0.28][num - 1]
		return Vector2(0.08 + t * 0.24, y_off)
	elif num <= 14:
		var idx := num - 8
		var t := float(idx) / 6.0
		var y_off: float = [0.72, 0.52, 0.36, 0.58, 0.42, 0.28, 0.20][idx]
		return Vector2(0.38 + t * 0.25, y_off)
	else:
		var idx := num - 15
		var t := float(idx) / 5.0
		var y_off: float = [0.74, 0.56, 0.40, 0.54, 0.34, 0.22][idx]
		return Vector2(0.70 + t * 0.23, y_off)

func _generate_campaign_waves(level_num: int, wave_count: int, boss_id: String) -> Array:
	var waves: Array = []
	var hp_scale := 1.0 + float(level_num - 1) * 0.14
	for w in range(wave_count):
		var groups: Array = []
		var w_scale := hp_scale * (1.0 + float(w) * 0.10)
		var base_count := 6 + int(level_num * 0.8) + w * 2
		if level_num == 1:
			if w == 0:
				groups.append({"type": "imp", "count": 5, "interval": 1.35, "hp_mult": 0.85, "delay": 0.0})
			elif w == 1:
				groups.append({"type": "imp", "count": 7, "interval": 1.05, "hp_mult": 0.90, "delay": 0.0})
			elif w == 2:
				groups.append({"type": "skeleton", "count": 4, "interval": 1.45, "hp_mult": 0.92, "delay": 0.0})
				groups.append({"type": "imp", "count": 4, "interval": 1.0, "hp_mult": 0.95, "delay": 3.5})
			else:
				groups.append({"type": "skeleton", "count": 5, "interval": 1.25, "hp_mult": 1.0, "delay": 0.0})
				groups.append({"type": "hell_hound", "count": 3, "interval": 1.15, "hp_mult": 0.95, "delay": 3.0})
		else:
			# Progressively introduce all 8 species
			groups.append({"type": "imp" if w % 2 == 0 else "skeleton", "count": maxi(4, base_count - 2), "interval": maxf(0.52, 1.15 - level_num * 0.025), "hp_mult": w_scale, "delay": 0.0})
			if level_num >= 2 and (w >= 1 or level_num >= 5):
				groups.append({"type": "hell_hound", "count": 2 + int(w * 0.7) + (level_num / 6), "interval": 0.9, "hp_mult": w_scale, "delay": 2.6})
			if level_num >= 4 and w >= 1:
				groups.append({"type": "armored_brute", "count": 1 + int((w + level_num * 0.25) / 2.2), "interval": 2.1, "hp_mult": w_scale, "delay": 3.2})
			if level_num >= 6 and w >= 2:
				groups.append({"type": "shadow_demon", "count": 2 + int(w * 0.6), "interval": 1.35, "hp_mult": w_scale, "delay": 4.2})
			if level_num >= 8 and w >= 1:
				groups.append({"type": "flying_demon", "count": 2 + int(w * 0.8), "interval": 1.2, "hp_mult": w_scale, "delay": 3.6})
			if level_num >= 10 and w >= 2:
				groups.append({"type": "demon_priest", "count": 1 + int(w / 3), "interval": 2.6, "hp_mult": w_scale, "delay": 4.8})
		if w == wave_count - 1 and boss_id != "":
			groups.append({"type": boss_id, "count": 1, "interval": 1.0, "hp_mult": 1.0 + maxf(0.0, float(level_num - 7)) * 0.03, "delay": 3.0})
		waves.append({
			"groups": groups,
			"early_bonus": 20 + w * 6,
			"countdown": 14.0 if w == 0 else 11.0,
		})
	return waves

func generate_endless_wave(wave_num: int) -> Dictionary:
	var scale := 1.0 + float(wave_num - 1) * 0.16 + pow(maxf(0.0, float(wave_num - 10)), 1.25) * 0.05
	var groups: Array = []
	var count := 6 + wave_num * 2
	groups.append({"type": "imp" if wave_num % 3 == 0 else "skeleton", "count": mini(28, count), "interval": maxf(0.38, 1.05 - wave_num * 0.025), "hp_mult": scale, "delay": 0.0})
	if wave_num >= 2:
		groups.append({"type": "hell_hound", "count": mini(14, 2 + wave_num), "interval": 0.72, "hp_mult": scale, "delay": 2.0})
	if wave_num >= 3:
		groups.append({"type": "armored_brute", "count": mini(10, 1 + wave_num / 2), "interval": 1.9, "hp_mult": scale, "delay": 2.8})
	if wave_num >= 4:
		groups.append({"type": "flying_demon", "count": mini(12, 2 + wave_num / 2), "interval": 1.05, "hp_mult": scale, "delay": 3.2})
	if wave_num >= 5:
		groups.append({"type": "shadow_demon", "count": mini(12, 2 + wave_num / 2), "interval": 1.15, "hp_mult": scale, "delay": 3.8})
	if wave_num >= 6:
		groups.append({"type": "demon_priest", "count": mini(6, 1 + wave_num / 4), "interval": 2.4, "hp_mult": scale, "delay": 4.2})
	if wave_num % 5 == 0:
		var bosses := ["boss_forest", "boss_wasteland", "boss_frozen", "infernal_boss"]
		var bid: String = bosses[((wave_num / 5) - 1) % bosses.size()]
		groups.append({"type": bid, "count": 1, "interval": 1.0, "hp_mult": scale * 0.72, "delay": 3.5})
	return {"groups": groups, "early_bonus": 25 + wave_num * 5, "countdown": 10.0}

func get_daily_challenge(date_str: String = "") -> Dictionary:
	if date_str.is_empty():
		var d := Time.get_date_dict_from_system(true)
		date_str = "%04d-%02d-%02d" % [d.year, d.month, d.day]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date_str)
	var env_keys := ENVIRONMENTS.keys()
	var env_id: String = env_keys[rng.randi_range(0, env_keys.size() - 1)]
	var tmpl: Dictionary = PATH_TEMPLATES[rng.randi_range(0, PATH_TEMPLATES.size() - 1)]
	var modifiers := [
		{"name": "Swift Legion", "desc": "Demons move +22% faster. Reward +20% Gold."},
		{"name": "Iron Vanguard", "desc": "Demons gain +10 Armor. Reward +100% Soul Crystals."},
		{"name": "Arcane Surge", "desc": "Ability cooldowns -25%. Tougher waves."},
		{"name": "Scarcity", "desc": "Start with less Gold but high bounties."},
	]
	var mod: Dictionary = modifiers[rng.randi_range(0, modifiers.size() - 1)]
	var wave_count := 6
	var waves: Array = []
	for w in range(wave_count):
		var sc := 1.4 + float(w) * 0.25 + (0.2 if mod.name == "Arcane Surge" else 0.0)
		var g: Array = [
			{"type": ["imp", "skeleton", "hell_hound"][rng.randi_range(0, 2)], "count": 7 + w * 2, "interval": 0.85, "hp_mult": sc, "delay": 0.0},
			{"type": ["armored_brute", "shadow_demon", "flying_demon"][rng.randi_range(0, 2)], "count": 2 + w, "interval": 1.35, "hp_mult": sc, "delay": 2.5},
		]
		if w >= 3:
			g.append({"type": "demon_priest", "count": 1 + (w / 4), "interval": 2.2, "hp_mult": sc, "delay": 4.0})
		if w == wave_count - 1:
			g.append({"type": ["boss_forest", "boss_wasteland", "boss_frozen"][rng.randi_range(0, 2)], "count": 1, "interval": 1.0, "hp_mult": 1.05, "delay": 3.0})
		waves.append({"groups": g, "early_bonus": 30 + w * 8, "countdown": 12.0})
	return {
		"date": date_str,
		"number": 0,
		"name": "Daily Trial • %s" % date_str,
		"env": env_id,
		"modifier": mod,
		"waypoints": tmpl["waypoints"].duplicate(),
		"pads": tmpl["pads"].duplicate(),
		"start_gold": 280 if mod.name == "Scarcity" else 360,
		"lives": 15,
		"crystal_reward": 95 if mod.name == "Iron Vanguard" else 65,
		"boss_id": "boss_wasteland",
		"waves": waves,
		"is_tutorial": false,
		"is_daily": true,
	}

func get_tower_stats(tower_id: String, level: int, armory_levels: Dictionary = {}) -> Dictionary:
	var tdef: Dictionary = TOWERS[tower_id]
	var lv: Dictionary = tdef["levels"][clampi(level - 1, 0, 2)].duplicate()
	var dmg_lv := int(armory_levels.get("damage", 0))
	var rng_lv := int(armory_levels.get("range", 0))
	var spd_lv := int(armory_levels.get("speed", 0))
	lv["damage"] = lv["damage"] * (1.0 + dmg_lv * ARMORY_STEP_PCT)
	lv["burn_dps"] = lv["burn_dps"] * (1.0 + dmg_lv * ARMORY_STEP_PCT)
	lv["range"] = lv["range"] * (1.0 + rng_lv * 0.05)
	lv["fire_rate"] = lv["fire_rate"] * (1.0 + spd_lv * 0.06)
	return lv

func get_armory_upgrade_cost(current_lv: int) -> int:
	return 35 + current_lv * 40
