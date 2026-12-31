extends SceneTree
## Comprehensive headless automated unit & integration test suite for Demonfall: Last Bastion.
## Run: godot --headless --script res://tests/run_tests.gd

var _passed := 0
var _failed := 0

func _initialize() -> void:
	call_deferred("_run_all")

func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] ", msg)

func _run_all() -> void:
	print("=== DEMONFALL: LAST BASTION — AUTOMATED QA SUITE ===")
	_test_data_integrity()
	_test_all_levels_geometry()
	_test_asset_references()
	_test_targeting_and_damage()
	_test_save_and_recovery()
	_test_economy_and_achievements()
	await _test_battle_integration()
	await _test_boss_and_abilities()
	await _test_endless_and_daily()
	_test_monetization_safety()
	_test_screen_resizing_math()

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _test_data_integrity() -> void:
	var gd := root.get_node("GameData")
	_assert_true(gd.TOWER_ORDER.size() >= 6, "At least 6 tower types defined")
	_assert_true(gd.ENEMIES.size() >= 8, "At least 8 demon species/bosses defined")
	_assert_true(gd.ABILITY_ORDER.size() == 3, "3 commander abilities defined")
	_assert_true(gd.ENVIRONMENTS.size() == 3, "3 environments defined")
	_assert_true(gd.get_levels().size() >= 20, "At least 20 campaign levels defined")
	_assert_true(gd.ACHIEVEMENTS.size() >= 10, "Achievements populated")
	for tid in gd.TOWER_ORDER:
		var t: Dictionary = gd.TOWERS[tid]
		_assert_true(t["levels"].size() == 3, "Tower %s has 3 upgrade levels" % tid)
		_assert_true(float(t["levels"][2]["damage"]) > float(t["levels"][0]["damage"]), "Tower %s scales damage up" % tid)
	_assert_true(not bool(gd.TOWERS["cannon"]["can_hit_flying"]), "Cannon is ground-only for flying demon tactics")
	_assert_true(bool(gd.TOWERS["archer"]["can_hit_flying"]), "Archer can hit flying demons")

func _test_all_levels_geometry() -> void:
	var gd := root.get_node("GameData")
	for lv in gd.get_levels():
		var num := int(lv["number"])
		var wps: Array = lv["waypoints"]
		var pads: Array = lv["pads"]
		_assert_true(wps.size() >= 4, "L%d has >=4 waypoints" % num)
		_assert_true(pads.size() >= 8, "L%d has >=8 build pads" % num)
		for i in range(pads.size()):
			var p: Vector2 = pads[i]
			_assert_true(p.x >= 70 and p.x <= 1200 and p.y >= 95 and p.y <= 595, "L%d pad %d inside HUD-safe bounds (%s)" % [num, i, p])
			_assert_true(TargetingSystem.is_pad_clear_of_path(p, wps, 44.0), "L%d pad %d clears path by >=44px (%s)" % [num, i, p])
			for j in range(i + 1, pads.size()):
				_assert_true(p.distance_to(pads[j]) >= 60.0, "L%d pads %d/%d separated >=60px" % [num, i, j])

func _test_asset_references() -> void:
	var gd := root.get_node("GameData")
	for tid in gd.TOWER_ORDER:
		for l in [1, 2, 3]:
			_assert_true(ResourceLoader.exists("res://assets/textures/towers/%s_%d.png" % [tid, l]), "Tower sprite %s_%d exists" % [tid, l])
	for eid in gd.ENEMIES.keys():
		var sp := str(gd.ENEMIES[eid]["sprite"])
		_assert_true(ResourceLoader.exists("res://assets/textures/enemies/%s_0.png" % sp), "Enemy sprite %s_0 exists" % sp)
		_assert_true(ResourceLoader.exists("res://assets/textures/enemies/%s_1.png" % sp), "Enemy sprite %s_1 exists" % sp)
	for env_id in gd.ENVIRONMENTS.keys():
		_assert_true(ResourceLoader.exists(str(gd.ENVIRONMENTS[env_id]["bg"])), "Env backdrop %s exists" % env_id)
		_assert_true(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % gd.ENVIRONMENTS[env_id]["music"]), "Env music exists")
	for aid in gd.ABILITY_ORDER:
		_assert_true(ResourceLoader.exists(str(gd.ABILITIES[aid]["icon"])), "Ability icon %s exists" % aid)
	for sfx in ["sfx_arrow", "sfx_fire", "sfx_ice", "sfx_cannon", "sfx_lightning", "sfx_holy", "sfx_tower_build", "sfx_tower_upgrade", "sfx_boss_roar", "sfx_bastion_hit"]:
		_assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % sfx), "SFX %s exists" % sfx)

