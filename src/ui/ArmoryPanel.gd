extends Control
## Soul Crystals Armory: unlock towers, permanent tower stat upgrades, abilities, and environments.
class_name ArmoryPanel

signal close_requested()

var _tab: String = "towers"
var _body: VBoxContainer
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
	frame.offset_left = -460
	frame.offset_right = 460
	frame.offset_top = -295
	frame.offset_bottom = 295
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD, 3, 14))
	add_child(frame)
	EventBus.crystals_changed.connect(func(v): if is_instance_valid(_crystal_lbl): _crystal_lbl.text = str(v))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	frame.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr.add_child(UITheme.make_label("ROYAL ARMORY", 26, UITheme.COL_GOLD_BRIGHT, true))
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

	# Tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	for t in [["towers", "TOWERS & UPGRADES"], ["abilities", "COMMANDER ABILITIES"], ["realms", "ENVIRONMENTS"]]:
		var b := Button.new()
		b.text = t[1]
		b.custom_minimum_size = Vector2(210, 42)
		UITheme.style_button(b, "gold" if _tab == t[0] else "slate", 14)
		var key: String = t[0]
		b.pressed.connect(func():
			_tab = key
			_rebuild_tabs_and_body(tabs)
		)
		tabs.add_child(b)
	root.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)

	_populate()

func _rebuild_tabs_and_body(tabs: HBoxContainer) -> void:
	var keys := ["towers", "abilities", "realms"]
	for i in range(tabs.get_child_count()):
		UITheme.style_button(tabs.get_child(i) as Button, "gold" if _tab == keys[i] else "slate", 14)
	_populate()

func _populate() -> void:
	for c in _body.get_children():
		c.queue_free()
	if _tab == "towers":
		for tid in GameData.TOWER_ORDER:
			_add_tower_row(tid)
	elif _tab == "abilities":
		for aid in GameData.ABILITY_ORDER:
			_add_ability_row(aid)
	else:
		for eid in ["cursed_forest", "burning_wasteland", "frozen_underworld"]:
			_add_env_row(eid)

func _add_tower_row(tid: String) -> void:
	var tdef: Dictionary = GameData.TOWERS[tid]
	var unlocked := SaveManager.is_tower_unlocked(tid)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_GOLD_DIM if unlocked else Color(0.35, 0.30, 0.42), 2, 10))
	_body.add_child(card)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)

	var ic := TextureRect.new()
	ic.texture = load("res://assets/textures/towers/%s_2.png" % tid)
	ic.custom_minimum_size = Vector2(72, 72)
	ic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)

	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(260, 0)
	info.add_child(UITheme.make_label(str(tdef["name"]), 18, tdef["color"] if unlocked else UITheme.COL_TEXT_MUTED, true))
	var desc := UITheme.make_label(str(tdef["desc"]), 13, UITheme.COL_TEXT_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	hb.add_child(info)

	if not unlocked:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(sp)
		var cost := int(tdef["unlock_cost"])
		var ub := Button.new()
		ub.text = "UNLOCK (%d ◆)" % cost
		ub.custom_minimum_size = Vector2(180, 46)
		UITheme.style_button(ub, "gold" if SaveManager.get_crystals() >= cost else "slate", 15)
		ub.disabled = SaveManager.get_crystals() < cost
		ub.pressed.connect(func():
			if SaveManager.unlock_tower(tid):
				AudioManager.play_sfx("sfx_tower_upgrade")
				_populate()
		)
		hb.add_child(ub)
	else:
		var arm: Dictionary = SaveManager.get_tower_armory(tid)
		for stat_pair in [["damage", "DMG"], ["range", "RNG"], ["speed", "SPD"]]:
			var sk: String = stat_pair[0]
			var lv := int(arm.get(sk, 0))
			var cost := GameData.get_armory_upgrade_cost(lv)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UITheme.make_label("%s  Lv.%d/%d" % [stat_pair[1], lv, GameData.MAX_ARMORY_LEVEL], 13, UITheme.COL_GOLD_BRIGHT, false, true))
			var b := Button.new()
			b.custom_minimum_size = Vector2(118, 38)
			if lv >= GameData.MAX_ARMORY_LEVEL:
				b.text = "MAX"
				b.disabled = true
				UITheme.style_button(b, "emerald", 13)
			else:
				b.text = "+ (%d ◆)" % cost
				b.disabled = SaveManager.get_crystals() < cost
				UITheme.style_button(b, "emerald" if SaveManager.get_crystals() >= cost else "slate", 13)
				b.pressed.connect(func():
					if SaveManager.upgrade_tower_armory(tid, sk):
						AudioManager.play_sfx("sfx_tower_upgrade")
						_populate()
				)
			vb.add_child(b)
			hb.add_child(vb)

func _add_ability_row(aid: String) -> void:
	var adef: Dictionary = GameData.ABILITIES[aid]
	var unlocked := SaveManager.is_ability_unlocked(aid)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, adef["color"] if unlocked else UITheme.COL_GOLD_DIM, 2, 10))
	_body.add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	card.add_child(hb)

	var ic := TextureRect.new()
	ic.texture = load(str(adef["icon"]))
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	hb.add_child(ic)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UITheme.make_label(str(adef["name"]), 19, adef["color"], true))
	info.add_child(UITheme.make_label("%s  (Cooldown: %ds)" % [adef["desc"], int(adef["cooldown"])], 14, UITheme.COL_TEXT_MUTED))
	hb.add_child(info)

	if unlocked:
		hb.add_child(UITheme.make_label("UNLOCKED", 15, Color(0.45, 0.96, 0.62), false, true))
	else:
		var cost := int(adef["unlock_cost"])
		var ub := Button.new()
		ub.text = "UNLOCK (%d ◆)" % cost
		ub.custom_minimum_size = Vector2(180, 46)
		UITheme.style_button(ub, "gold" if SaveManager.get_crystals() >= cost else "slate", 15)
		ub.disabled = SaveManager.get_crystals() < cost
		ub.pressed.connect(func():
			if SaveManager.unlock_ability(aid):
				AudioManager.play_sfx("sfx_ui_confirm")
				_populate()
		)
		hb.add_child(ub)

func _add_env_row(eid: String) -> void:
	var edef: Dictionary = GameData.ENVIRONMENTS[eid]
	var unlocked := SaveManager.is_env_unlocked(eid)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, edef["accent"] if unlocked else UITheme.COL_GOLD_DIM, 2, 10))
	_body.add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	card.add_child(hb)

	var thumb := TextureRect.new()
	thumb.texture = load(str(edef["bg"]))
	thumb.custom_minimum_size = Vector2(138, 78)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hb.add_child(thumb)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UITheme.make_label(str(edef["name"]), 20, edef["accent"], true))
	info.add_child(UITheme.make_label(str(edef["desc"]), 14, UITheme.COL_TEXT_MUTED))
	hb.add_child(info)

	if unlocked:
		hb.add_child(UITheme.make_label("UNLOCKED", 15, Color(0.45, 0.96, 0.62), false, true))
	else:
		var cost := int(edef["unlock_crystals"])
		var ub := Button.new()
		ub.text = "UNLOCK EARLY (%d ◆)" % cost
		ub.custom_minimum_size = Vector2(215, 46)
		UITheme.style_button(ub, "gold" if SaveManager.get_crystals() >= cost else "slate", 14)
		ub.disabled = SaveManager.get_crystals() < cost
		ub.pressed.connect(func():
			if SaveManager.unlock_env(eid):
				AudioManager.play_sfx("sfx_ui_confirm")
				_populate()
		)
		hb.add_child(ub)
