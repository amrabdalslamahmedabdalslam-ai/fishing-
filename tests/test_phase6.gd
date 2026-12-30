extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	print("=== START PHASE 6 INTEGRATION TESTS ===")
	AchievementManager.unlock("first_bite")
	assert(SaveManager.data["achievements"].get("first_bite", false), "Achievement save failed")
	assert(load("res://src/entities/items/PearlOyster.tscn") != null, "PearlOyster failed")
	assert(load("res://src/entities/fish/Jellyfish.tscn") != null, "Jellyfish failed")
	assert(load("res://src/levels/main.tscn") != null, "Main scene failed")
	print("=== ALL PHASE 6 TESTS PASSED ===")
	quit(0)
