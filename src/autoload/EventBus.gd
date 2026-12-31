extends Node
## Global decoupled signal bus for Demonfall: Last Bastion.

# Battle economy & HUD
signal gold_changed(new_gold: int)
signal lives_changed(new_lives: int, max_lives: int)
signal wave_changed(current_wave: int, total_waves: int)
signal wave_preview_ready(preview_data: Dictionary, countdown: float)
signal enemies_remaining_changed(count: int)
signal battle_state_changed(state: String)

# Entities
signal enemy_spawned(enemy: Node)
signal enemy_killed(enemy: Node, gold_reward: int, crystal_reward: int)
signal enemy_reached_bastion(enemy: Node, damage: int)
signal boss_spawned(boss_name: String, max_hp: float)
signal boss_hp_changed(hp: float, max_hp: float)
signal boss_defeated(boss_name: String)

# Towers
signal tower_selected(tower: Node)
signal tower_deselected()
signal tower_built(tower_id: String, pos: Vector2)
signal tower_upgraded(tower_id: String, new_level: int)
signal tower_sold(tower_id: String, refund: int)

# Abilities
signal ability_triggered(ability_id: String, world_pos: Vector2)
signal ability_cooldown_updated(ability_id: String, remaining: float, total: float)

# Meta & progression
signal crystals_changed(new_total: int)
signal achievement_unlocked(achievement_id: String)
signal save_completed()
signal settings_changed()
signal request_back_action()
signal battle_finished(victory: bool, summary: Dictionary)
