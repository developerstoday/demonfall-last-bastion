extends Node2D
## Dynamically builds a rich playable battlefield from a level dictionary:
## painted environment backdrop, beveled stone/lava/ice roads, underworld portal,
## Bastion gatehouse, ambient particles, and interactive build pads.
class_name LevelBuilder

var _waypoints: Array = []
var _env_def: Dictionary = {}
var _portal_sprite: Sprite2D
var _portal_glow: Sprite2D
var _bastion_sprite: Sprite2D
var _pulse_t: float = 0.0
var pad_buttons: Array[Button] = []

func build(level_def: Dictionary, on_pad_clicked: Callable) -> void:
	for c in get_children():
		c.queue_free()
	pad_buttons.clear()

	_waypoints = level_def["waypoints"]
	var env_id := str(level_def["env"])
	_env_def = GameData.ENVIRONMENTS[env_id]

	# 1. Painted Environment Backdrop
	var bg := Sprite2D.new()
	bg.texture = load(str(_env_def["bg"]))
	bg.centered = false
	bg.z_index = -20
	var tex_sz := bg.texture.get_size()
	bg.scale = Vector2(GameData.PLAYFIELD_W / tex_sz.x, GameData.PLAYFIELD_H / tex_sz.y)
	add_child(bg)

	# 2. Road layer (drawn smoothly via custom _draw child node so z-order stays crisp)
	var road := Node2D.new()
	road.z_index = -10
	road.set_script(null)
	add_child(road)
	queue_redraw()

	# 3. Underworld Portal at start
	var p_start: Vector2 = _waypoints[0]
	_portal_glow = Sprite2D.new()
	_portal_glow.texture = load("res://assets/textures/vfx/glow_soft.png")
	_portal_glow.modulate = Color(0.95, 0.25, 0.45, 0.72) if env_id != "frozen_underworld" else Color(0.32, 0.85, 1.0, 0.72)
	_portal_glow.position = p_start + Vector2(-4, -14)
	_portal_glow.scale = Vector2(1.25, 1.25)
	_portal_glow.z_index = 4
	add_child(_portal_glow)

	_portal_sprite = Sprite2D.new()
	_portal_sprite.texture = load("res://assets/textures/vfx/portal.png")
	_portal_sprite.position = p_start + Vector2(-4, -18)
	_portal_sprite.scale = Vector2(0.86, 0.86)
	_portal_sprite.z_index = 6
	add_child(_portal_sprite)

	# 4. Bastion Gatehouse at end
	var p_end: Vector2 = _waypoints[-1]
	_bastion_sprite = Sprite2D.new()
	_bastion_sprite.texture = load("res://assets/textures/vfx/bastion_gate.png")
	_bastion_sprite.position = p_end + Vector2(16, -24)
	_bastion_sprite.scale = Vector2(0.94, 0.94)
	_bastion_sprite.z_index = 8
	add_child(_bastion_sprite)

	# 5. Interactive Build Pads
	var pad_tex: Texture2D = load("res://assets/textures/towers/build_pad.png")
	var pads: Array = level_def["pads"]
	for i in range(pads.size()):
		var pos: Vector2 = pads[i]
		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.icon = pad_tex
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.size = Vector2(76, 56)
		btn.position = pos - btn.size * 0.5
		btn.modulate = Color(1.0, 1.0, 1.0, 0.94)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		btn.add_theme_stylebox_override("normal", empty)
		btn.add_theme_stylebox_override("hover", empty)
		btn.add_theme_stylebox_override("pressed", empty)
		btn.add_theme_stylebox_override("focus", empty)
		var idx := i
		btn.pressed.connect(func(): on_pad_clicked.call(idx, pos))
		btn.z_index = 5
		add_child(btn)
		pad_buttons.append(btn)

	# 6. Lightweight Ambient Weather Particles (respects Battery Saver!)
	var saver := bool(SaveManager.get_setting("battery_saver", false))
	var pt := CPUParticles2D.new()
	pt.z_index = 45
	pt.position = Vector2(GameData.PLAYFIELD_W * 0.5, -10.0 if env_id == "frozen_underworld" else GameData.PLAYFIELD_H * 0.5)
	pt.amount = 10 if saver else 26
	pt.lifetime = 5.5
	pt.preprocess = 2.0
	pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pt.emission_rect_extents = Vector2(GameData.PLAYFIELD_W * 0.52, 20.0 if env_id == "frozen_underworld" else GameData.PLAYFIELD_H * 0.5)
	pt.direction = Vector2(0.15, 1.0) if env_id == "frozen_underworld" else Vector2(0.3, -1.0)
	pt.spread = 38.0
	pt.gravity = Vector2.ZERO
	pt.initial_velocity_min = 18.0
	pt.initial_velocity_max = 42.0
	pt.scale_amount_min = 2.2
	pt.scale_amount_max = 4.6
	pt.color = _env_def["particle_color"]
	add_child(pt)

