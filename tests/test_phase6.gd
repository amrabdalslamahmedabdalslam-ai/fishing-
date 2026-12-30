extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	var ach: Node = root.get_node("AchievementManager")
	var sm: Node = root.get_node("SaveManager")
	var story: Node = root.get_node("StoryManager")
	print("=== START PHASE 6 INTEGRATION TESTS ===")
	ach.unlock("first_bite")
	assert(sm.data["achievements"].get("first_bite", false), "Achievement save failed")
	assert(load("res://src/entities/items/PearlOyster.tscn") != null, "PearlOyster failed")
	assert(load("res://src/entities/fish/Jellyfish.tscn") != null, "Jellyfish failed")
	assert(load("res://src/levels/main.tscn") != null, "Main scene failed")
	assert(story.INTRO_SCENES.has(1), "StoryManager failed")
	print("=== ALL PHASE 6 TESTS PASSED ===")
	quit(0)