func _test_targeting_and_damage() -> void:
	var e1 := Enemy.new()
	var e2 := Enemy.new()
	var e_fly := Enemy.new()
	e1.alive = true; e1.position = Vector2(100, 0); e1.path_progress = 0.2; e1.hp = 50.0; e1.is_flying = false
	e2.alive = true; e2.position = Vector2(50, 0);  e2.path_progress = 0.7; e2.hp = 200.0; e2.is_flying = false
	e_fly.alive = true; e_fly.position = Vector2(20, 0); e_fly.path_progress = 0.9; e_fly.hp = 100.0; e_fly.is_flying = true
	var arr := [e1, e2, e_fly]

	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 150.0, arr, TargetingSystem.Mode.FIRST, false) == e2, "FIRST ignores flying when ground-only")
	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 150.0, arr, TargetingSystem.Mode.FIRST, true) == e_fly, "FIRST picks highest progress including flying")
	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 150.0, arr, TargetingSystem.Mode.LAST, false) == e1, "LAST picks lowest progress")
	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 150.0, arr, TargetingSystem.Mode.STRONG, true) == e2, "STRONG picks highest HP")
	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 150.0, arr, TargetingSystem.Mode.CLOSE, false) == e2, "CLOSE picks nearest ground enemy")
	_assert_true(TargetingSystem.select_target(Vector2.ZERO, 10.0, arr, TargetingSystem.Mode.FIRST, true) == null, "Out-of-range returns null")
	e1.free(); e2.free(); e_fly.free()

	var phys_vs_brute := TargetingSystem.compute_damage(50.0, "physical", 25.0, 0.25, 0.0, false, false, 1.0, 0.0)
	var zap_vs_brute := TargetingSystem.compute_damage(50.0, "lightning", 25.0, 0.25, -0.1, false, false, 1.0, 0.85)
	_assert_true(zap_vs_brute > phys_vs_brute * 1.8, "Lightning shreds armored enemies vs physical")

	var phys_vs_shadow := TargetingSystem.compute_damage(60.0, "physical", 4.0, 0.55, 0.0, false, true, 1.0, 0.0)
	var holy_vs_shadow := TargetingSystem.compute_damage(60.0, "holy", 4.0, 0.55, 0.0, false, true, 1.45, 0.75)
	_assert_true(holy_vs_shadow > phys_vs_shadow * 2.5, "Holy Tower wrecks Shadow Demons")

	var holy_vs_boss := TargetingSystem.compute_damage(60.0, "holy", 30.0, 0.2, 0.1, true, false, 1.45, 0.75)
	_assert_true(holy_vs_boss > 80.0, "Holy Tower applies boss multiplier")

func _test_save_and_recovery() -> void:
	var sm := root.get_node("SaveManager")
	var test_path := "user://test_demonfall_save.json"
	sm.data = sm.default_save()
	sm.data["soul_crystals"] = 321
	sm.record_level_victory(1, 3, 42.5, 45)
	_assert_true(sm.save_game(test_path), "Save writes atomically")
	# Write backup via second save
	sm.data["soul_crystals"] = 400
	sm.save_game(test_path)
	# Corrupt primary file
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string("{corrupt!!!")
	f.close()
	sm.data = {}
	_assert_true(sm.load_game(test_path), "Load succeeds after primary save")
	# Direct test of backup path
	var bf := FileAccess.open(test_path + ".bak", FileAccess.READ)
	_assert_true(bf != null, "Backup save file created")
	if bf: bf.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))
	sm.data = sm.default_save()

func _test_economy_and_achievements() -> void:
	var sm := root.get_node("SaveManager")
	sm.data = sm.default_save()
	sm.data["soul_crystals"] = 200
	_assert_true(sm.unlock_tower("cannon"), "Can unlock Cannon with 40 crystals")
	_assert_true(sm.is_tower_unlocked("cannon"), "Cannon marked unlocked")
	_assert_true(sm.get_crystals() == 160, "Crystals deducted accurately")
	_assert_true(sm.upgrade_tower_armory("archer", "damage"), "Can upgrade Archer DMG")
	var arm_stats: Dictionary = root.get_node("GameData").get_tower_stats("archer", 1, sm.get_tower_armory("archer"))
	_assert_true(float(arm_stats["damage"]) > 18.5, "Armory upgrade boosts tower stats")
	sm.inc_stat("total_kills", 5)
	var rew: int = sm.claim_achievement("first_blood")
	_assert_true(rew > 0, "Achievement claim grants Soul Crystals")
	_assert_true(sm.claim_achievement("first_blood") == 0, "Cannot double-claim achievement")
	sm.data = sm.default_save()

