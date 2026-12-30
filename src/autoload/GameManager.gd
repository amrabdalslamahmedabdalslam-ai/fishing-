extends Node

var score := 0
var lives := 3
var current_stage := 1
var player_tier := 1
var growth := 0.0
var combo := 0
var combo_timer := 0.0
var is_frenzy := false

const COMBO_WINDOW := 2.4

func reset_run(stage_id: int = 1) -> void:
	score = 0
	lives = 3
	current_stage = stage_id
	player_tier = 1
	growth = 0.0
	combo = 0
	combo_timer = 0.0
	is_frenzy = false
	EventBus.run_started.emit(stage_id)

func _process(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
			is_frenzy = false
			EventBus.combo_updated.emit(0, false)

func register_eat(fish_tier: int, base_points: int, pos: Vector2) -> void:
	combo += 1
	combo_timer = COMBO_WINDOW
	is_frenzy = combo >= 5
	var earned := base_points * (2 if is_frenzy else 1)
	score += earned
	SaveManager.data["total_fish_eaten"] = int(SaveManager.data["total_fish_eaten"]) + 1
	growth = min(100.0, growth + fish_tier * 6.5)
	EventBus.fish_eaten.emit(fish_tier, earned, pos)
	EventBus.combo_updated.emit(combo, is_frenzy)
	if growth >= 100.0 and player_tier < 3:
		player_tier += 1
		growth = 0.0
		EventBus.player_grew.emit(player_tier, 0.0)
	elif growth >= 100.0 and player_tier == 3:
		SaveManager.record_score(score)
		EventBus.stage_completed.emit(current_stage, score)
	else:
		EventBus.player_grew.emit(player_tier, growth)

func register_damage() -> void:
	lives -= 1
	combo = 0
	is_frenzy = false
	EventBus.combo_updated.emit(0, false)
	EventBus.player_damaged.emit(lives)
	if lives <= 0:
		SaveManager.record_score(score)
		EventBus.game_over.emit(score)
