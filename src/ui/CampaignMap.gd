extends Control
## Interactive 20-level Realm Campaign Map across Cursed Forest, Burning Wasteland, and Frozen Underworld.

var _selected_level: int = 1
var _drawer: PanelContainer
var _crystal_pill: PanelContainer
var _modal_root: Control
var _pin_buttons: Array[Button] = []
var _trail_layer: Control

func _ready() -> void:
	AudioManager.play_music("music_menu", true, 0.5)
	_selected_level = clampi(int(SaveManager.data["highest_level_cleared"]) + 1, 1, 20)
	_build_ui()
	_refresh_drawer()
	EventBus.crystals_changed.connect(_on_crystals_changed)
	SceneManager.push_back_handler(_on_back_pressed)

func _exit_tree() -> void:
	SceneManager.pop_back_handler(_on_back_pressed)

func _on_back_pressed() -> bool:
	if _modal_root.get_child_count() > 0:
		_close_modal()
		return true
	SceneManager.go_to("res://src/ui/MainMenu.tscn", false)
	return true

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/textures/backgrounds/campaign_map_bg.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	# Drawn trail connecting all 20 pins
	_trail_layer = Control.new()
	_trail_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trail_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail_layer.draw.connect(_draw_trail)
	add_child(_trail_layer)

	# Region labels positioned safely left of the briefing drawer
	for item in [
		{"text": "CURSED FOREST", "x": 85, "col": Color(0.62, 0.96, 0.68)},
		{"text": "BURNING WASTELAND", "x": 400, "col": Color(1.0, 0.62, 0.30)},
		{"text": "FROZEN UNDERWORLD", "x": 725, "col": Color(0.58, 0.90, 1.0)},
	]:
		var rl := UITheme.make_label(item["text"], 17, item["col"], true)
		rl.position = Vector2(item["x"], 72)
		add_child(rl)

	# 20 Interactive Level Pins
	var levels := GameData.get_levels()
	for lv in levels:
		var num: int = int(lv["number"])
		var norm: Vector2 = lv["map_pos"]
		var pos := Vector2(norm.x * 970.0 + 18.0, norm.y * 570.0 + 96.0)
		var unlocked := SaveManager.is_level_unlocked(num)
		var stars := SaveManager.get_level_stars(num)
		var is_boss := str(lv["boss_id"]) != ""

		var b := Button.new()
		var sz := 50.0 if is_boss else 42.0
		b.custom_minimum_size = Vector2(sz, sz)
		b.size = Vector2(sz, sz)
		b.position = pos - b.size * 0.5
		b.text = str(num) if unlocked else "×"
		var variant := "crimson" if is_boss and unlocked else ("emerald" if stars >= 3 else ("gold" if stars > 0 else ("sapphire" if unlocked else "slate")))
		UITheme.style_button(b, variant, 16 if is_boss else 14, true)
		b.disabled = not unlocked
		var cap := num
		b.pressed.connect(func():
			_selected_level = cap
			_refresh_drawer()
			_trail_layer.queue_redraw()
		)
		add_child(b)
		_pin_buttons.append(b)

		if stars > 0:
			var star_str := ""
			for s in range(3):
				star_str += "★" if s < stars else "☆"
			var sl := UITheme.make_label(star_str, 13, UITheme.COL_GOLD_BRIGHT, false, true)
			sl.position = Vector2(pos.x - 22, pos.y + sz * 0.5 - 2)
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.size = Vector2(44, 18)
			add_child(sl)

	# Top Header Bar
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 62
	top.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.05, 0.04, 0.08, 0.90), UITheme.COL_GOLD_DIM, 2, 0))
	add_child(top)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	top.add_child(hb)

	var b_back := Button.new()
	b_back.text = "◀ MENU"
	b_back.custom_minimum_size = Vector2(115, 42)
	UITheme.style_button(b_back, "slate", 14)
	b_back.pressed.connect(func(): SceneManager.go_to("res://src/ui/MainMenu.tscn", false))
	hb.add_child(b_back)

	hb.add_child(UITheme.make_label("CAMPAIGN MAP", 24, UITheme.COL_GOLD_BRIGHT, true))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	var total_stars := 0
	for k in SaveManager.data["level_stars"].keys():
		total_stars += int(SaveManager.data["level_stars"][k])
	hb.add_child(UITheme.make_label("★ %d / 60" % total_stars, 17, UITheme.COL_GOLD_BRIGHT, false, true))

	var b_armory := Button.new()
	b_armory.text = "ARMORY"
	b_armory.custom_minimum_size = Vector2(115, 42)
	UITheme.style_button(b_armory, "gold", 14)
	b_armory.pressed.connect(func():
		var p := ArmoryPanel.new()
		p.close_requested.connect(_close_modal)
		_open_modal(p)
	)
	hb.add_child(b_armory)

	_crystal_pill = UITheme.make_crystal_pill(SaveManager.get_crystals())
	hb.add_child(_crystal_pill)

	# Right-side Level Briefing Drawer
	_drawer = PanelContainer.new()
	_drawer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_drawer.offset_left = -286
	_drawer.offset_right = -14
	_drawer.offset_top = 74
	_drawer.offset_bottom = -18
	_drawer.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.94), UITheme.COL_GOLD, 2, 12))
	add_child(_drawer)

	_modal_root = Control.new()
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_root)

