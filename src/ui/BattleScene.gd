extends Node2D
## Complete playable Battle Scene integrating LevelBuilder, WaveManager, pooled Enemies/Projectiles/VFX,
## Towers, Commander Abilities, Tutorial hints, Boss HP bar, responsive dark-fantasy HUD, and Victory/Defeat flows.
class_name BattleScene

var mode: String = "campaign"  # "campaign", "endless", "daily"
var level_def: Dictionary = {}
var level_num: int = 1
var gold: int = 240
var lives: int = 20
var max_lives: int = 20
var speed_mult: float = 1.0
var battle_time: float = 0.0
var score: int = 0
var kills_this_run: int = 0
var crystals_from_kills: int = 0
var battle_over: bool = false
var is_paused: bool = false

# Active entities
var enemies: Array = []
var towers: Array = []
var active_projectiles: Array = []
var active_vfx: Array = []
var occupied_pads: Dictionary = {}  # pad_idx -> Tower
var selected_build_tower: String = ""
var selected_tower: Tower = null
var active_ability_aim: String = ""
var ability_cooldowns: Dictionary = {"holy_explosion": 0.0, "time_freeze": 0.0, "meteor_strike": 0.0}
var global_freeze_timer: float = 0.0
var daily_modifier: String = ""

# Shake & world layers
var _shake_mag: float = 0.0
var _shake_time: float = 0.0
var _world: Node2D
var _level_builder: LevelBuilder
var _wave_mgr: WaveManager
var _enemy_pool: ObjectPool
var _proj_pool: ObjectPool
var _vfx_pool: ObjectPool
var _freeze_tint: ColorRect

# UI references
var _hud_layer: CanvasLayer
var _lbl_wave: Label
var _lbl_enemies: Label
var _lbl_lives: Label
var _lbl_gold: Label
var _lbl_crystals: Label
var _btn_speed: Button
var _btn_call_wave: Button
var _preview_lbl: Label
var _boss_bar_box: PanelContainer
var _boss_name_lbl: Label
var _boss_bar: ProgressBar
var _tower_cards: Dictionary = {}
var _ability_btns: Dictionary = {}
var _inspector: PanelContainer
var _tutorial_box: PanelContainer
var _tutorial_lbl: Label
var _tutorial_step: int = 0
var _reticle: Node2D
var _overlay_root: Control
var _active_boss: Enemy = null

func _ready() -> void:
	_load_config()
	_setup_world()
	_setup_pools()
	_setup_hud()
	_connect_signals()
	SceneManager.push_back_handler(_on_back_pressed)

	var env_music := str(GameData.ENVIRONMENTS[str(level_def["env"])]["music"])
	AudioManager.play_music(env_music, true, 0.7)
	_refresh_hud()
	_update_tutorial()

func _exit_tree() -> void:
	SceneManager.pop_back_handler(_on_back_pressed)
	get_tree().paused = false

func _load_config() -> void:
	var cfg := SceneManager.pending_battle_config
	mode = str(cfg.get("mode", "campaign"))
	if mode == "endless":
		var env_id := str(cfg.get("env", "burning_wasteland"))
		var tmpl: Dictionary = GameData.PATH_TEMPLATES[5]
		level_def = {
			"number": 0, "name": "Endless Siege", "env": env_id,
			"waypoints": tmpl["waypoints"].duplicate(), "pads": tmpl["pads"].duplicate(),
			"start_gold": 380, "lives": 20, "crystal_reward": 0, "boss_id": "",
			"waves": [GameData.generate_endless_wave(1)], "is_tutorial": false,
		}
		level_num = 0
	elif mode == "daily":
		level_def = cfg.get("daily", GameData.get_daily_challenge())
		daily_modifier = str(level_def.get("modifier", {}).get("name", ""))
		level_num = 0
	else:
		level_num = int(cfg.get("level_num", 1))
		level_def = GameData.get_level(level_num)

	gold = int(level_def["start_gold"])
	lives = int(level_def["lives"])
	max_lives = lives
	battle_over = false
	is_paused = false
	battle_time = 0.0
	kills_this_run = 0
	crystals_from_kills = 0
	score = 0
	global_freeze_timer = 0.0

func _setup_world() -> void:
	_world = Node2D.new()
	add_child(_world)

	_level_builder = LevelBuilder.new()
	_level_builder.build(level_def, _on_pad_clicked)
	_world.add_child(_level_builder)

	_wave_mgr = WaveManager.new()
	_wave_mgr.setup(level_def["waves"], mode == "endless", self)
	add_child(_wave_mgr)

	# Aiming reticle drawn above world during ability cast
	_reticle = Node2D.new()
	_reticle.z_index = 70
	_reticle.visible = false
	_reticle.draw.connect(func():
		if active_ability_aim != "":
			var adef: Dictionary = GameData.ABILITIES[active_ability_aim]
			var r := float(adef["radius"])
			var c: Color = adef["color"]
			_reticle.draw_circle(Vector2.ZERO, r, Color(c.r, c.g, c.b, 0.16))
			_reticle.draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, c, 3.0)
			_reticle.draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 24, Color.WHITE, 2.0)
	)
	_world.add_child(_reticle)

