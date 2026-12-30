extends Node

func _ready() -> void:
	print("=== START PHASE 1 AUTOMATED TESTS ===")
	var ps := PackedScene.new()
	var n := Node2D.new()
	ps.pack(n)
	n.free()
	var project_root := get_tree().root
	var object_pool := project_root.get_node("ObjectPool")
	object_pool.call("register_pool", "test_fish", ps, 5, project_root)
	var a = object_pool.call("acquire", "test_fish", project_root)
	assert(a != null and object_pool.call("get_active_count", "test_fish") == 1, "Pool acquire failed")
	object_pool.call("release", a)
	assert(object_pool.call("get_active_count", "test_fish") == 0, "Pool release failed")
	var game_manager := project_root.get_node("GameManager")
	game_manager.call("reset_run", 1)
	game_manager.call("register_eat", 1, 20, Vector2.ZERO)
	assert(game_manager.get("score") == 20 and game_manager.get("combo") == 1, "GameManager eat failed")
	var save_manager := project_root.get_node("SaveManager")
	save_manager.call("record_score", game_manager.get("score"))
	assert(int(save_manager.get("data")["high_score"]) >= 20, "SaveManager failed")
	print("=== ALL PHASE 1 TESTS PASSED ===")
	get_tree().quit(0)
