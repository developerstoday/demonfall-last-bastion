extends Node2D
## Pooled visual effect node: rings, glows, chain lightning bolts, floating combat text, and meteor strikes.
class_name VfxEffect

var kind: String = "ring"
var active: bool = false
var elapsed: float = 0.0
var duration: float = 0.4
var max_radius: float = 64.0
var color: Color = Color.WHITE
var text_value: String = ""
var chain_points: PackedVector2Array = PackedVector2Array()
var _battle: Node = null
var _label: Label = null
var _font: Font = null

func _ready() -> void:
	z_index = 60
	_font = load("res://assets/fonts/Barlow-Bold.ttf")

func play_ring(pos: Vector2, radius: float, col: Color, dur: float, battle_ref: Node) -> void:
	kind = "ring"
	position = pos
	max_radius = radius
	color = col
	duration = dur
	elapsed = 0.0
	_battle = battle_ref
	active = true
	if _label: _label.visible = false
	queue_redraw()

func play_glow(pos: Vector2, radius: float, col: Color, dur: float, battle_ref: Node) -> void:
	kind = "glow"
	position = pos
	max_radius = radius
	color = col
	duration = dur
	elapsed = 0.0
	_battle = battle_ref
	active = true
	if _label: _label.visible = false
	queue_redraw()

func play_lightning(pts: PackedVector2Array, col: Color, dur: float, battle_ref: Node) -> void:
	kind = "lightning"
	position = Vector2.ZERO
	chain_points = pts
	color = col
	duration = dur
	elapsed = 0.0
	_battle = battle_ref
	active = true
	if _label: _label.visible = false
	queue_redraw()

func play_text(pos: Vector2, txt: String, col: Color, battle_ref: Node) -> void:
	kind = "text"
	position = pos
	text_value = txt
	color = col
	duration = 0.72
	elapsed = 0.0
	_battle = battle_ref
	active = true
	if _label == null:
		_label = Label.new()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.add_theme_font_override("font", _font)
		_label.add_theme_font_size_override("font_size", 15)
		_label.add_theme_constant_override("outline_size", 4)
		_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 0.95))
		add_child(_label)
	_label.text = txt
	_label.position = Vector2(-40, -10)
	_label.size = Vector2(80, 22)
	_label.modulate = col
	_label.visible = true
	queue_redraw()

func step(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	var t := clampf(elapsed / maxf(duration, 0.05), 0.0, 1.0)
	if kind == "text":
		position.y -= 36.0 * delta
		if _label:
			_label.modulate.a = 1.0 - t * t
	else:
		queue_redraw()
	if t >= 1.0:
		active = false
		if _label: _label.visible = false
		if _battle != null:
			_battle.release_vfx(self)

func _draw() -> void:
	if not active or kind == "text":
		return
	var t := clampf(elapsed / maxf(duration, 0.05), 0.0, 1.0)
	var a := (1.0 - t) * color.a
	if kind == "ring":
		var r := lerpf(max_radius * 0.2, max_radius, 1.0 - pow(1.0 - t, 2.5))
		draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, a * 0.20))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(color.r, color.g, color.b, a), maxf(1.5, 5.0 * (1.0 - t)))
	elif kind == "glow":
		var r := max_radius * (0.6 + 0.5 * t)
		draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, a * 0.55))
		draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 1.0, 1.0, a * 0.65))
	elif kind == "lightning" and chain_points.size() >= 2:
		for i in range(chain_points.size() - 1):
			var p0 := chain_points[i]
			var p1 := chain_points[i + 1]
			var jag := PackedVector2Array([p0])
			var segs := 4
			for s in range(1, segs):
				var base := p0.lerp(p1, float(s) / segs)
				var perp := (p1 - p0).normalized().orthogonal()
				jag.append(base + perp * randf_range(-12.0, 12.0))
			jag.append(p1)
			draw_polyline(jag, Color(color.r, color.g, color.b, a * 0.55), 8.0 * (1.0 - t * 0.5))
			draw_polyline(jag, Color(0.92, 0.96, 1.0, a), 2.5)
