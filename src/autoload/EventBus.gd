extends Node

signal fish_eaten(tier: int, points: int, world_pos: Vector2)
signal player_grew(new_stage: int, growth_percent: float)
signal player_damaged(remaining_lives: int)
signal combo_updated(combo_count: int, is_frenzy: bool)
signal stamina_updated(stamina_ratio: float)
signal stage_completed(stage_id: int, final_score: int)
signal game_over(final_score: int)
