extends Node

var _pools := {}

func _prune(arr: Array) -> void:
	for i in range(arr.size() - 1, -1, -1):
		var n = arr[i]
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			arr.remove_at(i)

func register_pool(key: String, scene: PackedScene, prewarm_count: int = 10, parent: Node = null, max_size: int = 0) -> void:
	if not _pools.has(key):
		_pools[key] = {"scene": scene, "inactive": [], "active": [], "max_size": max_size}
	var pool: Dictionary = _pools[key]
	pool["scene"] = scene
	if max_size > 0:
		pool["max_size"] = max_size
	var ina: Array = pool["inactive"]
	var act: Array = pool["active"]
	var tp: Node = parent if parent != null else self
	for arr in [ina, act]:
		for i in range(arr.size() - 1, -1, -1):
			var n = arr[i]
			if not is_instance_valid(n) or n.is_queued_for_deletion() or n.get_parent() != tp:
				arr.remove_at(i)
	var cap: int = int(pool.get("max_size", 0))
	var target_pre: int = mini(prewarm_count, cap) if cap > 0 else prewarm_count
	var need: int = maxi(0, target_pre - (ina.size() + act.size()))
	for i in need:
		var obj: Node = scene.instantiate()
		obj.set_meta("_pool_key", key)
		obj.visible = false
		obj.process_mode = Node.PROCESS_MODE_DISABLED
		tp.add_child(obj)
		ina.append(obj)

func acquire(key: String, parent: Node = null) -> Node:
	if not _pools.has(key):
		return null
	var pool: Dictionary = _pools[key]
	var ina: Array = pool["inactive"]
	var act: Array = pool["active"]
	_prune(act)
	var obj: Node = null
	while ina.size() > 0:
		var cand = ina.pop_back()
		if is_instance_valid(cand) and not cand.is_queued_for_deletion():
			obj = cand
			break
	if obj == null:
		var cap: int = int(pool.get("max_size", 0))
		if cap > 0 and act.size() >= cap:
			return null
		obj = pool["scene"].instantiate()
		obj.set_meta("_pool_key", key)
		(parent if parent != null else self).add_child(obj)
	act.append(obj)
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
	var ina: Array = pool["inactive"]
	var act: Array = pool["active"]
	act.erase(obj)
	if obj.is_queued_for_deletion():
		return
	if not ina.has(obj):
		if obj.has_method("on_pool_release"):
			obj.on_pool_release()
		obj.visible = false
		obj.process_mode = Node.PROCESS_MODE_DISABLED
		ina.append(obj)

func get_active_count(key: String) -> int:
	if not _pools.has(key):
		return 0
	var act: Array = _pools[key]["active"]
	_prune(act)
	return act.size()

func get_pool_stats(key: String) -> Dictionary:
	if not _pools.has(key):
		return {"active": 0, "inactive": 0, "max": 0}
	var pool: Dictionary = _pools[key]
	_prune(pool["active"])
	_prune(pool["inactive"])
	return {"active": pool["active"].size(), "inactive": pool["inactive"].size(), "max": int(pool.get("max_size", 0))}
