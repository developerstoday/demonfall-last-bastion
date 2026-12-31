extends Node2D
## Demon enemy unit with animated sprite frames, status effects, armor/resistances,
## Demon Priest healing aura, Flying Demon elevation, and Boss special abilities.
class_name Enemy

var enemy_id: String = "imp"
var display_name: String = "Imp"
var max_hp: float = 40.0
var hp: float = 40.0
var base_speed: float = 90.0
var armor: float = 0.0
var phys_resist: float = 0.0
var magic_resist: float = 0.0
var gold_reward: int = 8
var crystal_reward: int = 1
var bastion_damage: int = 1
var is_flying: bool = false
var is_shadow: bool = false
var is_boss: bool = false
var is_healer: bool = false
var freezable: bool = true
var special_ability: String = ""

var alive: bool = false
var waypoints: Array = []
var waypoint_idx: int = 1
var path_progress: float = 0.0
var total_path_len: float = 1.0
var traveled_dist: float = 0.0
var shield_hp: float = 0.0

# Status effects
var burn_dps: float = 0.0
var burn_timer: float = 0.0
var slow_pct: float = 0.0
var slow_timer: float = 0.0
var freeze_timer: float = 0.0
var hit_flash: float = 0.0
var speed_modifier: float = 1.0

var _sprite: Sprite2D
var _shadow: Sprite2D
var _frames: Array[Texture2D] = []
var _anim_t: float = 0.0
var _frame_idx: int = 0
var _heal_cd: float = 3.5
var _special_cd: float = 8.0
var _sprite_size: float = 48.0
var _battle: Node = null

func _ready() -> void:
	_shadow = Sprite2D.new()
	_shadow.texture = load("res://assets/textures/vfx/glow_soft.png")
	_shadow.modulate = Color(0.0, 0.0, 0.0, 0.45)
	add_child(_shadow)

	_sprite = Sprite2D.new()
	add_child(_sprite)

func setup(id: String, path_pts: Array, hp_mult: float, speed_mult: float, armor_bonus: float, battle_ref: Node, start_wp_idx: int = 1, start_pos: Vector2 = Vector2.ZERO) -> void:
	var def: Dictionary = GameData.ENEMIES[id]
	enemy_id = id
	display_name = str(def["name"])
	max_hp = float(def["hp"]) * hp_mult
	hp = max_hp
	base_speed = float(def["speed"])
	speed_modifier = speed_mult
	armor = float(def["armor"]) + armor_bonus
	phys_resist = float(def["phys_resist"])
	magic_resist = float(def["magic_resist"])
	gold_reward = int(def["gold"])
	crystal_reward = int(def["crystals"])
	bastion_damage = int(def["damage"])
	is_flying = bool(def["is_flying"])
	is_shadow = bool(def["is_shadow"])
	is_boss = bool(def["is_boss"])
	is_healer = bool(def["is_healer"])
	freezable = bool(def["freezable"])
	special_ability = str(def.get("special", ""))
	_sprite_size = float(def["size"])
	_battle = battle_ref

	waypoints = path_pts
	waypoint_idx = start_wp_idx
	traveled_dist = 0.0
	path_progress = 0.0
	shield_hp = 0.0
	burn_dps = 0.0
	burn_timer = 0.0
	slow_pct = 0.0
	slow_timer = 0.0
	freeze_timer = 0.0
	hit_flash = 0.0
	_heal_cd = 3.2
	_special_cd = 7.5
	alive = true

	total_path_len = 0.0
	if is_flying:
		total_path_len = waypoints[0].distance_to(waypoints[-1])
	else:
		for i in range(waypoints.size() - 1):
			total_path_len += waypoints[i].distance_to(waypoints[i + 1])
	total_path_len = maxf(total_path_len, 1.0)

	position = start_pos if start_pos != Vector2.ZERO else waypoints[0]
	_load_frames(str(def["sprite"]))
	var base_scale := _sprite_size / maxf(float(_frames[0].get_width()), 1.0) if _frames.size() > 0 else 1.0
	_sprite.scale = Vector2(base_scale, base_scale)
	_sprite.position = Vector2(0, -_sprite_size * 0.38 - (18.0 if is_flying else 0.0))
	_sprite.flip_h = false
	_sprite.modulate = Color.WHITE
	var sh_scale := (_sprite_size * 0.72) / 128.0
	_shadow.scale = Vector2(sh_scale * 1.15, sh_scale * 0.45)
	_shadow.position = Vector2(0, 6.0)
	z_index = 25 if is_flying else (22 if is_boss else 10)
	queue_redraw()

func _load_frames(sprite_key: String) -> void:
	_frames.clear()
	for f in [0, 1]:
		var p := "res://assets/textures/enemies/%s_%d.png" % [sprite_key, f]
		if ResourceLoader.exists(p):
			_frames.append(load(p))
	if _frames.size() > 0:
		_sprite.texture = _frames[0]

