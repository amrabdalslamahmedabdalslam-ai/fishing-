extends Area2D
class_name PearlOyster

var is_open := false
var timer := 2.5
var has_pearl := true

func setup(pos: Vector2) -> void:
	global_position = pos
	is_open = false
	has_pearl = true
	timer = randf_range(2.0, 4.0)

func _physics_process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		is_open = not is_open
		if is_open:
			has_pearl = true
			timer = 3.2
		else:
			timer = 4.0
	queue_redraw()

func collect_pearl() -> bool:
	if is_open and has_pearl:
		has_pearl = false
		return true
	return false

func _draw() -> void:
	var shell_col := Color(0.45, 0.25, 0.55)
	draw_arc(Vector2(0, 8), 32.0, 0, PI, 20, shell_col, 14.0)
	var top_y := -18.0 if is_open else 4.0
	draw_arc(Vector2(0, top_y), 32.0, PI, TAU, 20, shell_col.lightened(0.15), 14.0)
	if is_open and has_pearl:
		draw_circle(Vector2(0, -2), 11.0, Color(0.95, 0.98, 1.0))
		draw_circle(Vector2(-3, -5), 3.5, Color.WHITE)
