extends Control
## Achievements list with progress bars and claimable Soul Crystal rewards.
class_name AchievementsPanel

signal close_requested()

var _list: VBoxContainer
var _crystal_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.80)
	add_child(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -430
	frame.offset_right = 430
	frame.offset_top = -280
	frame.offset_bottom = 280
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD, 3, 14))
	add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	frame.add_child(root)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr.add_child(UITheme.make_label("ACHIEVEMENTS", 26, UITheme.COL_GOLD_BRIGHT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var pill := UITheme.make_crystal_pill(SaveManager.get_crystals())
	_crystal_lbl = pill.find_child("Value", true, false) as Label
	hdr.add_child(pill)
	var close_b := Button.new()
	close_b.text = "CLOSE"
	close_b.custom_minimum_size = Vector2(96, 40)
	UITheme.style_button(close_b, "slate", 14)
	close_b.pressed.connect(func(): close_requested.emit())
	hdr.add_child(close_b)
	root.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	_populate()

func _populate() -> void:
	for c in _list.get_children():
		c.queue_free()
	var claimed: Array = SaveManager.data["achievements_claimed"]
	var stats: Dictionary = SaveManager.data["stats"]
	for a in GameData.ACHIEVEMENTS:
		var id: String = str(a["id"])
		var goal := int(a["goal"])
		var cur := mini(goal, int(stats.get(str(a["stat"]), 0)))
		var is_claimed := id in claimed
		var ready := cur >= goal and not is_claimed

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_GOLD_BRIGHT if ready else (Color(0.28, 0.56, 0.36) if is_claimed else UITheme.COL_GOLD_DIM), 2, 10))
		_list.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		card.add_child(hb)

		var star := TextureRect.new()
		star.texture = load("res://assets/textures/ui/icon_star_%s.png" % ("on" if cur >= goal else "off"))
		star.custom_minimum_size = Vector2(36, 36)
		star.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		hb.add_child(star)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(UITheme.make_label("%s  (%d/%d)" % [a["title"], cur, goal], 16, UITheme.COL_GOLD_BRIGHT if ready else UITheme.COL_TEXT, false, true))
		vb.add_child(UITheme.make_label(str(a["desc"]), 13, UITheme.COL_TEXT_MUTED))
		hb.add_child(vb)

		var b := Button.new()
		b.custom_minimum_size = Vector2(148, 42)
		if is_claimed:
			b.text = "CLAIMED ✓"
			b.disabled = true
			UITheme.style_button(b, "emerald", 13)
		elif ready:
			b.text = "CLAIM +%d ◆" % int(a["reward"])
			UITheme.style_button(b, "gold", 14)
			b.pressed.connect(func():
				SaveManager.claim_achievement(id)
				AudioManager.play_sfx("sfx_ui_confirm")
				_crystal_lbl.text = str(SaveManager.get_crystals())
				_populate()
			)
		else:
			b.text = "+%d ◆" % int(a["reward"])
			b.disabled = true
			UITheme.style_button(b, "slate", 13)
		hb.add_child(b)
