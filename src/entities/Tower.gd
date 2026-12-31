extends Node2D
## Defensive Tower entity: 6 distinct tower families, upgrade tiers 1-3,
## range visualization, recoil animation, targeting priority, and special attacks.
class_name Tower

var tower_id: String = "archer"
var level: int = 1
var total_invested: int = 0
var target_mode: int = TargetingSystem.Mode.FIRST
var selected: bool = false
var pad_index: int = -1

var stats: Dictionary = {}
var _fire_cd: float = 0.0
var _recoil: float = 0.0
var _sprite: Sprite2D
var _hit_area: Button
var _battle: Node = null
var _base_scale: float = 0.68

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.position = Vector2(0, -18)
	add_child(_sprite)

	_hit_area = Button.new()
	_hit_area.flat = true
	_hit_area.focus_mode = Control.FOCUS_NONE
	_hit_area.position = Vector2(-38, -50)
	_hit_area.size = Vector2(76, 84)
	_hit_area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	_hit_area.add_theme_stylebox_override("normal", empty)
	_hit_area.add_theme_stylebox_override("hover", empty)
	_hit_area.add_theme_stylebox_override("pressed", empty)
	_hit_area.add_theme_stylebox_override("focus", empty)
	_hit_area.pressed.connect(func():
		if _battle != null:
			_battle.on_tower_clicked(self)
	)
	add_child(_hit_area)

func setup(id: String, p_idx: int, battle_ref: Node) -> void:
	tower_id = id
	pad_index = p_idx
	level = 1
	_battle = battle_ref
	_refresh_stats()
	total_invested = int(stats["cost"])
	_load_sprite()
	z_index = 18
	scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(self, "scale", Vector2.ONE, 0.24)
	queue_redraw()

func _refresh_stats() -> void:
	var armory: Dictionary = SaveManager.get_tower_armory(tower_id)
	stats = GameData.get_tower_stats(tower_id, level, armory)

func _load_sprite() -> void:
	var path := "res://assets/textures/towers/%s_%d.png" % [tower_id, level]
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
		_sprite.scale = Vector2(_base_scale, _base_scale)

func get_upgrade_cost() -> int:
	if level >= 3:
		return 0
	return int(GameData.TOWERS[tower_id]["levels"][level]["cost"])

func get_sell_value() -> int:
	return int(round(total_invested * GameData.SELL_REFUND_RATIO))

func upgrade() -> bool:
	if level >= 3:
		return false
	var cost := get_upgrade_cost()
	level += 1
	total_invested += cost
	_refresh_stats()
	_load_sprite()
	scale = Vector2(1.18, 1.18)
	create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).tween_property(self, "scale", Vector2.ONE, 0.22)
	queue_redraw()
	return true

func cycle_target_mode() -> void:
	target_mode = (target_mode + 1) % 4
	queue_redraw()

func set_selected(val: bool) -> void:
	selected = val
	z_index = 35 if val else 18
	queue_redraw()

func get_dps() -> float:
	return float(stats["damage"]) * float(stats["fire_rate"])

func step(delta: float, enemies: Array) -> void:
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 6.0)
		_sprite.position.y = -18.0 + _recoil * 4.5
		_sprite.scale = Vector2(_base_scale * (1.0 + _recoil * 0.09), _base_scale * (1.0 - _recoil * 0.07))
	if _fire_cd > 0.0:
		_fire_cd -= delta
		return
	var tdef: Dictionary = GameData.TOWERS[tower_id]
	var target: Node = TargetingSystem.select_target(position, float(stats["range"]), enemies, target_mode, bool(tdef["can_hit_flying"]))
	if target == null:
		return
	_fire_cd = 1.0 / maxf(float(stats["fire_rate"]), 0.1)
	_recoil = 1.0
	_fire_at(target, tdef, enemies)

func _fire_at(target: Node, tdef: Dictionary, enemies: Array) -> void:
	var muzzle := position + Vector2(0, -34)
	AudioManager.play_sfx(str(tdef["sfx"]), 0.08, -7.0)
	if tower_id == "lightning":
		# Instant jagged chain lightning!
		var chains := int(stats["chains"])
		var hit_list: Array = []
		var pts := PackedVector2Array([muzzle])
		var cur_target: Node = target
		var cur_dmg := float(stats["damage"])
		for c in range(chains):
			if not is_instance_valid(cur_target) or not cur_target.alive:
				break
			hit_list.append(cur_target)
			pts.append(cur_target.position + Vector2(0, -18))
			cur_target.take_damage(cur_dmg, "lightning", float(tdef["armor_pierce"]), float(tdef["boss_mult"]))
			cur_dmg *= 0.80
			# Find nearest unhit demon within chain radius
			var next_t: Node = null
			var best_d := 135.0
			for e in enemies:
				if not is_instance_valid(e) or not e.alive or e in hit_list:
					continue
				var d: float = cur_target.position.distance_to(e.position)
				if d < best_d:
					best_d = d
					next_t = e
			cur_target = next_t
		if _battle != null:
			_battle.spawn_lightning(pts, Color(0.68, 0.56, 1.0, 0.95), 0.24)
			_battle.spawn_glow(muzzle, 24.0, Color(0.75, 0.88, 1.0, 0.85), 0.16)
	else:
		if _battle != null:
			_battle.spawn_projectile({
				"origin": muzzle,
				"target": target,
				"target_pos": target.position,
				"speed": float(tdef["proj_speed"]),
				"damage": float(stats["damage"]),
				"damage_type": str(tdef["damage_type"]),
				"armor_pierce": float(tdef["armor_pierce"]),
				"boss_mult": float(tdef["boss_mult"]),
				"splash": float(stats["splash"]),
				"burn_dps": float(stats["burn_dps"]),
				"burn_dur": float(stats["burn_dur"]),
				"slow_pct": float(stats["slow_pct"]),
				"slow_dur": float(stats["slow_dur"]),
				"freeze_chance": float(stats["freeze_chance"]),
				"proj_type": str(tdef["projectile"]),
				"can_hit_flying": bool(tdef["can_hit_flying"]),
			})
			_battle.spawn_glow(muzzle, 18.0, tdef["color"], 0.12)

func _draw() -> void:
	# Range ring when selected
	if selected:
		var r := float(stats["range"])
		var col: Color = GameData.TOWERS[tower_id]["color"]
		draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.11))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.78), 2.2)
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 28, Color(1.0, 0.90, 0.45, 0.95), 2.6)
	# Tier pip diamonds under plinth
	var pip_y := 18.0
	for i in range(level):
		var ox := (float(i) - float(level - 1) * 0.5) * 12.0
		var pts := PackedVector2Array([
			Vector2(ox, pip_y - 4.5), Vector2(ox + 4.5, pip_y),
			Vector2(ox, pip_y + 4.5), Vector2(ox - 4.5, pip_y)
		])
		draw_colored_polygon(pts, Color(1.0, 0.84, 0.28))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.12, 0.08, 0.14), 1.4)