func _setup_pools() -> void:
	_enemy_pool = ObjectPool.new()
	_enemy_pool.setup(func(): return Enemy.new(), _world, 28)
	add_child(_enemy_pool)

	_proj_pool = ObjectPool.new()
	_proj_pool.setup(func(): return Projectile.new(), _world, 36)
	add_child(_proj_pool)

	_vfx_pool = ObjectPool.new()
	_vfx_pool.setup(func(): return VfxEffect.new(), _world, 40)
	add_child(_vfx_pool)

func _connect_signals() -> void:
	EventBus.wave_changed.connect(_on_wave_changed)
	EventBus.wave_preview_ready.connect(_on_wave_preview)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_hp_changed.connect(_on_boss_hp_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)

func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	# Full-screen frost tint during Time Freeze
	_freeze_tint = ColorRect.new()
	_freeze_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_freeze_tint.color = Color(0.28, 0.72, 1.0, 0.16)
	_freeze_tint.visible = false
	_freeze_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_freeze_tint)

	# === TOP HUD BAR ===
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 58
	top.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.045, 0.04, 0.075, 0.90), UITheme.COL_GOLD_DIM, 2, 0))
	root.add_child(top)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	top.add_child(hb)

	var title_txt := str(level_def["name"]) if mode != "campaign" else ("Lv.%d %s" % [level_num, level_def["name"]])
	hb.add_child(UITheme.make_label(title_txt, 17, UITheme.COL_GOLD_BRIGHT, true))

	_lbl_wave = UITheme.make_label("Wave 0/%d" % level_def["waves"].size(), 16, UITheme.COL_TEXT, false, true)
	hb.add_child(_lbl_wave)

	hb.add_child(_make_hud_icon("icon_skull.png"))
	_lbl_enemies = UITheme.make_label("0", 16, Color(1.0, 0.64, 0.56), false, true)
	hb.add_child(_lbl_enemies)

	hb.add_child(_make_hud_icon("icon_heart.png"))
	_lbl_lives = UITheme.make_label("%d/%d" % [lives, max_lives], 16, Color(1.0, 0.48, 0.52), false, true)
	hb.add_child(_lbl_lives)

	hb.add_child(_make_hud_icon("icon_gold.png"))
	_lbl_gold = UITheme.make_label(str(gold), 17, UITheme.COL_GOLD_BRIGHT, false, true)
	hb.add_child(_lbl_gold)

	hb.add_child(_make_hud_icon("icon_crystal.png"))
	_lbl_crystals = UITheme.make_label(str(SaveManager.get_crystals()), 16, UITheme.COL_CRYSTAL, false, true)
	hb.add_child(_lbl_crystals)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)

	_btn_speed = Button.new()
	_btn_speed.text = "1x"
	_btn_speed.custom_minimum_size = Vector2(62, 38)
	UITheme.style_button(_btn_speed, "slate", 14)
	_btn_speed.pressed.connect(func():
		speed_mult = 2.0 if speed_mult < 1.5 else 1.0
		_btn_speed.text = "2x" if speed_mult > 1.5 else "1x"
		UITheme.style_button(_btn_speed, "gold" if speed_mult > 1.5 else "slate", 14)
	)
	hb.add_child(_btn_speed)

	var b_pause := Button.new()
	b_pause.text = "❚❚"
	b_pause.custom_minimum_size = Vector2(54, 38)
	UITheme.style_button(b_pause, "slate", 14)
	b_pause.pressed.connect(toggle_pause)
	hb.add_child(b_pause)

	# === WAVE PREVIEW & CALL EARLY ===
	var wave_box := PanelContainer.new()
	wave_box.position = Vector2(14, 62)
	wave_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.90), UITheme.COL_GOLD_DIM, 2, 8))
	root.add_child(wave_box)
	var wb_h := HBoxContainer.new()
	wb_h.add_theme_constant_override("separation", 10)
	wave_box.add_child(wb_h)
	_preview_lbl = UITheme.make_label("Preparing Wave 1...", 12, UITheme.COL_TEXT)
	wb_h.add_child(_preview_lbl)
	_btn_call_wave = Button.new()
	_btn_call_wave.text = "SEND WAVE"
	_btn_call_wave.custom_minimum_size = Vector2(108, 28)
	UITheme.style_button(_btn_call_wave, "crimson", 12)
	_btn_call_wave.pressed.connect(_on_call_wave_pressed)
	wb_h.add_child(_btn_call_wave)

	# === BOSS HEALTH BAR ===
	_boss_bar_box = PanelContainer.new()
	_boss_bar_box.anchor_left = 0.5
	_boss_bar_box.anchor_right = 0.5
	_boss_bar_box.anchor_top = 0.0
	_boss_bar_box.anchor_bottom = 0.0
	_boss_bar_box.offset_left = -210
	_boss_bar_box.offset_right = 210
	_boss_bar_box.offset_top = 62
	_boss_bar_box.offset_bottom = 104
	_boss_bar_box.visible = false
	_boss_bar_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.04, 0.06, 0.94), Color(1.0, 0.34, 0.28), 2, 8))
	root.add_child(_boss_bar_box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	_boss_bar_box.add_child(bv)
	_boss_name_lbl = UITheme.make_label("BOSS", 12, Color(1.0, 0.72, 0.56), true)
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_boss_name_lbl)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(390, 9)
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color(0.92, 0.16, 0.18)
	bfill.set_corner_radius_all(4)
	_boss_bar.add_theme_stylebox_override("fill", bfill)
	bv.add_child(_boss_bar)

	# === TUTORIAL HINT ===
	_tutorial_box = PanelContainer.new()
	_tutorial_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tutorial_box.offset_left = -260
	_tutorial_box.offset_right = 260
	_tutorial_box.offset_top = 116
	_tutorial_box.visible = false
	_tutorial_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.12, 0.20, 0.94), UITheme.COL_ICE, 2, 10))
	root.add_child(_tutorial_box)
	_tutorial_lbl = UITheme.make_label("", 14, Color(0.92, 0.97, 1.0), false, true)
	_tutorial_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_box.add_child(_tutorial_lbl)

	# === BOTTOM BUILD DECK & ABILITIES ===
	var deck := PanelContainer.new()
	deck.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deck.offset_top = -94
	deck.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.045, 0.04, 0.075, 0.92), UITheme.COL_GOLD_DIM, 2, 0))
	root.add_child(deck)

	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 10)
	deck.add_child(dhb)

	# 6 Tower Build Cards
	for tid in GameData.TOWER_ORDER:
		var tdef: Dictionary = GameData.TOWERS[tid]
		var unlocked := SaveManager.is_tower_unlocked(tid)
		var cost := int(tdef["levels"][0]["cost"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 72)
		btn.disabled = not unlocked
		UITheme.style_button(btn, "slate", 12)
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 0)
		var ic := TextureRect.new()
		ic.texture = load("res://assets/textures/towers/%s_1.png" % tid)
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ic)
		var nl := UITheme.make_label("%s" % tdef["short"], 12, tdef["color"] if unlocked else UITheme.COL_TEXT_MUTED, false, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nl)
		var cl := UITheme.make_label(("%dg" % cost) if unlocked else "LOCKED", 11, UITheme.COL_GOLD_BRIGHT if unlocked else Color(0.6, 0.55, 0.65), false, true)
		cl.name = "CostLbl"
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cl)
		btn.add_child(vb)
		var cap_tid: String = tid
		btn.pressed.connect(func(): _select_build_tower(cap_tid))
		dhb.add_child(btn)
		_tower_cards[tid] = btn

	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhb.add_child(dsp)

	# 3 Commander Abilities
	for aid in GameData.ABILITY_ORDER:
		var adef: Dictionary = GameData.ABILITIES[aid]
		var unlocked := SaveManager.is_ability_unlocked(aid)
		var ab := Button.new()
		ab.custom_minimum_size = Vector2(126, 72)
		ab.disabled = not unlocked
		UITheme.style_button(ab, "gold" if unlocked else "slate", 11)
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 1)
		var ic := TextureRect.new()
		ic.texture = load(str(adef["icon"]))
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ic)
		var al := UITheme.make_label(str(adef["name"]).split(" ")[0], 12, adef["color"] if unlocked else UITheme.COL_TEXT_MUTED, false, true)
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(al)
		var cd_l := UITheme.make_label("READY" if unlocked else "ARMORY", 11, Color(0.55, 0.98, 0.65) if unlocked else Color(0.6, 0.55, 0.65), false, true)
		cd_l.name = "CdLbl"
		cd_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cd_l)
		ab.add_child(vb)
		var cap_aid: String = aid
		ab.pressed.connect(func(): _on_ability_btn_pressed(cap_aid))
		dhb.add_child(ab)
		_ability_btns[aid] = ab

	# === CONTEXTUAL TOWER INSPECTOR ===
	_inspector = PanelContainer.new()
	_inspector.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_inspector.offset_left = -310
	_inspector.offset_right = -14
	_inspector.offset_top = -318
	_inspector.offset_bottom = -104
	_inspector.visible = false
	_inspector.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.055, 0.105, 0.95), UITheme.COL_GOLD, 2, 12))
	root.add_child(_inspector)

	# === OVERLAY ROOT (Pause / Victory / Defeat) ===
	_overlay_root = Control.new()
	_overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_overlay_root)

