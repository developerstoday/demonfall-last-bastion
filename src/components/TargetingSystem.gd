extends Node
## Static pure combat, targeting, pathfinding and validation helpers.
## Designed for zero node coupling so unit tests can exercise every formula directly.
class_name TargetingSystem

enum Mode { FIRST = 0, LAST = 1, STRONG = 2, CLOSE = 3 }

static func mode_label(mode: int) -> String:
	match mode:
		Mode.FIRST: return "First"
		Mode.LAST: return "Last"
		Mode.STRONG: return "Strong"
		Mode.CLOSE: return "Close"
	return "First"

static func select_target(origin: Vector2, range_px: float, enemies: Array, mode: int, can_hit_flying: bool) -> Node:
	var best: Node = null
	var best_score: float = -INF
	var range_sq := range_px * range_px
	for e in enemies:
		if not is_instance_valid(e) or not e.get("alive"):
			continue
		if bool(e.get("is_flying")) and not can_hit_flying:
			continue
		var d_sq: float = origin.distance_squared_to(e.position)
		if d_sq > range_sq:
			continue
		var score := 0.0
		match mode:
			Mode.FIRST:
				score = float(e.get("path_progress"))
			Mode.LAST:
				score = -float(e.get("path_progress"))
			Mode.STRONG:
				score = float(e.get("hp")) + (100000.0 if bool(e.get("is_boss")) else 0.0)
			Mode.CLOSE:
				score = -d_sq
		if best == null or score > best_score:
			best = e
			best_score = score
	return best

static func compute_damage(
	raw_damage: float,
	damage_type: String,
	enemy_armor: float,
	enemy_phys_resist: float,
	enemy_magic_resist: float,
	is_boss: bool,
	is_shadow: bool,
	boss_mult: float = 1.0,
	armor_pierce: float = 0.0
) -> float:
	var dmg := raw_damage
	if is_boss and boss_mult > 1.0:
		dmg *= boss_mult
	if damage_type == "holy" and (is_shadow or is_boss):
		dmg *= 1.35
	if damage_type == "physical":
		var eff_armor := maxf(0.0, enemy_armor * (1.0 - armor_pierce))
		dmg = maxf(dmg * 0.22, dmg - eff_armor)
		dmg *= clampf(1.0 - enemy_phys_resist, 0.15, 1.5)
	elif damage_type == "magic" or damage_type == "holy":
		var eff_armor := maxf(0.0, enemy_armor * (1.0 - maxf(armor_pierce, 0.65)))
		dmg = maxf(dmg * 0.35, dmg - eff_armor * 0.35)
		dmg *= clampf(1.0 - enemy_magic_resist, 0.20, 1.6)
	elif damage_type == "lightning":
		# Lightning shreds heavy armor
		var eff_armor := maxf(0.0, enemy_armor * 0.15)
		dmg = maxf(dmg * 0.5, dmg - eff_armor)
		dmg *= clampf(1.0 - enemy_magic_resist * 0.5, 0.35, 1.5)
	elif damage_type == "fire":
		dmg = maxf(dmg * 0.35, dmg - enemy_armor * 0.4)
		dmg *= clampf(1.0 - enemy_magic_resist * 0.4, 0.3, 1.5)
	elif damage_type == "ice":
		dmg = maxf(dmg * 0.4, dmg - enemy_armor * 0.3)
		dmg *= clampf(1.0 - enemy_magic_resist * 0.4, 0.3, 1.5)
	return maxf(1.0, dmg)

static func point_to_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

static func is_pad_clear_of_path(pad: Vector2, waypoints: Array, min_clearance: float = 44.0) -> bool:
	for i in range(waypoints.size() - 1):
		if point_to_segment_distance(pad, waypoints[i], waypoints[i + 1]) < min_clearance:
			return false
	return true