func step(delta: float, global_freeze: bool) -> void:
	if not alive:
		return
	# Damage over time (burn)
	if burn_timer > 0.0:
		burn_timer -= delta
		take_damage(burn_dps * delta, "fire", 0.3, 1.0, false)
		if not alive:
			return
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_pct = 0.0
	if freeze_timer > 0.0:
		freeze_timer -= delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 6.0)

	# Visual tint feedback
	var tint := Color.WHITE
	if hit_flash > 0.1:
		tint = Color(1.6, 1.5, 1.4)
	elif freeze_timer > 0.0 or global_freeze:
		tint = Color(0.55, 0.88, 1.25)
	elif burn_timer > 0.0:
		tint = Color(1.25, 0.72, 0.45)
	elif slow_timer > 0.0:
		tint = Color(0.72, 0.88, 1.15)
	_sprite.modulate = tint

	# Animate frames if not frozen
	var frozen := freeze_timer > 0.0 or global_freeze
	if not frozen:
		_anim_t += delta * (7.5 if base_speed > 95.0 else 5.0)
		var nf := int(_anim_t) % maxi(_frames.size(), 1)
		if nf != _frame_idx and _frames.size() > 0:
			_frame_idx = nf
			_sprite.texture = _frames[_frame_idx]
		if is_flying:
			_sprite.position.y = -_sprite_size * 0.38 - 18.0 + sin(_anim_t * 1.1) * 4.5

	# Movement
	if not frozen:
		var eff_speed := base_speed * speed_modifier * (1.0 - clampf(slow_pct, 0.0, 0.65))
		var move_dist := eff_speed * delta
		if is_flying:
			var dest: Vector2 = waypoints[-1]
			var to_dest := dest - position
			var d := to_dest.length()
			if d <= move_dist:
				position = dest
				traveled_dist = total_path_len
				path_progress = 1.0
				_reach_bastion()
				return
			var dir := to_dest / d
			position += dir * move_dist
			_sprite.flip_h = dir.x < -0.05
			traveled_dist += move_dist
			path_progress = clampf(traveled_dist / total_path_len, 0.0, 1.0)
		else:
			var rem := move_dist
			while rem > 0.0 and waypoint_idx < waypoints.size():
				var target: Vector2 = waypoints[waypoint_idx]
				var to_t := target - position
				var d := to_t.length()
				if d <= rem:
					position = target
					traveled_dist += d
					rem -= d
					waypoint_idx += 1
				else:
					var dir := to_t / d
					position += dir * rem
					_sprite.flip_h = dir.x < -0.05
					traveled_dist += rem
					rem = 0.0
			path_progress = clampf(traveled_dist / total_path_len, 0.0, 1.0)
			if waypoint_idx >= waypoints.size():
				_reach_bastion()
				return

		# Special unit abilities
		if is_healer and _battle != null:
			_heal_cd -= delta
			if _heal_cd <= 0.0:
				_heal_cd = 4.2
				_perform_heal()
		if is_boss and special_ability != "" and _battle != null:
			_special_cd -= delta
			if _special_cd <= 0.0:
				_special_cd = 9.5
				_perform_boss_special()

	queue_redraw()

func _perform_heal() -> void:
	var healed_any := false
	for other in _battle.enemies:
		if not is_instance_valid(other) or not other.alive:
			continue
		if position.distance_to(other.position) <= 130.0 and other.hp < other.max_hp:
			other.hp = minf(other.max_hp, other.hp + other.max_hp * 0.16 + 18.0)
			healed_any = true
	if healed_any:
		AudioManager.play_sfx("sfx_heal", 0.08, -6.0)
		_battle.spawn_ring(position, 130.0, Color(0.32, 1.0, 0.56, 0.8), 0.45)

func _perform_boss_special() -> void:
	match special_ability:
		"summon_imps":
			AudioManager.play_sfx("sfx_boss_roar", 0.04, -3.0)
			_battle.spawn_ring(position, 95.0, Color(0.45, 0.96, 0.55, 0.9), 0.55)
			for i in range(2):
				var off := Vector2(randf_range(-24, 24), randf_range(-16, 16))
				_battle.spawn_enemy_at("imp", waypoints, 1.25, waypoint_idx, position + off)
		"infernal_shield":
			shield_hp = max_hp * 0.12
			_battle.spawn_ring(position, 110.0, Color(1.0, 0.55, 0.18, 0.9), 0.55)
			_battle.spawn_float_text(position + Vector2(0, -64), "SHIELD!", Color(1.0, 0.72, 0.28))
		"frost_heal":
			hp = minf(max_hp, hp + max_hp * 0.09)
			_battle.spawn_ring(position, 120.0, Color(0.45, 0.92, 1.0, 0.9), 0.55)
			_battle.spawn_float_text(position + Vector2(0, -64), "+HP", Color(0.45, 0.96, 1.0))
		"apocalypse_slam":
			AudioManager.play_sfx("sfx_boss_roar", 0.04, -2.0)
			shield_hp = max_hp * 0.10
			_battle.spawn_ring(position, 150.0, Color(1.0, 0.24, 0.36, 0.9), 0.6)
			_battle.spawn_enemy_at("shadow_demon", waypoints, 1.15, waypoint_idx, position + Vector2(-18, 0))
			_battle.trigger_screen_shake(6.0, 0.28)

