extends Area2D
class_name PearlOyster

var is_open := false
var timer := 2.5
var has_pearl := true
var tex: Texture2D
var tex: Texture2D

func _ready() -> void:
	tex = load("res://assets/sprites/oyster.png")

func _ready() -> void:
	tex = load("res://assets/sprites/oyster.png")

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
	if tex:
		var sy := 0.42 if is_open else 0.24
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.42, sy))
		draw_texture(tex, Vector2(-90, -70))
	if is_open and has_pearl:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(Vector2(0, -4), 9.0, Color.WHITE)
