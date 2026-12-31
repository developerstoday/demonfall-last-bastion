extends Node
## Reliable atomic local save/load system with backup recovery & schema versioning.

const SAVE_PATH := "user://demonfall_save.json"
const BACKUP_PATH := "user://demonfall_save.json.bak"
const SCHEMA_VERSION := 1

var data: Dictionary = {}

func _ready() -> void:
	load_game()

static func default_save() -> Dictionary:
	return {
		"version": SCHEMA_VERSION,
		"soul_crystals": 50,
		"tutorial_done": false,
		"unlocked_towers": ["archer", "fire", "ice"],
		"unlocked_abilities": ["holy_explosion"],
		"unlocked_environments": ["cursed_forest"],
		"tower_upgrades": {
			"archer": {"damage": 0, "range": 0, "speed": 0},
			"fire": {"damage": 0, "range": 0, "speed": 0},
			"ice": {"damage": 0, "range": 0, "speed": 0},
			"cannon": {"damage": 0, "range": 0, "speed": 0},
			"lightning": {"damage": 0, "range": 0, "speed": 0},
			"holy": {"damage": 0, "range": 0, "speed": 0},
		},
		"level_stars": {},        # "1": 3
		"level_best_time": {},    # "1": 95.4
		"highest_level_cleared": 0,
		"endless": {
			"highest_wave": 0,
			"total_kills": 0,
			"high_score": 0,
			"best_time_sec": 0.0,
		},
		"daily": {
			"last_completed_date": "",
			"completed_count": 0,
			"streak": 0,
		},
		"stats": {
			"total_kills": 0,
			"towers_built": 0,
			"towers_upgraded": 0,
			"abilities_cast": 0,
			"bosses_killed": 0,
			"three_star_levels": 0,
			"endless_highest_wave": 0,
			"highest_level_cleared": 0,
			"daily_completed": 0,
		},
		"achievements_claimed": [],
		"settings": {
			"music_volume": 0.72,
			"sfx_volume": 0.85,
			"screen_shake": true,
			"damage_numbers": true,
			"battery_saver": false,
		},
		"cosmetics": [],
		"ads_removed": false,
	}

func load_game(path: String = SAVE_PATH) -> bool:
	var loaded := _read_json(path)
	if loaded.is_empty():
		var bak_path := BACKUP_PATH if path == SAVE_PATH else (path + ".bak")
		loaded = _read_json(bak_path)
	if loaded.is_empty():
		data = default_save()
		return false
	data = _merge_defaults(default_save(), loaded)
	_recompute_derived_stats()
	return true

func save_game(path: String = SAVE_PATH) -> bool:
	_recompute_derived_stats()
	data["version"] = SCHEMA_VERSION
	var json_str := JSON.stringify(data, "\t")
	var tmp_path := path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.close()
	# Backup previous save atomically
	if FileAccess.file_exists(path):
		var old_bytes := FileAccess.get_file_as_bytes(path)
		var bf := FileAccess.open(BACKUP_PATH if path == SAVE_PATH else path + ".bak", FileAccess.WRITE)
		if bf != null:
			bf.store_buffer(old_bytes)
			bf.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(path))
	if err != OK:
		# Direct fallback if rename fails across mounts
		var df := FileAccess.open(path, FileAccess.WRITE)
		if df == null:
			return false
		df.store_string(json_str)
		df.close()
	EventBus.save_completed.emit()
	return true

func reset_progress() -> void:
	var keep_settings: Dictionary = data.get("settings", default_save()["settings"]).duplicate(true)
	data = default_save()
	data["settings"] = keep_settings
	save_game()
	EventBus.crystals_changed.emit(get_crystals())

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parser := JSON.new()
	if parser.parse(txt) != OK:
		return {}
	if typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	return parser.data

func _merge_defaults(defs: Dictionary, loaded: Dictionary) -> Dictionary:
	var out := defs.duplicate(true)
	for k in loaded.keys():
		if out.has(k) and typeof(out[k]) == TYPE_DICTIONARY and typeof(loaded[k]) == TYPE_DICTIONARY:
			out[k] = _merge_defaults(out[k], loaded[k])
		else:
			out[k] = loaded[k]
	return out

func _recompute_derived_stats() -> void:
	var three := 0
	for k in data["level_stars"].keys():
		if int(data["level_stars"][k]) >= 3:
			three += 1
	data["stats"]["three_star_levels"] = three
	data["stats"]["highest_level_cleared"] = int(data["highest_level_cleared"])
	data["stats"]["endless_highest_wave"] = int(data["endless"]["highest_wave"])
	data["stats"]["daily_completed"] = int(data["daily"]["completed_count"])

# === Convenience Accessors ===
func get_crystals() -> int:
	return int(data.get("soul_crystals", 0))

func add_crystals(amount: int) -> void:
	if amount <= 0:
		return
	data["soul_crystals"] = get_crystals() + amount
	EventBus.crystals_changed.emit(get_crystals())

func spend_crystals(amount: int) -> bool:
	if amount <= 0 or get_crystals() < amount:
		return false
	data["soul_crystals"] = get_crystals() - amount
	EventBus.crystals_changed.emit(get_crystals())
	save_game()
	return true

