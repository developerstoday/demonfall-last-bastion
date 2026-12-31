extends Control
## Settings modal: separate Music/SFX sliders, screen shake, damage numbers,
## low-end Android battery saver mode, privacy policy viewer, and progress reset.
class_name SettingsPanel

signal close_requested()

var _confirm_reset: bool = false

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
	frame.offset_left = -330
	frame.offset_right = 330
	frame.offset_top = -255
	frame.offset_bottom = 255
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD, 3, 14))
	add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	frame.add_child(root)

	var hdr := HBoxContainer.new()
	hdr.add_child(UITheme.make_label("SETTINGS", 26, UITheme.COL_GOLD_BRIGHT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var close_b := Button.new()
	close_b.text = "DONE"
	close_b.custom_minimum_size = Vector2(96, 40)
	UITheme.style_button(close_b, "gold", 14)
	close_b.pressed.connect(func(): close_requested.emit())
	hdr.add_child(close_b)
	root.add_child(hdr)

	_add_slider(root, "Music Volume", "music_volume")
	_add_slider(root, "SFX Volume", "sfx_volume")
	_add_toggle(root, "Screen Shake on Impacts", "screen_shake")
	_add_toggle(root, "Floating Damage Numbers", "damage_numbers")
	_add_toggle(root, "Battery Saver (Reduced Particles)", "battery_saver")

	var sep := ColorRect.new()
	sep.color = UITheme.COL_GOLD_DIM
	sep.custom_minimum_size = Vector2(0, 1)
	root.add_child(sep)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	var b_priv := Button.new()
	b_priv.text = "PRIVACY POLICY"
	b_priv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_priv.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(b_priv, "sapphire", 14)
	b_priv.pressed.connect(_show_privacy)
	foot.add_child(b_priv)

	var b_reset := Button.new()
	b_reset.text = "RESET PROGRESS"
	b_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_reset.custom_minimum_size = Vector2(0, 44)
	UITheme.style_button(b_reset, "crimson", 14)
	b_reset.pressed.connect(func():
		if not _confirm_reset:
			_confirm_reset = true
			b_reset.text = "TAP AGAIN TO CONFIRM"
		else:
			SaveManager.reset_progress()
			_confirm_reset = false
			b_reset.text = "PROGRESS RESET ✓"
			b_reset.disabled = true
	)
	foot.add_child(b_reset)
	root.add_child(foot)

	var note := UITheme.make_label("Monetization & Ads: Disabled in development build. Progress saves locally on device.", 12, UITheme.COL_TEXT_MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(note)

func _add_slider(parent: VBoxContainer, label_txt: String, key: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	var lbl := UITheme.make_label(label_txt, 16, UITheme.COL_TEXT, false, true)
	lbl.custom_minimum_size = Vector2(180, 0)
	hb.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = float(SaveManager.get_setting(key, 0.8))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sl)
	var pct := UITheme.make_label("%d%%" % int(sl.value * 100), 15, UITheme.COL_GOLD_BRIGHT, false, true)
	pct.custom_minimum_size = Vector2(50, 0)
	hb.add_child(pct)
	sl.value_changed.connect(func(v: float):
		pct.text = "%d%%" % int(round(v * 100))
		SaveManager.set_setting(key, v)
		if key == "sfx_volume":
			AudioManager.play_sfx("sfx_ui_click", 0.04, -4.0)
	)
	parent.add_child(hb)

func _add_toggle(parent: VBoxContainer, label_txt: String, key: String) -> void:
	var cb := CheckButton.new()
	cb.text = label_txt
	cb.button_pressed = bool(SaveManager.get_setting(key, true))
	cb.add_theme_font_override("font", UITheme.font_bold())
	cb.add_theme_font_size_override("font_size", 16)
	cb.add_theme_color_override("font_color", UITheme.COL_TEXT)
	cb.toggled.connect(func(v: bool):
		SaveManager.set_setting(key, v)
		AudioManager.play_sfx("sfx_ui_click", 0.05, -6.0)
	)
	parent.add_child(cb)

func _show_privacy() -> void:
	var pop := PanelContainer.new()
	pop.set_anchors_preset(Control.PRESET_CENTER)
	pop.offset_left = -300
	pop.offset_right = 300
	pop.offset_top = -180
	pop.offset_bottom = 180
	pop.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.99), UITheme.COL_ICE, 2, 12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UITheme.make_label("PRIVACY SUMMARY", 20, UITheme.COL_ICE, true))
	var txt := UITheme.make_label(
		"Demonfall: Last Bastion stores your game progress, upgrades, achievements, and audio settings locally on your device only. " +
		"This development build collects NO personal data, transmits NO telemetry, and has advertising and in-app billing disabled. " +
		"Before any Play Store release with AdMob or Play Billing enabled, the updated privacy policy URL will be displayed here.",
		14, UITheme.COL_TEXT)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(txt)
	var b := Button.new()
	b.text = "CLOSE"
	b.custom_minimum_size = Vector2(120, 40)
	UITheme.style_button(b, "slate", 14)
	b.pressed.connect(pop.queue_free)
	v.add_child(b)
	pop.add_child(v)
	add_child(pop)
