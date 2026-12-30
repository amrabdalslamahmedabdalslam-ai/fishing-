extends SceneTree

func _init() -> void:
	print("=== START PHASE 4 AUTOMATED TESTS ===")
	assert(load("res://src/entities/items/PowerItem.tscn") != null, "PowerItem failed")
	var boss_sc := load("res://src/entities/bosses/BossShark.tscn")
	assert(boss_sc != null, "BossShark failed")
	var b := boss_sc.instantiate()
	root.add_child(b)
	b.setup(null)
	assert(b.hp == 5, "Boss HP init failed")
	b.free()
	print("=== ALL PHASE 4 TESTS PASSED ===")
	quit(0)
