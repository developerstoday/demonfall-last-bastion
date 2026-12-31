extends Node
## Controls wave countdowns, early wave call bonus, spawning schedules, wave preview,
## and Endless Survival wave progression.
class_name WaveManager

var waves: Array = []
var is_endless: bool = false
var current_wave_idx: int = -1  # 0-based active/last started wave
var total_waves: int = 1
var waiting_for_next: bool = true
var countdown: float = 12.0
var all_waves_started: bool = false

var _active_spawners: Array = []  # [{"type", "remaining", "interval", "hp_mult", "timer"}]
var _battle: Node = null

func setup(wave_list: Array, endless: bool, battle_ref: Node) -> void:
	waves = wave_list.duplicate(true)
	is_endless = endless
	_battle = battle_ref
	current_wave_idx = -1
	total_waves = 999 if endless else waves.size()
	waiting_for_next = true
	all_waves_started = false
	_active_spawners.clear()
	countdown = float(waves[0]["countdown"]) if waves.size() > 0 else 10.0
	_emit_preview()

func get_display_wave() -> int:
	return maxi(1, current_wave_idx + 1)

func get_pending_spawn_count() -> int:
	var n := 0
	for sp in _active_spawners:
		n += int(sp["remaining"])
	return n

func get_next_wave_preview() -> Dictionary:
	var next_idx := current_wave_idx + 1
	var wdef: Dictionary = _peek_wave(next_idx)
	if wdef.is_empty():
		return {}
	var counts: Dictionary = {}
	var has_boss := false
	for g in wdef["groups"]:
		var t: String = str(g["type"])
		counts[t] = int(counts.get(t, 0)) + int(g["count"])
		if bool(GameData.ENEMIES[t]["is_boss"]):
			has_boss = true
	return {
		"wave_num": next_idx + 1,
		"counts": counts,
		"has_boss": has_boss,
		"bonus": int(wdef["early_bonus"]),
	}

func _peek_wave(idx: int) -> Dictionary:
	if is_endless:
		return GameData.generate_endless_wave(idx + 1)
	if idx >= 0 and idx < waves.size():
		return waves[idx]
	return {}

func _emit_preview() -> void:
	var prev := get_next_wave_preview()
	if not prev.is_empty():
		EventBus.wave_preview_ready.emit(prev, countdown)

func call_wave_early() -> int:
	if not waiting_for_next or all_waves_started:
		return 0
	var bonus := 0
	if current_wave_idx >= 0 and countdown > 0.5:
		var prev := get_next_wave_preview()
		bonus = int(round(float(prev.get("bonus", 15)) * clampf(countdown / 10.0, 0.35, 1.0)))
	_start_next_wave()
	return bonus

func _start_next_wave() -> void:
	current_wave_idx += 1
	var wdef := _peek_wave(current_wave_idx)
	if wdef.is_empty():
		all_waves_started = true
		waiting_for_next = false
		return
	waiting_for_next = false
	for g in wdef["groups"]:
		_active_spawners.append({
			"type": str(g["type"]),
			"remaining": int(g["count"]),
			"interval": float(g["interval"]),
			"hp_mult": float(g["hp_mult"]),
			"timer": float(g.get("delay", 0.0)),
		})
	AudioManager.play_sfx("sfx_wave_start", 0.03, -4.0)
	EventBus.wave_changed.emit(current_wave_idx + 1, total_waves)
	if not is_endless and current_wave_idx + 1 >= waves.size():
		all_waves_started = true

func step(delta: float, alive_enemies_count: int) -> void:
	# Spawn active wave units
	var done_indices: Array = []
	for i in range(_active_spawners.size()):
		var sp: Dictionary = _active_spawners[i]
		sp["timer"] = float(sp["timer"]) - delta
		if float(sp["timer"]) <= 0.0 and int(sp["remaining"]) > 0:
			sp["remaining"] = int(sp["remaining"]) - 1
			sp["timer"] = float(sp["interval"])
			if _battle != null:
				_battle.spawn_enemy(str(sp["type"]), float(sp["hp_mult"]))
		if int(sp["remaining"]) <= 0:
			done_indices.append(i)
	for j in range(done_indices.size() - 1, -1, -1):
		_active_spawners.remove_at(done_indices[j])

	# Wave transition countdown
	if not waiting_for_next and _active_spawners.is_empty() and not all_waves_started:
		# Advance countdown once wave spawns finish or screen clears
		var wdef := _peek_wave(current_wave_idx + 1)
		if not wdef.is_empty():
			waiting_for_next = true
			countdown = float(wdef["countdown"]) if alive_enemies_count == 0 else 18.0
			_emit_preview()
	elif waiting_for_next and not all_waves_started:
		countdown -= delta
		EventBus.wave_preview_ready.emit(get_next_wave_preview(), maxf(0.0, countdown))
		if countdown <= 0.0:
			_start_next_wave()