func _make_hud_icon(file_name: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load("res://assets/textures/ui/" + file_name)
	tr.custom_minimum_size = Vector2(22, 22)
	tr.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr

func _unhandled_input(event: InputEvent) -> void:
	if battle_over or is_paused:
		return
	if event is InputEventMouseMotion and active_ability_aim != "":
		_reticle.position = get_global_mouse_position()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var wp := get_global_mouse_position()
		if active_ability_aim != "":
			if wp.y > 60 and wp.y < 626:
				cast_ability(active_ability_aim, wp)
				active_ability_aim = ""
				_reticle.visible = false
				get_viewport().set_input_as_handled()
		else:
			_deselect_tower()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_selection()

func _cancel_selection() -> void:
	selected_build_tower = ""
	active_ability_aim = ""
	_reticle.visible = false
	_level_builder.highlight_pads(false)
	_deselect_tower()
	_refresh_hud()

func _select_build_tower(tid: String) -> void:
	if not SaveManager.is_tower_unlocked(tid):
		return
	active_ability_aim = ""
	_reticle.visible = false
	_deselect_tower()
	if selected_build_tower == tid:
		selected_build_tower = ""
		_level_builder.highlight_pads(false)
	else:
		selected_build_tower = tid
		_level_builder.highlight_pads(true)
		if level_def.get("is_tutorial", false) and _tutorial_step == 0:
			_tutorial_step = 1
			_update_tutorial()
	_refresh_hud()

func _on_pad_clicked(pad_idx: int, pos: Vector2) -> void:
	if battle_over or is_paused:
		return
	if active_ability_aim != "":
		cast_ability(active_ability_aim, pos)
		active_ability_aim = ""
		_reticle.visible = false
		return
	if occupied_pads.has(pad_idx):
		on_tower_clicked(occupied_pads[pad_idx])
		return
	if selected_build_tower == "":
		selected_build_tower = "archer"
		_level_builder.highlight_pads(true)
		_refresh_hud()
		return
	build_tower_on_pad(selected_build_tower, pad_idx)

func build_tower_on_pad(tid: String, pad_idx: int) -> Tower:
	if occupied_pads.has(pad_idx):
		return null
	var pads: Array = level_def["pads"]
	if pad_idx < 0 or pad_idx >= pads.size():
		return null
	var cost := int(GameData.TOWERS[tid]["levels"][0]["cost"])
	if gold < cost:
		AudioManager.play_sfx("sfx_ui_error", 0.04, -4.0)
		spawn_float_text(pads[pad_idx] + Vector2(0, -28), "Need %dg" % cost, Color(1.0, 0.42, 0.36))
		return null
	gold -= cost
	var t := Tower.new()
	_world.add_child(t)
	t.position = pads[pad_idx]
	t.setup(tid, pad_idx, self)
	towers.append(t)
	occupied_pads[pad_idx] = t
	_level_builder.set_pad_occupied(pad_idx, true)
	AudioManager.play_sfx("sfx_tower_build", 0.05, -2.0)
	spawn_ring(t.position, 52.0, GameData.TOWERS[tid]["color"], 0.35)
	SaveManager.inc_stat("towers_built", 1)
	EventBus.tower_built.emit(tid, t.position)
	EventBus.gold_changed.emit(gold)
	selected_build_tower = ""
	_level_builder.highlight_pads(false)
	if level_def.get("is_tutorial", false) and _tutorial_step <= 1:
		_tutorial_step = 2
		_update_tutorial()
	_refresh_hud()
	return t

func on_tower_clicked(t: Tower) -> void:
	if active_ability_aim != "":
		cast_ability(active_ability_aim, t.position)
		active_ability_aim = ""
		_reticle.visible = false
		return
	selected_build_tower = ""
	_level_builder.highlight_pads(false)
	_deselect_tower()
	selected_tower = t
	t.set_selected(true)
	EventBus.tower_selected.emit(t)
	_refresh_inspector()

func _deselect_tower() -> void:
	if is_instance_valid(selected_tower):
		selected_tower.set_selected(false)
	selected_tower = null
	if is_instance_valid(_inspector):
		_inspector.visible = false
	EventBus.tower_deselected.emit()

func upgrade_selected_tower() -> bool:
	if not is_instance_valid(selected_tower) or selected_tower.level >= 3:
		return false
	var cost := selected_tower.get_upgrade_cost()
	if gold < cost:
		AudioManager.play_sfx("sfx_ui_error")
		return false
	gold -= cost
	selected_tower.upgrade()
	AudioManager.play_sfx("sfx_tower_upgrade", 0.04, -2.0)
	spawn_ring(selected_tower.position, 68.0, UITheme.COL_GOLD_BRIGHT, 0.42)
	SaveManager.inc_stat("towers_upgraded", 1)
	EventBus.tower_upgraded.emit(selected_tower.tower_id, selected_tower.level)
	_refresh_inspector()
	_refresh_hud()
	return true

func sell_selected_tower() -> int:
	if not is_instance_valid(selected_tower):
		return 0
	var refund := selected_tower.get_sell_value()
	var pid := selected_tower.pad_index
	var tid := selected_tower.tower_id
	var pos := selected_tower.position
	gold += refund
	occupied_pads.erase(pid)
	towers.erase(selected_tower)
	_level_builder.set_pad_occupied(pid, false)
	selected_tower.queue_free()
	selected_tower = null
	_inspector.visible = false
	AudioManager.play_sfx("sfx_tower_sell", 0.05, -2.0)
	spawn_float_text(pos + Vector2(0, -24), "+%dg" % refund, UITheme.COL_GOLD_BRIGHT)
	EventBus.tower_sold.emit(tid, refund)
	_refresh_hud()
	return refund

func _refresh_inspector() -> void:
	if not is_instance_valid(selected_tower):
		_inspector.visible = false
		return
	for c in _inspector.get_children():
		c.queue_free()
	_inspector.visible = true
	var t := selected_tower
	var tdef: Dictionary = GameData.TOWERS[t.tower_id]

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_inspector.add_child(v)

	var top := HBoxContainer.new()
	top.add_child(UITheme.make_label("%s (Lv.%d)" % [tdef["name"], t.level], 16, tdef["color"], true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var x_b := Button.new()
	x_b.text = "×"
	x_b.custom_minimum_size = Vector2(28, 28)
	UITheme.style_button(x_b, "slate", 13)
	x_b.pressed.connect(_deselect_tower)
	top.add_child(x_b)
	v.add_child(top)

	var info := UITheme.make_label("DMG: %d  •  RNG: %d  •  DPS: %.0f\n%s" % [int(t.stats["damage"]), int(t.stats["range"]), t.get_dps(), tdef["desc"]], 12, UITheme.COL_TEXT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)

	var tgt_b := Button.new()
	tgt_b.text = "Target: " + TargetingSystem.mode_label(t.target_mode)
	tgt_b.custom_minimum_size = Vector2(0, 32)
	UITheme.style_button(tgt_b, "sapphire", 12)
	tgt_b.pressed.connect(func():
		t.cycle_target_mode()
		tgt_b.text = "Target: " + TargetingSystem.mode_label(t.target_mode)
	)
	v.add_child(tgt_b)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	var up_b := Button.new()
	up_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_b.custom_minimum_size = Vector2(0, 38)
	if t.level >= 3:
		up_b.text = "MAX LEVEL"
		up_b.disabled = true
		UITheme.style_button(up_b, "emerald", 13)
	else:
		var uc := t.get_upgrade_cost()
		up_b.text = "UPGRADE (%dg)" % uc
		up_b.disabled = gold < uc
		UITheme.style_button(up_b, "emerald" if gold >= uc else "slate", 13)
		up_b.pressed.connect(upgrade_selected_tower)
	btns.add_child(up_b)

	var sell_b := Button.new()
	sell_b.text = "SELL (+%dg)" % t.get_sell_value()
	sell_b.custom_minimum_size = Vector2(106, 38)
	UITheme.style_button(sell_b, "crimson", 12)
	sell_b.pressed.connect(sell_selected_tower)
	btns.add_child(sell_b)
	v.add_child(btns)

func _on_ability_btn_pressed(aid: String) -> void:
	if not SaveManager.is_ability_unlocked(aid) or float(ability_cooldowns[aid]) > 0.0:
		return
	var adef: Dictionary = GameData.ABILITIES[aid]
	if bool(adef["targeted"]):
		selected_build_tower = ""
		_level_builder.highlight_pads(false)
		_deselect_tower()
		active_ability_aim = "" if active_ability_aim == aid else aid
		_reticle.visible = active_ability_aim != ""
		_reticle.position = get_global_mouse_position()
		_reticle.queue_redraw()
	else:
		cast_ability(aid, Vector2(GameData.PLAYFIELD_W * 0.5, GameData.PLAYFIELD_H * 0.5))

func cast_ability(aid: String, world_pos: Vector2) -> bool:
	if not SaveManager.is_ability_unlocked(aid) or float(ability_cooldowns[aid]) > 0.0:
		return false
	var adef: Dictionary = GameData.ABILITIES[aid]
	var cd := float(adef["cooldown"]) * (0.75 if daily_modifier == "Arcane Surge" else 1.0)
	ability_cooldowns[aid] = cd
	AudioManager.play_sfx(str(adef["sfx"]), 0.03, 0.0)
	SaveManager.inc_stat("abilities_cast", 1)
	EventBus.ability_triggered.emit(aid, world_pos)

	if aid == "holy_explosion":
		var r := float(adef["radius"])
		spawn_ring(world_pos, r, Color(1.0, 0.90, 0.42, 0.95), 0.58)
		spawn_glow(world_pos, r * 0.85, Color(1.0, 0.96, 0.72, 0.85), 0.42)
		trigger_screen_shake(4.5, 0.22)
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive and e.position.distance_to(world_pos) <= r:
				e.take_damage(float(adef["damage"]), "holy", 0.85, 1.35)
	elif aid == "time_freeze":
		var dur := float(adef["duration"])
		global_freeze_timer = maxf(global_freeze_timer, dur)
		_freeze_tint.visible = true
		spawn_ring(world_pos, 520.0, Color(0.45, 0.92, 1.0, 0.85), 0.75)
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive:
				e.force_freeze(dur)
				e.take_damage(float(adef["damage"]), "ice", 0.5)
	elif aid == "meteor_strike":
		var r := float(adef["radius"])
		spawn_ring(world_pos, r, Color(1.0, 0.36, 0.14, 0.98), 0.72)
		spawn_glow(world_pos, r, Color(1.0, 0.65, 0.20, 0.95), 0.55)
		trigger_screen_shake(9.0, 0.40)
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.alive and e.position.distance_to(world_pos) <= r:
				e.take_damage(float(adef["damage"]), "fire", 0.65, 1.25)
				e.apply_burn(35.0, 4.0)
	return true

func _on_call_wave_pressed() -> void:
	if battle_over:
		return
	var bonus := _wave_mgr.call_wave_early()
	if bonus > 0:
		gold += bonus
		spawn_float_text(level_def["waypoints"][0] + Vector2(36, -42), "+%dg Bonus!" % bonus, UITheme.COL_GOLD_BRIGHT)
	if level_def.get("is_tutorial", false) and _tutorial_step <= 2:
		_tutorial_step = 3
		_update_tutorial()
	_refresh_hud()

func _process(delta: float) -> void:
	if battle_over or is_paused:
		return
	var sim_dt := delta * speed_mult
	step_simulation(sim_dt)

func step_simulation(sim_dt: float) -> void:
	battle_time += sim_dt
	if global_freeze_timer > 0.0:
		global_freeze_timer = maxf(0.0, global_freeze_timer - sim_dt)
		if is_instance_valid(_freeze_tint):
			_freeze_tint.visible = global_freeze_timer > 0.0

	for aid in GameData.ABILITY_ORDER:
		if float(ability_cooldowns[aid]) > 0.0:
			ability_cooldowns[aid] = maxf(0.0, float(ability_cooldowns[aid]) - sim_dt)

	if _shake_time > 0.0 and is_instance_valid(_world):
		_shake_time -= sim_dt
		if SaveManager.get_setting("screen_shake", true):
			_world.position = Vector2(randf_range(-_shake_mag, _shake_mag), randf_range(-_shake_mag, _shake_mag))
		if _shake_time <= 0.0:
			_world.position = Vector2.ZERO

	_wave_mgr.step(sim_dt, enemies.size())

	var is_frozen := global_freeze_timer > 0.0
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.step(sim_dt, is_frozen)

	for t in towers:
		if is_instance_valid(t):
			t.step(sim_dt, enemies)

	for p in active_projectiles.duplicate():
		if is_instance_valid(p) and p.active:
			p.step(sim_dt)

	for v in active_vfx.duplicate():
		if is_instance_valid(v) and v.active:
			v.step(sim_dt)

	# Victory check
	if mode != "endless" and _wave_mgr.all_waves_started and _wave_mgr.get_pending_spawn_count() == 0 and enemies.is_empty():
		_finish_battle(true)
		return

	_refresh_hud()

func spawn_enemy(enemy_id: String, hp_mult: float) -> Enemy:
	return spawn_enemy_at(enemy_id, level_def["waypoints"], hp_mult, 1, Vector2.ZERO)

func spawn_enemy_at(enemy_id: String, wps: Array, hp_mult: float, start_wp_idx: int, start_pos: Vector2) -> Enemy:
	var spd_mult := 1.22 if daily_modifier == "Swift Legion" else 1.0
	var arm_bonus := 10.0 if daily_modifier == "Iron Vanguard" else 0.0
	var e := _enemy_pool.acquire() as Enemy
	e.setup(enemy_id, wps, hp_mult, spd_mult, arm_bonus, self, start_wp_idx, start_pos)
	enemies.append(e)
	EventBus.enemy_spawned.emit(e)
	if e.is_boss:
		_active_boss = e
		AudioManager.play_sfx("sfx_boss_roar", 0.03, 0.0)
		AudioManager.play_music("music_boss", true, 0.8)
		EventBus.boss_spawned.emit(e.display_name, e.max_hp)
	return e

func on_enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	var g_rew := e.gold_reward
	if daily_modifier == "Swift Legion" or daily_modifier == "Scarcity":
		g_rew = int(round(g_rew * 1.25))
	gold += g_rew
	kills_this_run += 1
	score += int(round(e.max_hp)) + (500 if e.is_boss else 25)
	crystals_from_kills += e.crystal_reward
	SaveManager.inc_stat("total_kills", 1)
	if e.is_boss:
		SaveManager.inc_stat("bosses_killed", 1)
		_active_boss = null
	AudioManager.play_sfx("sfx_enemy_die", 0.12, -8.0)
	spawn_glow(e.position, 44.0 if e.is_boss else 24.0, Color(1.0, 0.45, 0.25, 0.8), 0.28)
	spawn_float_text(e.position + Vector2(0, -18), "+%dg" % g_rew, UITheme.COL_GOLD_BRIGHT)
	_enemy_pool.release(e)

func on_enemy_escaped(e: Enemy) -> void:
	enemies.erase(e)
	lives = maxi(0, lives - e.bastion_damage)
	AudioManager.play_sfx("sfx_bastion_hit", 0.04, 0.0)
	trigger_screen_shake(6.0, 0.26)
	EventBus.lives_changed.emit(lives, max_lives)
	_enemy_pool.release(e)
	if lives <= 0:
		_finish_battle(false)

func spawn_projectile(cfg: Dictionary) -> void:
	var p := _proj_pool.acquire() as Projectile
	p.fire(cfg, self)
	active_projectiles.append(p)

func release_projectile(p: Projectile) -> void:
	active_projectiles.erase(p)
	_proj_pool.release(p)

func spawn_ring(pos: Vector2, r: float, col: Color, dur: float) -> void:
	var v := _vfx_pool.acquire() as VfxEffect
	v.play_ring(pos, r, col, dur, self)
	active_vfx.append(v)

func spawn_glow(pos: Vector2, r: float, col: Color, dur: float) -> void:
	var v := _vfx_pool.acquire() as VfxEffect
	v.play_glow(pos, r, col, dur, self)
	active_vfx.append(v)

func spawn_lightning(pts: PackedVector2Array, col: Color, dur: float) -> void:
	var v := _vfx_pool.acquire() as VfxEffect
	v.play_lightning(pts, col, dur, self)
	active_vfx.append(v)

func spawn_float_text(pos: Vector2, txt: String, col: Color) -> void:
	var v := _vfx_pool.acquire() as VfxEffect
	v.play_text(pos, txt, col, self)
	active_vfx.append(v)

func release_vfx(v: VfxEffect) -> void:
	active_vfx.erase(v)
	_vfx_pool.release(v)

func trigger_screen_shake(mag: float, dur: float) -> void:
	if SaveManager.get_setting("screen_shake", true):
		_shake_mag = maxf(_shake_mag, mag)
		_shake_time = maxf(_shake_time, dur)

func _on_wave_changed(cur: int, tot: int) -> void:
	if is_instance_valid(_lbl_wave):
		_lbl_wave.text = ("Wave %d (∞)" % cur) if mode == "endless" else ("Wave %d/%d" % [cur, tot])

func _on_wave_preview(prev: Dictionary, countdown: float) -> void:
	if not is_instance_valid(_preview_lbl):
		return
	var parts: Array = []
	for k in prev["counts"].keys():
		parts.append("%dx %s" % [int(prev["counts"][k]), GameData.ENEMIES[k]["name"]])
	var boss_tag := "  ⚠ BOSS!" if bool(prev["has_boss"]) else ""
	_preview_lbl.text = "Next W%d (%ds): %s%s" % [int(prev["wave_num"]), int(ceil(countdown)), ", ".join(parts), boss_tag]
	_btn_call_wave.visible = _wave_mgr.waiting_for_next and not _wave_mgr.all_waves_started

func _on_boss_spawned(boss_name: String, max_hp: float) -> void:
	_boss_bar_box.visible = true
	_boss_name_lbl.text = "☠  " + boss_name.to_upper()
	_boss_bar.max_value = max_hp
	_boss_bar.value = max_hp

func _on_boss_hp_changed(hp: float, max_hp: float) -> void:
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp

func _on_boss_defeated(_boss_name: String) -> void:
	_boss_bar_box.visible = false

func _refresh_hud() -> void:
	if not is_instance_valid(_lbl_gold):
		return
	_lbl_gold.text = str(gold)
	_lbl_lives.text = "%d/%d" % [lives, max_lives]
	_lbl_enemies.text = str(enemies.size() + _wave_mgr.get_pending_spawn_count())
	_lbl_crystals.text = str(SaveManager.get_crystals() + crystals_from_kills)
	_btn_call_wave.visible = _wave_mgr.waiting_for_next and not _wave_mgr.all_waves_started

	for tid in GameData.TOWER_ORDER:
		var btn: Button = _tower_cards[tid]
		var unlocked := SaveManager.is_tower_unlocked(tid)
		var cost := int(GameData.TOWERS[tid]["levels"][0]["cost"])
		if unlocked:
			var is_sel: bool = selected_build_tower == tid
			UITheme.style_button(btn, "gold" if is_sel else ("emerald" if gold >= cost else "slate"), 12)
	for aid in GameData.ABILITY_ORDER:
		var ab: Button = _ability_btns[aid]
		var unlocked := SaveManager.is_ability_unlocked(aid)
		if unlocked:
			var cd := float(ability_cooldowns[aid])
			var cd_l := ab.find_child("CdLbl", true, false) as Label
			if cd > 0.05:
				cd_l.text = "%ds" % int(ceil(cd))
				cd_l.add_theme_color_override("font_color", Color(1.0, 0.56, 0.42))
				ab.modulate = Color(0.68, 0.68, 0.72)
			else:
				cd_l.text = "AIM!" if active_ability_aim == aid else "READY"
				cd_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35) if active_ability_aim == aid else Color(0.55, 0.98, 0.65))
				ab.modulate = Color.WHITE
	if is_instance_valid(selected_tower) and _inspector.visible:
		_refresh_inspector()

func _update_tutorial() -> void:
	if not level_def.get("is_tutorial", false) or bool(SaveManager.data.get("tutorial_done", false)):
		_tutorial_box.visible = false
		return
	var msgs := [
		"TUTORIAL 1/4: Tap the Archer Tower below to defend the Last Bastion.",
		"TUTORIAL 2/4: Tap any glowing rune pad along the road to build it!",
		"TUTORIAL 3/4: Tap 'SEND WAVE' to summon demons and earn bonus Gold.",
		"TUTORIAL 4/4: Defeat the waves! Cast Holy Explosion on tough packs.",
	]
	if _tutorial_step < msgs.size():
		_tutorial_lbl.text = msgs[_tutorial_step]
		_tutorial_box.visible = true
	else:
		_tutorial_box.visible = false

func _on_back_pressed() -> bool:
	if battle_over:
		SceneManager.go_to("res://src/ui/CampaignMap.tscn", false)
		return true
	if active_ability_aim != "" or selected_build_tower != "" or is_instance_valid(selected_tower):
		_cancel_selection()
		return true
	toggle_pause()
	return true

func toggle_pause() -> void:
	if battle_over:
		return
	is_paused = not is_paused
	get_tree().paused = is_paused
	if is_paused:
		_show_pause_overlay()
	else:
		_clear_overlays()

func _clear_overlays() -> void:
	for c in _overlay_root.get_children():
		c.queue_free()
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _show_pause_overlay() -> void:
	_clear_overlays()
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.72)
	_overlay_root.add_child(dim)
	var p := PanelContainer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -210
	p.offset_right = 210
	p.offset_top = -170
	p.offset_bottom = 170
	p.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD, 3, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UITheme.make_label("PAUSED", 28, UITheme.COL_GOLD_BRIGHT, true))
	_add_pause_btn(v, "RESUME", "emerald", func(): toggle_pause())
	_add_pause_btn(v, "RESTART LEVEL", "gold", _on_restart_pressed)
	_add_pause_btn(v, "CAMPAIGN MAP", "sapphire", _on_goto_map_pressed)
	_add_pause_btn(v, "MAIN MENU", "slate", _on_goto_menu_pressed)
	p.add_child(v)
	_overlay_root.add_child(p)