func is_tower_unlocked(tower_id: String) -> bool:
	return tower_id in data["unlocked_towers"]

func unlock_tower(tower_id: String) -> bool:
	if is_tower_unlocked(tower_id):
		return false
	var cost := int(GameData.TOWERS[tower_id]["unlock_cost"])
	if spend_crystals(cost):
		data["unlocked_towers"].append(tower_id)
		save_game()
		return true
	return false

func is_ability_unlocked(ability_id: String) -> bool:
	return ability_id in data["unlocked_abilities"]

func unlock_ability(ability_id: String) -> bool:
	if is_ability_unlocked(ability_id):
		return false
	var cost := int(GameData.ABILITIES[ability_id]["unlock_cost"])
	if spend_crystals(cost):
		data["unlocked_abilities"].append(ability_id)
		save_game()
		return true
	return false

func is_env_unlocked(env_id: String) -> bool:
	if env_id in data["unlocked_environments"]:
		return true
	var edef: Dictionary = GameData.ENVIRONMENTS[env_id]
	if int(data["highest_level_cleared"]) >= int(edef["unlock_after_level"]):
		data["unlocked_environments"].append(env_id)
		return true
	return false

func unlock_env(env_id: String) -> bool:
	if is_env_unlocked(env_id):
		return false
	var cost := int(GameData.ENVIRONMENTS[env_id]["unlock_crystals"])
	if spend_crystals(cost):
		data["unlocked_environments"].append(env_id)
		save_game()
		return true
	return false

func get_tower_armory(tower_id: String) -> Dictionary:
	return data["tower_upgrades"].get(tower_id, {"damage": 0, "range": 0, "speed": 0})

func upgrade_tower_armory(tower_id: String, stat_key: String) -> bool:
	var arm: Dictionary = data["tower_upgrades"][tower_id]
	var cur := int(arm.get(stat_key, 0))
	if cur >= GameData.MAX_ARMORY_LEVEL:
		return false
	var cost := GameData.get_armory_upgrade_cost(cur)
	if spend_crystals(cost):
		arm[stat_key] = cur + 1
		save_game()
		return true
	return false

func get_level_stars(level_num: int) -> int:
	return int(data["level_stars"].get(str(level_num), 0))

func is_level_unlocked(level_num: int) -> bool:
	if level_num <= 1:
		return true
	var env_id: String = GameData.get_level(level_num)["env"]
	return int(data["highest_level_cleared"]) >= level_num - 1 or (is_env_unlocked(env_id) and level_num in [8, 15])

func record_level_victory(level_num: int, stars: int, time_sec: float, crystals_earned: int) -> void:
	var key := str(level_num)
	data["level_stars"][key] = maxi(get_level_stars(level_num), stars)
	var prev_t := float(data["level_best_time"].get(key, 99999.0))
	if time_sec < prev_t:
		data["level_best_time"][key] = snappedf(time_sec, 0.1)
	if level_num > int(data["highest_level_cleared"]):
		data["highest_level_cleared"] = level_num
	if level_num == 1:
		data["tutorial_done"] = true
	if level_num >= 7 and not ("burning_wasteland" in data["unlocked_environments"]):
		data["unlocked_environments"].append("burning_wasteland")
	if level_num >= 14 and not ("frozen_underworld" in data["unlocked_environments"]):
		data["unlocked_environments"].append("frozen_underworld")
	add_crystals(crystals_earned)
	_recompute_derived_stats()
	save_game()

func record_endless_run(wave_survived: int, kills: int, score: int, time_sec: float, crystals_earned: int) -> void:
	var e: Dictionary = data["endless"]
	e["highest_wave"] = maxi(int(e["highest_wave"]), wave_survived)
	e["total_kills"] = int(e["total_kills"]) + kills
	e["high_score"] = maxi(int(e["high_score"]), score)
	if time_sec > float(e["best_time_sec"]):
		e["best_time_sec"] = snappedf(time_sec, 0.1)
	add_crystals(crystals_earned)
	_recompute_derived_stats()
	save_game()

func record_daily_victory(date_str: String, crystals_earned: int) -> void:
	var d: Dictionary = data["daily"]
	if d["last_completed_date"] != date_str:
		d["last_completed_date"] = date_str
		d["completed_count"] = int(d["completed_count"]) + 1
		d["streak"] = int(d["streak"]) + 1
		add_crystals(crystals_earned)
	else:
		add_crystals(int(crystals_earned * 0.25))
	_recompute_derived_stats()
	save_game()

func inc_stat(key: String, delta: int = 1) -> void:
	data["stats"][key] = int(data["stats"].get(key, 0)) + delta

func claim_achievement(ach_id: String) -> int:
	if ach_id in data["achievements_claimed"]:
		return 0
	for a in GameData.ACHIEVEMENTS:
		if a["id"] == ach_id:
			var cur := int(data["stats"].get(a["stat"], 0))
			if cur >= int(a["goal"]):
				data["achievements_claimed"].append(ach_id)
				add_crystals(int(a["reward"]))
				save_game()
				EventBus.achievement_unlocked.emit(ach_id)
				return int(a["reward"])
	return 0

func get_setting(key: String, fallback = null):
	return data["settings"].get(key, fallback)

func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save_game()
	EventBus.settings_changed.emit()
