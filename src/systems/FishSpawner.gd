extends Node
class_name FishSpawner

var spawn_timer := 0.0
var player_ref: PlayerFish = null
var container_ref: Node = null

func setup(p_node: PlayerFish, container: Node) -> void:
	player_ref = p_node
	container_ref = container
	var f_scene := preload("res://src/entities/fish/EnemyFish.tscn")
	ObjectPool.register_pool("enemy_fish", f_scene, 24, container_ref)
	for i in 12:
		spawn_one(true)

func _process(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer <= 0.0 and ObjectPool.get_active_count("enemy_fish") < 18:
		spawn_one(false)
		spawn_timer = max(0.45, 1.15 - GameManager.current_stage * 0.15)

func spawn_one(inside_screen: bool = false) -> void:
	var fish := ObjectPool.acquire("enemy_fish", container_ref) as EnemyFish
	if not fish: return
	var roll := randf()
	var sp_id := 1
	if GameManager.player_tier == 1:
		sp_id = 1 if roll < 0.40 else (2 if roll < 0.68 else (6 if roll < 0.80 else (3 if roll < 0.93 else 5)))
	elif GameManager.player_tier == 2:
		sp_id = 2 if roll < 0.22 else (6 if roll < 0.34 else (3 if roll < 0.62 else (4 if roll < 0.86 else 5)))
	else:
		sp_id = 3 if roll < 0.28 else (4 if roll < 0.56 else (6 if roll < 0.68 else 5))
	var dir := 1.0 if randf() > 0.5 else -1.0
	var x := randf_range(90.0, 1190.0) if inside_screen else (-90.0 if dir > 0 else 1370.0)
	fish.setup(sp_id, Vector2(x, randf_range(95.0, 655.0)), dir, player_ref)
