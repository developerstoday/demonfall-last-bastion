extends SceneTree
## Renders live Godot frames at 1280x720 under xvfb-run for visual QA & Google Play Store screenshots.

const OUT_DIR := "res://play_store/screenshots/"

func _initialize() -> void:
	call_deferred("_capture_all")

func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _snap(filename: String) -> void:
	await _wait_frames(6)
	var img := root.get_viewport().get_texture().get_image()
	var full := ProjectSettings.globalize_path(OUT_DIR + filename)
	img.save_png(full)
	print("Captured: ", full, " (", img.get_width(), "x", img.get_height(), ")")

func _capture_all() -> void:
	var sm := root.get_node("SaveManager")
	var sc := root.get_node("SceneManager")
	sm.data = sm.default_save()
	sm.data["soul_crystals"] = 480
	sm.data["unlocked_towers"] = ["archer", "fire", "ice", "cannon", "lightning", "holy"]
	sm.data["unlocked_abilities"] = ["holy_explosion", "time_freeze", "meteor_strike"]
	sm.data["unlocked_environments"] = ["cursed_forest", "burning_wasteland", "frozen_underworld"]
	sm.data["highest_level_cleared"] = 14
	for i in range(1, 15):
		sm.data["level_stars"][str(i)] = 3 if i % 2 == 1 else 2

	# 1. Main Menu
	var menu := (load("res://src/ui/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _snap("01_main_menu.png")

	# 2. Armory modal over Main Menu
	menu._open_armory()
	await _snap("06_armory_upgrades.png")
	menu.queue_free()
	await _wait_frames(3)

	# 3. Campaign Map
	var cmap := (load("res://src/ui/CampaignMap.tscn") as PackedScene).instantiate()
	root.add_child(cmap)
	await _snap("02_campaign_map.png")
	cmap.queue_free()
	await _wait_frames(3)

	# 4. Cursed Forest live battle (selected tower inspector!)
	sm.data["tutorial_done"] = true
	sc.pending_battle_config = {"mode": "campaign", "level_num": 3}
	var b1 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	root.add_child(b1)
	b1.gold = 900
	var t_a := b1.build_tower_on_pad("archer", 0)
	b1.build_tower_on_pad("fire", 3)
	b1.build_tower_on_pad("ice", 5)
	b1.build_tower_on_pad("cannon", 6)
	t_a.upgrade()
	b1.on_tower_clicked(t_a)
	b1._on_call_wave_pressed()
	for s in range(140):
		b1.step_simulation(0.05)
	await _snap("03_cursed_forest_battle.png")
	b1.queue_free()
	await _wait_frames(3)

	# 5. Burning Wasteland Boss Fight!
	sc.pending_battle_config = {"mode": "campaign", "level_num": 14}
	var b2 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	root.add_child(b2)
	b2.gold = 1400
	b2.build_tower_on_pad("lightning", 1).upgrade()
	b2.build_tower_on_pad("holy", 3).upgrade()
	b2.build_tower_on_pad("fire", 4)
	b2.build_tower_on_pad("cannon", 6).upgrade()
	b2.build_tower_on_pad("ice", 8)
	b2.spawn_enemy("boss_wasteland", 1.0)
	b2.spawn_enemy("armored_brute", 1.0)
	b2.spawn_enemy("hell_hound", 1.0)
	b2.spawn_enemy("skeleton", 1.0)
	b2.spawn_enemy("imp", 1.0)
	for s in range(90):
		b2.step_simulation(0.05)
	b2.cast_ability("meteor_strike", b2.enemies[0].position if b2.enemies.size() > 0 else Vector2(400, 300))
	for s in range(4):
		b2.step_simulation(0.03)
	await _snap("04_burning_wasteland_boss.png")
	b2.queue_free()
	await _wait_frames(3)

	# 6. Frozen Underworld with Holy, Lightning, Flying & Final Boss
	sc.pending_battle_config = {"mode": "campaign", "level_num": 20}
	var b3 := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	root.add_child(b3)
	b3.gold = 1600
	b3.build_tower_on_pad("holy", 2).upgrade()
	b3.build_tower_on_pad("lightning", 3).upgrade()
	b3.build_tower_on_pad("ice", 5).upgrade()
	b3.build_tower_on_pad("archer", 6).upgrade()
	b3.build_tower_on_pad("fire", 7).upgrade()
	b3.spawn_enemy("infernal_boss", 1.0)
	b3.spawn_enemy("flying_demon", 1.0)
	b3.spawn_enemy("shadow_demon", 1.0)
	b3.spawn_enemy("demon_priest", 1.0)
	for s in range(110):
		b3.step_simulation(0.05)
	b3.cast_ability("holy_explosion", Vector2(420, 340))
	await _snap("05_frozen_underworld_action.png")
	b3.queue_free()

	quit(0)