func _add_pause_btn(parent: VBoxContainer, label_txt: String, variant: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(0, 46)
	UITheme.style_button(b, variant, 15, true)
	b.pressed.connect(cb)
	parent.add_child(b)

func _on_restart_pressed() -> void:
	get_tree().paused = false
	SceneManager.go_to("res://src/ui/BattleScene.tscn", true)

func _on_goto_map_pressed() -> void:
	get_tree().paused = false
	SceneManager.go_to("res://src/ui/CampaignMap.tscn", false)

func _on_goto_menu_pressed() -> void:
	get_tree().paused = false
	SceneManager.go_to("res://src/ui/MainMenu.tscn", false)

func _finish_battle(victory: bool) -> void:
	if battle_over:
		return
	battle_over = true
	var stars := 0
	var bonus_crystals := 0
	if victory:
		stars = 3 if lives >= max_lives else (2 if lives >= int(max_lives * 0.65) else 1)
		bonus_crystals = int(level_def.get("crystal_reward", 25)) + (stars * 10)
		AudioManager.play_music("music_victory", false, 0.3)
	else:
		AudioManager.play_music("music_defeat", false, 0.3)

	var total_crystals := crystals_from_kills + bonus_crystals
	if mode == "endless":
		var w_surv := _wave_mgr.get_display_wave()
		SaveManager.record_endless_run(w_surv, kills_this_run, score, battle_time, crystals_from_kills + w_surv * 5)
		total_crystals = crystals_from_kills + w_surv * 5
	elif mode == "daily":
		if victory:
			SaveManager.record_daily_victory(str(level_def["date"]), total_crystals)
		else:
			SaveManager.add_crystals(crystals_from_kills)
			SaveManager.save_game()
	else:
		if victory:
			SaveManager.record_level_victory(level_num, stars, battle_time, total_crystals)
		else:
			SaveManager.add_crystals(crystals_from_kills)
			SaveManager.save_game()

	var summary := {
		"victory": victory, "stars": stars, "crystals": total_crystals,
		"kills": kills_this_run, "time": battle_time, "score": score, "lives": lives,
	}
	EventBus.battle_finished.emit(victory, summary)
	_show_end_overlay(victory, summary)

func _show_end_overlay(victory: bool, s: Dictionary) -> void:
	_clear_overlays()
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.78)
	_overlay_root.add_child(dim)

	var p := PanelContainer.new()
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -270
	p.offset_right = 270
	p.offset_top = -215
	p.offset_bottom = 215
	p.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_BG_DARK, UITheme.COL_GOLD_BRIGHT if victory else UITheme.COL_CRIMSON_HI, 3, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)

	var title := UITheme.make_label("VICTORY!" if victory else "BASTION FALLEN", 32, UITheme.COL_GOLD_BRIGHT if victory else Color(1.0, 0.36, 0.34), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	if victory and mode == "campaign":
		var sr := HBoxContainer.new()
		sr.alignment = BoxContainer.ALIGNMENT_CENTER
		sr.add_theme_constant_override("separation", 10)
		for i in range(3):
			var st := TextureRect.new()
			st.texture = load("res://assets/textures/ui/icon_star_%s.png" % ("on" if i < int(s["stars"]) else "off"))
			st.custom_minimum_size = Vector2(44, 44)
			st.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			sr.add_child(st)
		v.add_child(sr)

	var stats_lbl := UITheme.make_label(
		"Demons Slain: %d\nTime Survived: %ds\nBastion HP: %d/%d\nScore: %d\nSoul Crystals Earned: +%d ◆" % [
			int(s["kills"]), int(s["time"]), int(s["lives"]), max_lives, int(s["score"]), int(s["crystals"])
		], 16, UITheme.COL_TEXT, false, true)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats_lbl)

	# Monetization optional rewarded button — ONLY displayed when real AdMob plugin reports ready
	if MonetizationManager.is_rewarded_ready("victory_bonus" if victory else "revive"):
		var b_ad := Button.new()
		b_ad.text = "Watch Ad for Bonus Crystals" if victory else "Watch Ad to Revive (50% HP)"
		UITheme.style_button(b_ad, "gold", 14)
		b_ad.pressed.connect(func(): MonetizationManager.show_rewarded_ad("victory_bonus" if victory else "revive"))
		v.add_child(b_ad)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if victory and mode == "campaign" and level_num < 20:
		var b_next := Button.new()
		b_next.text = "NEXT LEVEL"
		b_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_next.custom_minimum_size = Vector2(0, 48)
		UITheme.style_button(b_next, "emerald", 15, true)
		b_next.pressed.connect(func(): SceneManager.start_campaign_level(level_num + 1))
		row.add_child(b_next)

	var b_retry := Button.new()
	b_retry.text = "REPLAY" if victory else "RETRY"
	b_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_retry.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(b_retry, "gold", 15, true)
	b_retry.pressed.connect(func(): SceneManager.go_to("res://src/ui/BattleScene.tscn", true))
	row.add_child(b_retry)

	var b_map := Button.new()
	b_map.text = "MAP" if mode == "campaign" else "MENU"
	b_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_map.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(b_map, "slate", 15, true)
	b_map.pressed.connect(func(): SceneManager.go_to("res://src/ui/CampaignMap.tscn" if mode == "campaign" else "res://src/ui/MainMenu.tscn", false))
	row.add_child(b_map)
	v.add_child(row)

	_overlay_root.add_child(p)