func take_damage(raw_dmg: float, dmg_type: String, armor_pierce: float = 0.0, boss_mult: float = 1.0, show_text: bool = true) -> float:
	if not alive:
		return 0.0
	var dmg := TargetingSystem.compute_damage(
		raw_dmg, dmg_type, armor, phys_resist, magic_resist, is_boss, is_shadow, boss_mult, armor_pierce
	)
	if shield_hp > 0.0:
		var absorbed := minf(shield_hp, dmg)
		shield_hp -= absorbed
		dmg -= absorbed
	hp -= dmg
	hit_flash = 1.0
	if show_text and _battle != null and dmg >= 8.0 and SaveManager.get_setting("damage_numbers", true):
		var col := Color(1.0, 0.92, 0.65)
		if dmg_type == "holy": col = Color(1.0, 0.90, 0.32)
		elif dmg_type == "lightning": col = Color(0.75, 0.68, 1.0)
		elif dmg_type == "ice": col = Color(0.55, 0.92, 1.0)
		elif dmg_type == "fire": col = Color(1.0, 0.56, 0.24)
		_battle.spawn_float_text(position + Vector2(randf_range(-10, 10), -_sprite_size * 0.72), str(int(round(dmg))), col)
	if is_boss:
		EventBus.boss_hp_changed.emit(maxf(0.0, hp), max_hp)
	if hp <= 0.0:
		_die()
	return dmg

func apply_burn(dps: float, duration: float) -> void:
	burn_dps = maxf(burn_dps, dps)
	burn_timer = maxf(burn_timer, duration)

func apply_slow(pct: float, duration: float, try_freeze_chance: float = 0.0) -> void:
	slow_pct = maxf(slow_pct, pct)
	slow_timer = maxf(slow_timer, duration)
	if freezable and try_freeze_chance > 0.0 and randf() < try_freeze_chance:
		freeze_timer = maxf(freeze_timer, 1.15)
		if _battle != null and SaveManager.get_setting("damage_numbers", true):
			_battle.spawn_float_text(position + Vector2(0, -_sprite_size * 0.8), "FROZEN!", Color(0.58, 0.94, 1.0))

func force_freeze(duration: float) -> void:
	freeze_timer = maxf(freeze_timer, duration * (0.55 if is_boss else 1.0))

func _die() -> void:
	if not alive:
		return
	alive = false
	if is_boss:
		EventBus.boss_defeated.emit(display_name)
	EventBus.enemy_killed.emit(self, gold_reward, crystal_reward)
	if _battle != null:
		_battle.on_enemy_died(self)

func _reach_bastion() -> void:
	if not alive:
		return
	alive = false
	EventBus.enemy_reached_bastion.emit(self, bastion_damage)
	if _battle != null:
		_battle.on_enemy_escaped(self)

func _draw() -> void:
	if not alive:
		return
	# Boss ground aura ring
	if is_boss:
		draw_arc(Vector2(0, 4), _sprite_size * 0.56, 0.0, TAU, 32, Color(1.0, 0.28, 0.22, 0.55), 3.0)
	if shield_hp > 0.0:
		draw_arc(Vector2(0, -_sprite_size * 0.35), _sprite_size * 0.55, 0.0, TAU, 24, Color(1.0, 0.72, 0.24, 0.75), 3.0)
	if is_healer:
		draw_arc(Vector2(0, 4), _sprite_size * 0.48, 0.0, TAU, 24, Color(0.32, 0.98, 0.55, 0.45), 2.0)

	# Lightweight crisp health bar
	var bar_w := 68.0 if is_boss else (42.0 if _sprite_size >= 56.0 else 34.0)
	var bar_h := 7.0 if is_boss else 4.5
	var y_off := -_sprite_size * 0.96 - (18.0 if is_flying else 0.0)
	var bg_rect := Rect2(-bar_w * 0.5, y_off, bar_w, bar_h)
	draw_rect(bg_rect.grow(1.0), Color(0.06, 0.04, 0.08, 0.88))
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var col := Color(0.28, 0.88, 0.38) if ratio > 0.5 else (Color(0.96, 0.72, 0.20) if ratio > 0.25 else Color(0.96, 0.24, 0.24))
	draw_rect(Rect2(-bar_w * 0.5, y_off, bar_w * ratio, bar_h), col)
	if shield_hp > 0.0:
		var s_ratio := clampf(shield_hp / maxf(max_hp * 0.2, 1.0), 0.0, 1.0)
		draw_rect(Rect2(-bar_w * 0.5, y_off - 3.0, bar_w * s_ratio, 2.5), Color(1.0, 0.78, 0.28))
