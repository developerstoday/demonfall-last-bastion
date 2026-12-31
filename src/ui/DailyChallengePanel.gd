extends Control
## Daily Challenge briefing modal driven by deterministic UTC date seed.
class_name DailyChallengePanel

signal close_requested()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.80)
	add_child(dim)

	var daily := GameData.get_daily_challenge()
	var env_name := str(GameData.ENVIRONMENTS[str(daily["env"])]["name"])
	var done_today := str(SaveManager.data["daily"]["last_completed_date"]) == str(daily["date"])

	var frame := PanelContainer.new()
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -330
	frame.offset_right = 330
	frame.offset_top = -235
	frame.offset_bottom = 235
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD_BRIGHT, 3, 14))
	add_child(frame)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	frame.add_child(v)

	v.add_child(UITheme.make_label("DAILY CHALLENGE", 26, UITheme.COL_GOLD_BRIGHT, true))
	v.add_child(UITheme.make_label("Date (UTC): %s  •  Realm: %s" % [daily["date"], env_name], 14, UITheme.COL_TEXT_MUTED))

	var mod_box := PanelContainer.new()
	mod_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_ALT, UITheme.COL_GOLD_DIM, 2, 8))
	var mv := VBoxContainer.new()
	mv.add_child(UITheme.make_label("Modifier: " + str(daily["modifier"]["name"]), 17, Color(1.0, 0.72, 0.30), false, true))
	var md := UITheme.make_label(str(daily["modifier"]["desc"]), 14, UITheme.COL_TEXT)
	md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(md)
	mod_box.add_child(mv)
	v.add_child(mod_box)

	v.add_child(UITheme.make_label("Waves: %d  •  Lives: %d  •  Start Gold: %d" % [daily["waves"].size(), int(daily["lives"]), int(daily["start_gold"])], 15, UITheme.COL_TEXT))
	v.add_child(UITheme.make_label("Reward: +%d Soul Crystals%s" % [int(daily["crystal_reward"]), " (Cleared today — 25% replay)" if done_today else ""], 15, UITheme.COL_CRYSTAL, false, true))
	v.add_child(UITheme.make_label("Streak: %d  •  Total Cleared: %d" % [int(SaveManager.data["daily"]["streak"]), int(SaveManager.data["daily"]["completed_count"])], 14, Color(0.68, 0.96, 0.72)))

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var b_cancel := Button.new()
	b_cancel.text = "BACK"
	b_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_cancel.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(b_cancel, "slate", 15)
	b_cancel.pressed.connect(func(): close_requested.emit())
	hb.add_child(b_cancel)

	var b_go := Button.new()
	b_go.text = "REPLAY TRIAL" if done_today else "ACCEPT TRIAL"
	b_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_go.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(b_go, "gold", 16, true)
	b_go.pressed.connect(func(): SceneManager.start_daily_challenge())
	hb.add_child(b_go)
	v.add_child(hb)
