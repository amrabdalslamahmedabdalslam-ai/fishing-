extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	print("=== START PHASE 2 AUTOMATED TESTS ===")
	var sh := load("res://assets/shaders/underwater.gdshader")
	assert(sh != null, "Shader failed to load")
	var env_script := load("res://src/systems/OceanEnvironment.gd")
	assert(env_script != null, "OceanEnvironment failed to load")
	var ft_scene := load("res://src/ui/FloatingText.tscn")
	assert(ft_scene != null, "FloatingText scene failed to load")
	print("=== ALL PHASE 2 TESTS PASSED ===")
	quit(0)
