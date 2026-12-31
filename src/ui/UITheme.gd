extends RefCounted
## Shared Dark Medieval Fantasy UI style factory for Demonfall: Last Bastion.
class_name UITheme

const COL_BG_DARK := Color(0.055, 0.048, 0.082, 0.94)
const COL_PANEL := Color(0.085, 0.075, 0.125, 0.95)
const COL_PANEL_ALT := Color(0.12, 0.105, 0.165, 0.94)
const COL_GOLD := Color(0.92, 0.74, 0.34)
const COL_GOLD_DIM := Color(0.62, 0.48, 0.22)
const COL_GOLD_BRIGHT := Color(1.0, 0.88, 0.52)
const COL_CRIMSON := Color(0.68, 0.14, 0.18)
const COL_CRIMSON_HI := Color(0.84, 0.20, 0.24)
const COL_SAPPHIRE := Color(0.16, 0.34, 0.58)
const COL_SAPPHIRE_HI := Color(0.22, 0.46, 0.76)
const COL_EMERALD := Color(0.14, 0.52, 0.30)
const COL_EMERALD_HI := Color(0.20, 0.68, 0.38)
const COL_TEXT := Color(0.95, 0.92, 0.86)
const COL_TEXT_MUTED := Color(0.72, 0.70, 0.76)
const COL_CRYSTAL := Color(0.78, 0.52, 1.0)
const COL_ICE := Color(0.45, 0.86, 1.0)

static var _font_title: Font
static var _font_body: Font
static var _font_bold: Font

static func font_title() -> Font:
	if _font_title == null:
		_font_title = load("res://assets/fonts/Cinzel-Bold.ttf")
	return _font_title

static func font_body() -> Font:
	if _font_body == null:
		_font_body = load("res://assets/fonts/Barlow-Medium.ttf")
	return _font_body

static func font_bold() -> Font:
	if _font_bold == null:
		_font_bold = load("res://assets/fonts/Barlow-Bold.ttf")
	return _font_bold

static func make_panel_style(bg: Color = COL_PANEL, border: Color = COL_GOLD_DIM, border_w: int = 2, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

static func make_btn_style(fill: Color, border: Color = COL_GOLD, radius: int = 8, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

static func style_button(btn: Button, variant: String = "slate", fsize: int = 17, use_title_font: bool = false) -> void:
	var base: Color
	var hov: Color
	var border: Color = COL_GOLD_DIM
	match variant:
		"crimson":
			base = COL_CRIMSON
			hov = COL_CRIMSON_HI
			border = COL_GOLD
		"gold":
			base = Color(0.58, 0.42, 0.12)
			hov = Color(0.76, 0.56, 0.16)
			border = COL_GOLD_BRIGHT
		"emerald":
			base = COL_EMERALD
			hov = COL_EMERALD_HI
			border = Color(0.52, 0.92, 0.64)
		"sapphire":
			base = COL_SAPPHIRE
			hov = COL_SAPPHIRE_HI
			border = COL_ICE
		_:
			base = Color(0.14, 0.13, 0.20, 0.95)
			hov = Color(0.22, 0.20, 0.30, 0.98)
			border = COL_GOLD_DIM

	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", font_title() if use_title_font else font_bold())
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", COL_GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.46, 0.44, 0.50))
	btn.add_theme_stylebox_override("normal", make_btn_style(base, border))
	btn.add_theme_stylebox_override("hover", make_btn_style(hov, COL_GOLD_BRIGHT))
	btn.add_theme_stylebox_override("pressed", make_btn_style(base.darkened(0.25), COL_GOLD))
	btn.add_theme_stylebox_override("disabled", make_btn_style(Color(0.10, 0.09, 0.13, 0.72), Color(0.32, 0.30, 0.36)))
	btn.pressed.connect(func(): AudioManager.play_sfx("sfx_ui_click", 0.05, -6.0))

static func make_label(text: String, size: int = 16, col: Color = COL_TEXT, is_title: bool = false, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_title() if is_title else (font_bold() if is_bold else font_body()))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if is_title or is_bold:
		l.add_theme_constant_override("outline_size", 3 if is_title else 2)
		l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.06, 0.92))
	return l

static func make_crystal_pill(amount: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel_style(Color(0.12, 0.07, 0.20, 0.92), COL_CRYSTAL, 2, 18))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/textures/ui/icon_crystal.png")
	ic.custom_minimum_size = Vector2(22, 22)
	ic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)
	var lbl := make_label(str(amount), 17, Color(0.92, 0.80, 1.0), false, true)
	lbl.name = "Value"
	hb.add_child(lbl)
	pc.add_child(hb)
	return pc
