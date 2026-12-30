extends Area2D
class_name Jellyfish

var time_acc := 0.0
var base_x := 640.0
var speed_y := 55.0
var dir_y := -1.0
var tex: Texture2D
var tex: Texture2D

func _ready() -> void:
	tex = load("res://assets/sprites/jellyfish.png")

func _ready() -> void:
	tex = load("res://assets/sprites/jellyfish.png")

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
	if tex:
		var squ := sin(time_acc * 3.2) * 0.06
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.35 + squ, 0.35 - squ))
		draw_texture(tex, Vector2(-80, -100))
