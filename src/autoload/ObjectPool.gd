extends Node

var _pools := {}

func _prune(arr: Array) -> void:
	for i in range(arr.size() - 1, -1, -1):
		var n = arr[i]
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			arr.remove_at(i)

func register_pool(key: String, scene: PackedScene, prewarm_count: int = 10, parent: Node = null) -> void:
	if not _pools.has(key):
		_pools[key] = {"scene": scene, "inactive": [], "active": []}
	var pool: Dictionary = _pools[key]
	pool["scene"] = scene
	var ina: Array = pool["inactive"]
	var act: Array = pool["active"]
	var tp: Node = parent if parent != null else self
	for arr in [ina, act]:
		for i in range(arr.size() - 1, -1, -1):
			var n = arr[i]
			if not is_instance_valid(n) or n.is_queued_for_deletion() or n.get_parent() != tp:
				arr.remove_at(i)
	var need: int = maxi(0, prewarm_count - (ina.size() + act.size()))
	for i in need:
		var obj = scene.instantiate()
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
	var obj = null
	while ina.size() > 0:
		var cand = ina.pop_back()
		if is_instance_valid(cand) and not cand.is_queued_for_deletion():
			obj = cand
			break
	if obj == null:
		obj = pool["scene"].instantiate()
		obj.set_meta("_pool_key", key)
		var tp: Node = parent if parent != null else self
		tp.add_child(obj)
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
