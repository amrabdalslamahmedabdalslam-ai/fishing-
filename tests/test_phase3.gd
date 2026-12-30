extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	print("=== START PHASE 3 AUTOMATED TESTS ===")
	var f_scene: PackedScene = load("res://src/entities/fish/EnemyFish.tscn")
	assert(f_scene != null, "EnemyFish scene failed to load")
	var fish: EnemyFish = f_scene.instantiate()
	root.add_child(fish)
	fish.setup(4, Vector2(100, 100), 1.0, null)
	assert(fish.get_effective_tier() == 2, "Puffer default tier failed")
	fish.is_puffed = true
	assert(fish.get_effective_tier() == 3, "Puffer puffed tier failed")
	fish.free()
	print("=== ALL PHASE 3 TESTS PASSED ===")
	quit(0)
