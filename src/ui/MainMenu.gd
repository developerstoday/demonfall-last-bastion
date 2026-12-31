extends Control
## Dramatic Dark Fantasy Main Menu with live embers, ornate buttons, and modal panels.

var _crystal_pill: PanelContainer
var _modal_root: Control

func _ready() -> void:
	AudioManager.play_music("music_menu", true, 0.7)
	_build_ui()
	EventBus.crystals_changed.connect(_on_crystals_changed)
	SceneManager.push_back_handler(_on_back_pressed)

func _exit_tree() -> void:
	SceneManager.pop_back_handler(_on_back_pressed)

func _on_back_pressed() -> bool:
	if _modal_root.get_child_count() > 0:
		_close_modal()
		return true
	SaveManager.save_game()
	get_tree().quit()
	return true

func _build_ui() -> void:
	# Full-bleed epic key art
	var bg := TextureRect.new()
	bg.texture = load("res://assets/textures/backgrounds/menu_bg.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	# Smooth horizontal gradient fade behind buttons so art breathes cleanly
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.02, 0.06, 0.78), Color(0.03, 0.02, 0.06, 0.42), Color(0.03, 0.02, 0.06, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 16
	gtex.fill_from = Vector2(0, 0.5)
	gtex.fill_to = Vector2(1, 0.5)
	var shade := TextureRect.new()
	shade.texture = gtex
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 680
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Floating atmospheric embers
	var embers := CPUParticles2D.new()
	embers.position = Vector2(280, 680)
	embers.amount = 14 if bool(SaveManager.get_setting("battery_saver", false)) else 32
	embers.lifetime = 4.6
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(460, 40)
	embers.direction = Vector2(0.35, -1.0)
	embers.spread = 30.0
	embers.gravity = Vector2(0, -10)
	embers.initial_velocity_min = 38.0
	embers.initial_velocity_max = 90.0
	embers.scale_amount_min = 2.5
	embers.scale_amount_max = 5.5
	embers.color = Color(1.0, 0.52, 0.16, 0.72)
	add_child(embers)

	# Top-right Soul Crystal counter + Version badge
	_crystal_pill = UITheme.make_crystal_pill(SaveManager.get_crystals())
	_crystal_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_crystal_pill.offset_left = -165
	_crystal_pill.offset_right = -24
	_crystal_pill.offset_top = 20
	_crystal_pill.offset_bottom = 60
	add_child(_crystal_pill)

	# Main Left Column
	var col := VBoxContainer.new()
	col.position = Vector2(64, 52)
	col.custom_minimum_size = Vector2(360, 600)
	col.add_theme_constant_override("separation", 12)
	add_child(col)

	var crest_row := HBoxContainer.new()
	crest_row.add_theme_constant_override("separation", 12)
	var icon_tex := TextureRect.new()
	icon_tex.texture = load("res://assets/icons/icon_96.png")
	icon_tex.custom_minimum_size = Vector2(66, 66)
	icon_tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	crest_row.add_child(icon_tex)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	var t1 := UITheme.make_label("DEMONFALL", 42, UITheme.COL_GOLD_BRIGHT, true)
	var t2 := UITheme.make_label("LAST BASTION", 19, UITheme.COL_ICE, true)
	title_box.add_child(t1)
	title_box.add_child(t2)
	crest_row.add_child(title_box)
	col.add_child(crest_row)

	var sep := ColorRect.new()
	sep.color = UITheme.COL_GOLD
	sep.custom_minimum_size = Vector2(330, 2)
	col.add_child(sep)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	col.add_child(sp)

	var b_camp := _menu_btn("CAMPAIGN", "crimson", 21, true)
	b_camp.pressed.connect(func(): SceneManager.go_to("res://src/ui/CampaignMap.tscn", false))
	col.add_child(b_camp)

	var b_endless := _menu_btn("ENDLESS SURVIVAL", "sapphire", 17, false)
	b_endless.pressed.connect(_open_endless)
	col.add_child(b_endless)

	var b_daily := _menu_btn("DAILY CHALLENGE", "gold", 17, false)
	b_daily.pressed.connect(_open_daily)
	col.add_child(b_daily)

	var row_meta := HBoxContainer.new()
	row_meta.add_theme_constant_override("separation", 10)
	var b_armory := _menu_btn("ARMORY", "slate", 16, false, 165)
	b_armory.pressed.connect(_open_armory)
	var b_ach := _menu_btn("ACHIEVEMENTS", "slate", 15, false, 165)
	b_ach.pressed.connect(_open_achievements)
	row_meta.add_child(b_armory)
	row_meta.add_child(b_ach)
	col.add_child(row_meta)

	var row_sys := HBoxContainer.new()
	row_sys.add_theme_constant_override("separation", 10)
	var b_set := _menu_btn("SETTINGS", "slate", 16, false, 165)
	b_set.pressed.connect(_open_settings)
	var b_quit := _menu_btn("QUIT", "slate", 16, false, 165)
	b_quit.pressed.connect(func():
		SaveManager.save_game()
		get_tree().quit()
	)
	row_sys.add_child(b_set)
	row_sys.add_child(b_quit)
	col.add_child(row_sys)

	var foot := UITheme.make_label("v1.0.0  •  20 Campaign Levels  •  6 Tower Classes  •  8 Demon Species", 13, Color(0.84, 0.80, 0.78, 0.78))
	foot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	foot.offset_left = -460
	foot.offset_right = -24
	foot.offset_top = -34
	foot.offset_bottom = -12
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(foot)

	_modal_root = Control.new()
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_root)

func _menu_btn(label: String, variant: String, fsize: int, title_font: bool, width: float = 340.0) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(width, 50)
	UITheme.style_button(b, variant, fsize, title_font)
	return b

func _on_crystals_changed(val: int) -> void:
	if is_instance_valid(_crystal_pill):
		var lbl := _crystal_pill.find_child("Value", true, false) as Label
		if lbl:
			lbl.text = str(val)

func _open_modal(node: Control) -> void:
	_close_modal()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.add_child(node)

func _close_modal() -> void:
	for c in _modal_root.get_children():
		c.queue_free()
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _open_armory() -> void:
	var p := ArmoryPanel.new()
	p.close_requested.connect(_close_modal)
	_open_modal(p)

func _open_achievements() -> void:
	var p := AchievementsPanel.new()
	p.close_requested.connect(_close_modal)
	_open_modal(p)

func _open_settings() -> void:
	var p := SettingsPanel.new()
	p.close_requested.connect(_close_modal)
	_open_modal(p)

func _open_endless() -> void:
	var p := EndlessPanel.new()
	p.close_requested.connect(_close_modal)
	_open_modal(p)

func _open_daily() -> void:
	var p := DailyChallengePanel.new()
	p.close_requested.connect(_close_modal)
	_open_modal(p)
