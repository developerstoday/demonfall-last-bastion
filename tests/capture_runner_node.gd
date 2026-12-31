extends Node
## Renders live Godot frames at 1280x720 under xvfb-run for visual QA & Google Play Store screenshots.

const OUT_DIR := "res://play_store/screenshots/"

func _ready() -> void:
	call_deferred("_capture_all")

func _wait_frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame

func _snap(filename: String) -> void:
	await _wait_frames(8)
	var img := get_tree().root.get_viewport().get_texture().get_image()
	var full := ProjectSettings.globalize_path(OUT_DIR + filename)
	img.save_png(full)
	print("Captured: ", full, " (", img.get_width(), "x", img.get_height(), ")")

func _capture_all() -> void:
	SaveManager.data = SaveManager.default_save()
	SaveManager.data["soul_crystals"] = 480
	SaveManager.data["unlocked_towers"] = ["archer", "fire", "ice", "cannon", "lightning", "holy"]
	SaveManager.data["unlocked_abilities"] = ["holy_explosion", "time_freeze", "meteor_strike"]
	SaveManager.data["unlocked_environments"] = ["cursed_forest", "burning_wasteland", "frozen_underworld"]
	SaveManager.data["highest_level_cleared"] = 14
	for i in range(1, 15):
		SaveManager.data["level_stars"][str(i)] = 3 if i % 2 == 1 else 2

	# 1. Main Menu
	var menu := (load("res://src/ui/MainMenu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	await _snap("01_main_menu.png")

	# 2. Armory modal over Main Menu
	menu._open_armory()
	await _snap("06_armory_upgrades.png")
	menu.queue_free()
	await _wait_frames(4)

	# 3. Campaign Map
	var cmap := (load("res://src/ui/CampaignMap.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(cmap)
	await _snap("02_campaign_map.png")
	cmap.queue_free()
	await _wait_frames(4)

	# 4. Cursed Forest live battle (painted demons marching + selected tower inspector!)
	SaveManager.data["tutorial_done"] = true
	SceneManager.pending_battle_config = {"mode": "campaign", "level_num": 3}
	var b1 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	get_tree().root.add_child(b1)
	b1.gold = 900
	var t_a := b1.build_tower_on_pad("archer", 0)
	b1.build_tower_on_pad("fire", 3)
	b1.build_tower_on_pad("ice", 5)
	b1.build_tower_on_pad("cannon", 6)
	t_a.upgrade()
	b1.on_tower_clicked(t_a)
	b1._on_wave_changed(3, 4)
	b1.spawn_enemy_at("armored_brute", b1.level_def["waypoints"], 1.0, 2, Vector2(290, 265))
	b1.spawn_enemy_at("skeleton", b1.level_def["waypoints"], 1.0, 3, Vector2(395, 195))
	b1.spawn_enemy_at("hell_hound", b1.level_def["waypoints"], 1.0, 4, Vector2(540, 195))
	b1.spawn_enemy_at("imp", b1.level_def["waypoints"], 1.0, 4, Vector2(600, 320))
	b1.spawn_enemy_at("skeleton", b1.level_def["waypoints"], 1.0, 5, Vector2(685, 485))
	for s in range(25):
		b1.step_simulation(0.05)
	await _snap("03_cursed_forest_battle.png")
	b1.queue_free()
	await _wait_frames(4)

	# 5. Burning Wasteland Boss Fight!
	SceneManager.pending_battle_config = {"mode": "campaign", "level_num": 14}
	var b2 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	get_tree().root.add_child(b2)
	b2.gold = 1400
	b2.build_tower_on_pad("lightning", 1).upgrade()
	b2.build_tower_on_pad("holy", 3).upgrade()
	b2.build_tower_on_pad("fire", 4)
	b2.build_tower_on_pad("cannon", 6).upgrade()
	b2.build_tower_on_pad("ice", 8)
	b2._on_wave_changed(8, 8)
	b2.spawn_enemy_at("boss_wasteland", b2.level_def["waypoints"], 1.0, 2, Vector2(620, 180))
	b2.spawn_enemy_at("armored_brute", b2.level_def["waypoints"], 1.0, 3, Vector2(720, 340))
	b2.spawn_enemy_at("hell_hound", b2.level_def["waypoints"], 1.0, 3, Vector2(540, 340))
	b2.spawn_enemy_at("skeleton", b2.level_def["waypoints"], 1.0, 3, Vector2(440, 340))
	b2.spawn_enemy_at("imp", b2.level_def["waypoints"], 1.0, 3, Vector2(360, 340))
	for s in range(18):
		b2.step_simulation(0.05)
	b2.cast_ability("meteor_strike", Vector2(540, 340))
	for s in range(4):
		b2.step_simulation(0.03)
	await _snap("04_burning_wasteland_boss.png")
	b2.queue_free()
	await _wait_frames(4)

	# 6. Frozen Underworld with Holy, Lightning, Flying & Final Boss
	SceneManager.pending_battle_config = {"mode": "campaign", "level_num": 20}
	var b3 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	get_tree().root.add_child(b3)
	b3.gold = 1600
	b3.build_tower_on_pad("holy", 2).upgrade()
	b3.build_tower_on_pad("lightning", 3).upgrade()
	b3.build_tower_on_pad("ice", 5).upgrade()
	b3.build_tower_on_pad("archer", 6).upgrade()
	b3.build_tower_on_pad("fire", 7).upgrade()
	b3._on_wave_changed(9, 9)
	b3.spawn_enemy_at("infernal_boss", b3.level_def["waypoints"], 1.0, 3, Vector2(540, 340))
	b3.spawn_enemy_at("flying_demon", b3.level_def["waypoints"], 1.0, 1, Vector2(720, 260))
	b3.spawn_enemy_at("shadow_demon", b3.level_def["waypoints"], 1.0, 3, Vector2(680, 340))
	b3.spawn_enemy_at("demon_priest", b3.level_def["waypoints"], 1.0, 3, Vector2(460, 340))
	for s in range(20):
		b3.step_simulation(0.05)
	b3.cast_ability("holy_explosion", Vector2(540, 340))
	for s in range(4):
		b3.step_simulation(0.03)
	await _snap("05_frozen_underworld_action.png")
	b3.queue_free()

	get_tree().quit(0)
