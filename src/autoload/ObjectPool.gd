extends Node

var _pools := {}

func register_pool(key: String, scene: PackedScene, prewarm_count: int = 10, parent: Node = null) -> void:
	if not _pools.has(key):
		_pools[key] = {"scene": scene, "inactive": [], "active": []}
	var target_parent := parent if parent != null else self
	for i in prewarm_count:
		var obj := scene.instantiate()
		obj.set_meta("_pool_key", key)
		obj.visible = false
		obj.process_mode = Node.PROCESS_MODE_DISABLED
		target_parent.add_child(obj)
		_pools[key]["inactive"].append(obj)

func acquire(key: String, parent: Node = null) -> Node:
	if not _pools.has(key):
		return null
	var pool: Dictionary = _pools[key]
	var obj: Node
	if pool["inactive"].size() > 0:
		obj = pool["inactive"].pop_back()
	else:
		obj = pool["scene"].instantiate()
		obj.set_meta("_pool_key", key)
		var target_parent := parent if parent != null else self
		target_parent.add_child(obj)
	pool["active"].append(obj)
	obj.visible = true
	obj.process_mode = Node.PROCESS_MODE_INHERIT
	if obj.has_method("on_pool_acquire"):
		obj.on_pool_acquire()
	return obj

func release(obj: Node) -> void:
	if not is_instance_valid(obj) or not obj.has_meta("_pool_key"):
		return
	var key: String = obj.get_meta("_pool_key")
	if not _pools.has(key):
		return
	var pool: Dictionary = _pools[key]
	pool["active"].erase(obj)
	if not pool["inactive"].has(obj):
		if obj.has_method("on_pool_release"):
			obj.on_pool_release()
		obj.visible = false
		obj.process_mode = Node.PROCESS_MODE_DISABLED
		pool["inactive"].append(obj)

func get_active_count(key: String) -> int:
	return _pools[key]["active"].size() if _pools.has(key) else 0
