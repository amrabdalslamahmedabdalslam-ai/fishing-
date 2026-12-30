extends Object

static func init_autoloads(root: Window) -> void:
	var list := [
		["EventBus", "res://src/autoload/EventBus.gd"],
		["SaveManager", "res://src/autoload/SaveManager.gd"],
		["ObjectPool", "res://src/autoload/ObjectPool.gd"],
		["GameManager", "res://src/autoload/GameManager.gd"],
		["AudioManager", "res://src/autoload/AudioManager.gd"],
		["AchievementManager", "res://src/autoload/AchievementManager.gd"],
		["StoryManager", "res://src/autoload/StoryManager.gd"]
	]
	for item in list:
		if root.get_node_or_null(item[0]) == null:
			var scr: GDScript = load(item[1])
			var node: Node = scr.new()
			node.name = item[0]
			root.add_child(node)
