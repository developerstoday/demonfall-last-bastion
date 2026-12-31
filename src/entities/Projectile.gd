extends Node2D
## Pooled projectile supporting arrows, fireballs, ice shards, parabolic cannonballs, and holy lances.
class_name Projectile

var active: bool = false
var target: Node = null
var target_pos: Vector2 = Vector2.ZERO
var start_pos: Vector2 = Vector2.ZERO
var speed: float = 480.0
var damage: float = 20.0
var damage_type: String = "physical"
var armor_pierce: float = 0.0
var boss_mult: float = 1.0
var splash_radius: float = 0.0
var burn_dps: float = 0.0
var burn_dur: float = 0.0
var slow_pct: float = 0.0
var slow_dur: float = 0.0
var freeze_chance: float = 0.0
var proj_type: String = "arrow"
var can_hit_flying: bool = true
var elapsed: float = 0.0
var travel_time: float = 0.25
var _battle: Node = null
var _sprite: Sprite2D

func _ready() -> void:
	_sprite = Sprite2D.new()
	add_child(_sprite)
	z_index = 40

func fire(cfg: Dictionary, battle_ref: Node) -> void:
	_battle = battle_ref
	start_pos = cfg["origin"]
	position = start_pos
	target = cfg["target"]
	target_pos = target.position if is_instance_valid(target) else cfg["target_pos"]
	speed = float(cfg["speed"])
	damage = float(cfg["damage"])
	damage_type = str(cfg["damage_type"])
	armor_pierce = float(cfg["armor_pierce"])
	boss_mult = float(cfg["boss_mult"])
	splash_radius = float(cfg["splash"])
	burn_dps = float(cfg["burn_dps"])
	burn_dur = float(cfg["burn_dur"])
	slow_pct = float(cfg["slow_pct"])
	slow_dur = float(cfg["slow_dur"])
	freeze_chance = float(cfg["freeze_chance"])
	proj_type = str(cfg["proj_type"])
	can_hit_flying = bool(cfg["can_hit_flying"])
	elapsed = 0.0
	travel_time = maxf(0.08, start_pos.distance_to(target_pos) / maxf(speed, 100.0))
	active = true

	var tex_path := "res://assets/textures/projectiles/%s.png" % proj_type
	if ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path)
	var sc := 0.85 if proj_type == "arrow" else (1.05 if proj_type == "holy" else 0.92)
	_sprite.scale = Vector2(sc, sc)
	_sprite.position = Vector2.ZERO
	_sprite.rotation = (target_pos - start_pos).angle()

func step(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	if is_instance_valid(target) and target.alive and proj_type != "cannon":
		target_pos = target.position
	if proj_type == "cannon":
		var t := clampf(elapsed / travel_time, 0.0, 1.0)
		position = start_pos.lerp(target_pos, t)
		var arc := sin(t * PI) * 58.0
		_sprite.position = Vector2(0, -arc)
		_sprite.rotation += delta * 7.5
		if t >= 1.0:
			_impact()
	else:
		var dir := target_pos - position
		var dist := dir.length()
		var move_step := speed * delta
		if dist <= move_step + 6.0 or elapsed > 2.5:
			position = target_pos
			_impact()
		else:
			var n := dir / dist
			position += n * move_step
			_sprite.rotation = n.angle()

func _impact() -> void:
	if not active:
		return
	active = false
	if _battle != null:
		if splash_radius > 1.0:
			var col := Color(1.0, 0.50, 0.18, 0.85) if damage_type == "fire" else (Color(0.45, 0.88, 1.0, 0.85) if damage_type == "ice" else (Color(1.0, 0.86, 0.36, 0.85) if damage_type == "holy" else Color(1.0, 0.72, 0.36, 0.9)))
			_battle.spawn_ring(position, splash_radius, col, 0.32)
			if proj_type == "cannon":
				_battle.trigger_screen_shake(2.6, 0.12)
			for e in _battle.enemies.duplicate():
				if not is_instance_valid(e) or not e.alive:
					continue
				if e.is_flying and not can_hit_flying:
					continue
				var d := position.distance_to(e.position)
				if d <= splash_radius:
					var falloff := 1.0 if d < splash_radius * 0.45 else lerpf(1.0, 0.58, (d - splash_radius * 0.45) / (splash_radius * 0.55))
					e.take_damage(damage * falloff, damage_type, armor_pierce, boss_mult)
					if burn_dps > 0.0:
						e.apply_burn(burn_dps, burn_dur)
					if slow_pct > 0.0:
						e.apply_slow(slow_pct, slow_dur, freeze_chance)
		else:
			if is_instance_valid(target) and target.alive:
				target.take_damage(damage, damage_type, armor_pierce, boss_mult)
				if burn_dps > 0.0:
					target.apply_burn(burn_dps, burn_dur)
				if slow_pct > 0.0:
					target.apply_slow(slow_pct, slow_dur, freeze_chance)
			_battle.spawn_glow(position, 28.0, Color(1.0, 0.90, 0.65, 0.7), 0.18)
		_battle.release_projectile(self)