func _draw_trail() -> void:
	var levels := GameData.get_levels()
	var pts := PackedVector2Array()
	for lv in levels:
		var norm: Vector2 = lv["map_pos"]
		pts.append(Vector2(norm.x * 970.0 + 18.0, norm.y * 570.0 + 96.0))
	for i in range(pts.size() - 1):
		var col := Color(0.95, 0.78, 0.34, 0.85) if SaveManager.is_level_unlocked(i + 2) else Color(0.42, 0.38, 0.48, 0.55)
		_trail_layer.draw_line(pts[i], pts[i + 1], Color(0.04, 0.03, 0.06, 0.7), 6.0)
		_trail_layer.draw_line(pts[i], pts[i + 1], col, 3.0)
	var sel_pt := pts[_selected_level - 1]
	_trail_layer.draw_arc(sel_pt, 30.0, 0.0, TAU, 32, Color(1.0, 0.90, 0.46, 0.95), 3.0)

func _refresh_drawer() -> void:
	for c in _drawer.get_children():
		c.queue_free()
	var lv := GameData.get_level(_selected_level)
	var env: Dictionary = GameData.ENVIRONMENTS[str(lv["env"])]
	var stars := SaveManager.get_level_stars(_selected_level)
	var unlocked := SaveManager.is_level_unlocked(_selected_level)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_drawer.add_child(v)

	v.add_child(UITheme.make_label("LEVEL %d" % _selected_level, 14, env["accent"], false, true))
	var title := UITheme.make_label(str(lv["name"]), 22, UITheme.COL_GOLD_BRIGHT, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	v.add_child(UITheme.make_label(str(env["name"]), 14, UITheme.COL_TEXT_MUTED))

	var s_row := HBoxContainer.new()
	for i in range(3):
		var sr := TextureRect.new()
		sr.texture = load("res://assets/textures/ui/icon_star_%s.png" % ("on" if i < stars else "off"))
		sr.custom_minimum_size = Vector2(28, 28)
		sr.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		s_row.add_child(sr)
	v.add_child(s_row)

	var sep := ColorRect.new()
	sep.color = UITheme.COL_GOLD_DIM
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)

	v.add_child(UITheme.make_label("Waves: %d" % lv["waves"].size(), 15, UITheme.COL_TEXT, false, true))
	v.add_child(UITheme.make_label("Starting Gold: %d" % int(lv["start_gold"]), 15, Color(1.0, 0.85, 0.35), false, true))
	v.add_child(UITheme.make_label("Reward: +%d Soul Crystals" % int(lv["crystal_reward"]), 15, UITheme.COL_CRYSTAL, false, true))

	var boss_id := str(lv["boss_id"])
	if boss_id != "":
		var b_name := str(GameData.ENEMIES[boss_id]["name"])
		var bw := UITheme.make_label("⚠ BOSS: " + b_name, 14, Color(1.0, 0.42, 0.36), false, true)
		bw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(bw)

	var desc := UITheme.make_label(str(env["desc"]), 13, UITheme.COL_TEXT_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)

	var seen_types := {}
	for w in lv["waves"]:
		for g in w["groups"]:
			seen_types[str(g["type"])] = true
	var e_lbl := UITheme.make_label("Threats: " + str(seen_types.size()) + " demon classes", 13, UITheme.COL_TEXT)
	v.add_child(e_lbl)

	var best_t := float(SaveManager.data["level_best_time"].get(str(_selected_level), 0.0))
	if best_t > 0.0:
		v.add_child(UITheme.make_label("Best Clear: %ds" % int(best_t), 13, Color(0.68, 0.94, 0.72)))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var b_play := Button.new()
	b_play.custom_minimum_size = Vector2(0, 54)
	b_play.text = ("REPLAY LEVEL" if stars > 0 else "DEFEND!") if unlocked else "LOCKED"
	UITheme.style_button(b_play, "crimson" if unlocked else "slate", 18, true)
	b_play.disabled = not unlocked
	b_play.pressed.connect(func(): SceneManager.start_campaign_level(_selected_level))
	v.add_child(b_play)

func _on_crystals_changed(val: int) -> void:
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
