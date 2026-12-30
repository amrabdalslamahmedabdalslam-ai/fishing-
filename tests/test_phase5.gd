extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	print("=== START PHASE 5 AUTOMATED TESTS ===")
	assert(load("res://src/autoload/AudioManager.gd") != null, "AudioManager failed")
	var hud_sc := load("res://src/ui/GameHUD.gd")
	assert(hud_sc != null, "GameHUD failed")
	print("=== ALL PHASE 5 TESTS PASSED ===")
	quit(0)