func _process(delta: float) -> void:
	_pulse_t += delta
	if is_instance_valid(_portal_glow):
		var s := 1.15 + sin(_pulse_t * 3.2) * 0.14
		_portal_glow.scale = Vector2(s, s)
	if is_instance_valid(_portal_sprite):
		_portal_sprite.modulate = Color(1.0 + sin(_pulse_t * 4.5) * 0.10, 0.94, 0.96)

func set_pad_occupied(idx: int, occupied: bool) -> void:
	if idx >= 0 and idx < pad_buttons.size():
		pad_buttons[idx].visible = not occupied

func highlight_pads(highlight: bool) -> void:
	for btn in pad_buttons:
		if btn.visible:
			btn.modulate = Color(1.25, 1.45, 1.15, 1.0) if highlight else Color(1.0, 1.0, 1.0, 0.94)

func _draw() -> void:
	if _waypoints.size() < 2:
		return
	var pts := PackedVector2Array(_waypoints)
	# Outer dark shadow curb (with seamless joints)
	for p in _waypoints:
		draw_circle(p, 34.0, Color(0.04, 0.03, 0.05, 0.56))
	draw_polyline(pts, Color(0.04, 0.03, 0.05, 0.56), 68.0, true)
	# Border curb
	for p in _waypoints:
		draw_circle(p, 30.0, _env_def["road_outer"])
	draw_polyline(pts, _env_def["road_outer"], 60.0, true)
	# Main stone/magma/ice path
	for p in _waypoints:
		draw_circle(p, 24.0, _env_def["road_main"])
	draw_polyline(pts, _env_def["road_main"], 48.0, true)
	# Inner worn cobblestone highlight (smooth continuous)
	for p in _waypoints:
		draw_circle(p, 13.0, _env_def["road_hi"])
	draw_polyline(pts, _env_def["road_hi"], 26.0, true)
	# Subtle cobblestone / rune stepping dashes along road center
	var dash_col: Color = _env_def["rune_color"]
	for i in range(_waypoints.size() - 1):
		var a: Vector2 = _waypoints[i]
		var b: Vector2 = _waypoints[i + 1]
		var seg_len := a.distance_to(b)
		var steps := maxi(1, int(seg_len / 38.0))
		var ang := (b - a).angle()
		for s in range(steps):
			var t := (float(s) + 0.5) / float(steps)
			if t < 0.08 or t > 0.92:
				continue
			var p := a.lerp(b, t)
			draw_set_transform(p, ang, Vector2.ONE)
			draw_rect(Rect2(-6, -2.5, 12, 5), dash_col)
			draw_rect(Rect2(-12, -16, 6, 2.5), Color(0.08, 0.06, 0.08, 0.30))
			draw_rect(Rect2(5, 13.5, 7, 2.5), Color(0.08, 0.06, 0.08, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
