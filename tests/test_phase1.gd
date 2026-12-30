extends SceneTree

func _init() -> void:
print("=== START PHASE 1 AUTOMATED TESTS ===")
var ps := PackedScene.new()
var n := Node2D.new()
ps.pack(n)
n.free()

ObjectPool.register_pool("test_fish", ps, 5, root)
var a := ObjectPool.acquire("test_fish", root)
assert(a != null and ObjectPool.get_active_count("test_fish") == 1, "Pool acquire failed")
ObjectPool.release(a)
assert(ObjectPool.get_active_count("test_fish") == 0, "Pool release failed")

GameManager.reset_run(1)
GameManager.register_eat(1, 20, Vector2.ZERO)
assert(GameManager.score == 20 and GameManager.combo == 1, "GameManager eat failed")
SaveManager.record_score(GameManager.score)
assert(int(SaveManager.data["high_score"]) >= 20, "SaveManager failed")

print("=== ALL PHASE 1 TESTS PASSED ===")
quit(0)
