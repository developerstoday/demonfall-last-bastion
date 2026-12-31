extends Control
## Endless Survival overview modal showing personal best records before entering battle.
class_name EndlessPanel

signal close_requested()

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
	frame.offset_left = -310
	frame.offset_right = 310
	frame.offset_top = -220
	frame.offset_bottom = 220
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_ICE, 3, 14))
	add_child(frame)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	frame.add_child(v)

	v.add_child(UITheme.make_label("ENDLESS SURVIVAL", 26, UITheme.COL_ICE, true))
	var d := UITheme.make_label("Face relentless escalating waves of demons and milestone bosses. How long can the Last Bastion stand?", 14, UITheme.COL_TEXT_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)

	var e: Dictionary = SaveManager.data["endless"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	for row in [
		["Highest Wave", str(int(e["highest_wave"]))],
		["Total Demons Slain", str(int(e["total_kills"]))],
		["Highest Score", str(int(e["high_score"]))],
		["Best Survival Time", "%ds" % int(e["best_time_sec"])],
	]:
		grid.add_child(UITheme.make_label(row[0], 15, UITheme.COL_TEXT_MUTED))
		grid.add_child(UITheme.make_label(row[1], 17, UITheme.COL_GOLD_BRIGHT, false, true))
	v.add_child(grid)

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
	b_go.text = "ENTER BATTLE"
	b_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_go.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(b_go, "sapphire", 16, true)
	b_go.pressed.connect(func(): SceneManager.start_endless())
	hb.add_child(b_go)
	v.add_child(hb)
