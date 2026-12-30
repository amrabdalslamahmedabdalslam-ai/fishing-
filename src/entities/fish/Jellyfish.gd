extends Area2D
class_name Jellyfish

var time_acc := 0.0
var base_x := 640.0
var speed_y := 55.0
var dir_y := -1.0
var anim_t := 0.0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/art/jellyfish.png")
	sprite.hframes = 4
	sprite.vframes = 2
	sprite.centered = true
	sprite.scale = Vector2(0.42, 0.42)
	add_child(sprite)

func setup(pos: Vector2) -> void:
	global_position = pos
	base_x = pos.x
	time_acc = randf() * TAU
	anim_t = randf() * 8.0

func _physics_process(delta: float) -> void:
	time_acc += delta
	var pulse := maxf(0.2, sin(time_acc * 3.2))
	global_position.y += dir_y * speed_y * pulse * delta
	global_position.x = base_x + sin(time_acc * 1.6) * 28.0
	if global_position.y < 110.0: dir_y = 1.0
	elif global_position.y > 630.0: dir_y = -1.0
	anim_t = fmod(anim_t + delta * (8.0 if pulse > 0.5 else 4.0), 8.0)
	if sprite:
		sprite.frame = clampi(int(anim_t), 0, 7)
		var squ := sin(time_acc * 3.2) * 0.045
		sprite.scale = Vector2(0.42 + squ, 0.42 - squ)
