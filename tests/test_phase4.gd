extends SceneTree

func _init() -> void:
	preload("res://tests/TestBootstrap.gd").init_autoloads(root)
	print("=== START PHASE 4 AUTOMATED TESTS ===")
	assert(load("res://src/entities/items/PowerItem.tscn") != null, "PowerItem failed")
	var boss_sc: PackedScene = load("res://src/entities/bosses/BossShark.tscn")
	assert(boss_sc != null, "BossShark failed")
	var b: BossShark = boss_sc.instantiate()
	root.add_child(b)
	b.setup(null)
	assert(b.hp == 5, "Boss HP init failed")
	b.free()
	print("=== ALL PHASE 4 TESTS PASSED ===")
	quit(0)
