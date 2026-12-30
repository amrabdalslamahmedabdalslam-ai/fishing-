extends Area2D
class_name Jellyfish

var time_acc := 0.0
var base_x := 640.0
var speed_y := 55.0
var dir_y := -1.0

func setup(pos: Vector2) -> void:
	global_position = pos
	base_x = pos.x
	time_acc = randf() * TAU

func _physics_process(delta: float) -> void:
	time_acc += delta
	var pulse := maxf(0.2, sin(time_acc * 3.2))
	global_position.y += dir_y * speed_y * pulse * delta
	global_position.x = base_x + sin(time_acc * 1.6) * 28.0
	if global_position.y < 110.0:
		dir_y = 1.0
	elif global_position.y > 630.0:
		dir_y = -1.0
	queue_redraw()

func _draw() -> void:
	var squ := sin(time_acc * 3.2) * 4.0
	var col := Color(0.92, 0.45, 0.95, 0.82)
	draw_arc(Vector2.ZERO, 22.0 + squ, PI, TAU, 18, col, 16.0)
	for t in [-12.0, -4.0, 4.0, 12.0]:
		var w := sin(time_acc * 6.0 + t) * 5.0
		draw_line(Vector2(t, 4), Vector2(t + w, 28), Color(1.0, 0.75, 1.0, 0.75), 2.5)