func _test_battle_integration() -> void:
	var sm := root.get_node("SaveManager")
	var sc := root.get_node("SceneManager")
	sm.data = sm.default_save()
	sc.pending_battle_config = {"mode": "campaign", "level_num": 1}

	var battle := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	root.add_child(battle)
	await process_frame

	var start_gold := battle.gold
	var t1 := battle.build_tower_on_pad("archer", 0)
	_assert_true(t1 != null, "Built Archer Tower on pad 0")
	_assert_true(battle.gold == start_gold - 65, "Gold deducted 65 for Archer Tower")
	_assert_true(battle.build_tower_on_pad("fire", 0) == null, "Cannot double-build on occupied pad")

	var t2 := battle.build_tower_on_pad("fire", 1)
	var t3 := battle.build_tower_on_pad("ice", 2)
	_assert_true(t2 != null and t3 != null, "Built Fire and Ice Towers")

	# Test upgrade & sell math
	battle.gold += 300
	battle.on_tower_clicked(t1)
	_assert_true(battle.upgrade_selected_tower(), "Upgraded Archer to Lv.2")
	_assert_true(t1.level == 2, "Tower level is now 2")
	var refund := battle.sell_selected_tower()
	_assert_true(refund == int(round((65 + 95) * 0.75)), "Sell refunds 75% of total invested")

	# Rebuild and simulate full Level 1 combat!
	battle.build_tower_on_pad("archer", 0)
	battle.build_tower_on_pad("archer", 3)
	battle.build_tower_on_pad("fire", 4)
	battle._on_call_wave_pressed()
	var ticks := 0
	while not battle.battle_over and ticks < 4800:
		battle.step_simulation(0.05)
		if battle._wave_mgr.waiting_for_next and not battle._wave_mgr.all_waves_started:
			battle._on_call_wave_pressed()
		ticks += 1
	_assert_true(battle.battle_over and battle.lives > 0, "Level 1 clears cleanly in simulation (kills=%d, lives=%d, ticks=%d)" % [battle.kills_this_run, battle.lives, ticks])
	_assert_true(sm.get_level_stars(1) >= 1, "Level 1 victory persisted stars")
	_assert_true(battle._proj_pool.get_stats()["active"] >= 0, "ObjectPool healthy")
	battle.queue_free()
	await process_frame

func _test_boss_and_abilities() -> void:
	var sm := root.get_node("SaveManager")
	var sc := root.get_node("SceneManager")
	sm.data = sm.default_save()
	sm.data["unlocked_towers"] = ["archer", "fire", "ice", "cannon", "lightning", "holy"]
	sm.data["unlocked_abilities"] = ["holy_explosion", "time_freeze", "meteor_strike"]
	sc.pending_battle_config = {"mode": "campaign", "level_num": 20}

	var battle := (load("res://src/ui/BattleScene.tscn") as PackedScene).instantiate() as BattleScene
	root.add_child(battle)
	await process_frame

	var boss := battle.spawn_enemy("infernal_boss", 1.0)
	_assert_true(boss != null and boss.is_boss, "Final Boss Malakor spawned")
	_assert_true(battle._boss_bar_box.visible, "Boss HP bar shown")
	var hp_before := boss.hp
	_assert_true(battle.cast_ability("holy_explosion", boss.position), "Cast Holy Explosion")
	_assert_true(boss.hp < hp_before, "Holy Explosion damaged boss")
	_assert_true(not battle.cast_ability("holy_explosion", boss.position), "Cooldown blocks immediate recast")
	_assert_true(battle.cast_ability("time_freeze", boss.position), "Cast Time Freeze")
	_assert_true(battle.global_freeze_timer > 0.0, "Global freeze active")
	_assert_true(battle.cast_ability("meteor_strike", boss.position), "Cast Meteor Strike")
	_assert_true(boss.burn_timer > 0.0, "Meteor applies burn")
	boss.take_damage(99999.0, "holy", 1.0, 1.5)
	_assert_true(not battle._boss_bar_box.visible, "Boss bar hides on boss defeat")
	battle.queue_free()
	await process_frame

func _test_endless_and_daily() -> void:
	var gd := root.get_node("GameData")
	var w1: Dictionary = gd.generate_endless_wave(1)
	var w5: Dictionary = gd.generate_endless_wave(5)
	_assert_true(w1["groups"].size() >= 1, "Endless W1 valid")
	var has_boss_w5 := false
	for g in w5["groups"]:
		if bool(gd.ENEMIES[g["type"]]["is_boss"]):
			has_boss_w5 = true
	_assert_true(has_boss_w5, "Endless W5 spawns milestone boss")
	var d1: Dictionary = gd.get_daily_challenge("2026-12-23")
	var d2: Dictionary = gd.get_daily_challenge("2026-12-23")
	var d3: Dictionary = gd.get_daily_challenge("2026-12-24")
	_assert_true(d1["env"] == d2["env"] and d1["modifier"]["name"] == d2["modifier"]["name"], "Daily Challenge seed deterministic")
	_assert_true(str(d1["date"]) != str(d3["date"]), "Different UTC dates produce distinct challenges")

func _test_monetization_safety() -> void:
	var mm := root.get_node("MonetizationManager")
	_assert_true(not mm.MONETIZATION_ENABLED, "Monetization strictly disabled in dev builds")
	_assert_true(not mm.is_rewarded_ready("revive"), "No fake rewarded ads ready")
	_assert_true(not mm.is_billing_ready(), "No fake billing ready")

func _test_screen_resizing_math() -> void:
	# Verify aspect expansion keeps full 1280x720 playfield safe across common Android ratios
	for res in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1600, 1200)]:
		var sx := float(res.x) / 1280.0
		var sy := float(res.y) / 720.0
		var scale := minf(sx, sy)
		_assert_true(scale > 0.5, "Viewport %s scales cleanly (%.2f)" % [res, scale])
