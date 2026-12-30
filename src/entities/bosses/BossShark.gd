extends Area2D
class_name BossShark

signal boss_defeated(bonus_points: int)

var max_hp := 5
var hp := 5
var state := "patrol" # patrol, telegraph, charge, stunned
var state_timer := 2.5
var dir := -1.0
var time_acc := 0.0
var flash_timer := 0.0
var player_ref: PlayerFish = null
var tex: Texture2D
var tex: Texture2D

func _ready() -> void:
	tex = load("res://assets/sprites/shark.png")

func _ready() -> void:
	tex = load("res://assets/sprites/shark.png")

func setup(p_node: PlayerFish) -> void:
	player_ref = p_node
	global_position = Vector2(1150, 360)
	hp = max_hp
	state = "patrol"
	state_timer = 2.2

func _physics_process(delta: float) -> void:
	time_acc += delta
	flash_timer = max(0.0, flash_timer - delta)
	state_timer -= delta

	match state:
		"patrol":
			global_position.x += dir * 165.0 * delta
			global_position.y = 360.0 + sin(time_acc * 2.2) * 190.0
			if global_position.x < 180.0:
				dir = 1.0
			elif global_position.x > 1100.0:
				dir = -1.0
			if state_timer <= 0.0:
				state = "telegraph"
				state_timer = 1.1
				if is_instance_valid(player_ref):
					dir = sign(player_ref.global_position.x - global_position.x)
					if dir == 0.0:
						dir = -1.0
		"telegraph":
			if is_instance_valid(player_ref):
				global_position.y = lerpf(global_position.y, player_ref.global_position.y, 3.5 * delta)
			if state_timer <= 0.0:
				state = "charge"
				state_timer = 1.35
		"charge":
			global_position.x += dir * 640.0 * delta
			if global_position.x < 110.0 or global_position.x > 1170.0 or state_timer <= 0.0:
				state = "stunned"
				state_timer = 2.0
		"stunned":
			global_position.y += sin(time_acc * 18.0) * 1.5
			if state_timer <= 0.0:
				state = "patrol"
				state_timer = 2.4

	queue_redraw()

func can_be_damaged(player_pos: Vector2) -> bool:
	if state == "stunned" or GameManager.is_frenzy:
		return true
	var behind := (dir > 0 and player_pos.x < global_position.x - 20.0) or (dir < 0 and player_pos.x > global_position.x + 20.0)
	return behind

func take_hit() -> bool:
	if flash_timer > 0.0:
		return false
	hp -= 1
	flash_timer = 0.6
	if hp <= 0:
		boss_defeated.emit(1000)
		queue_free()
		return true
	return false

func _draw() -> void:
	if state == "telegraph":
		draw_line(Vector2.ZERO, Vector2(dir * 900.0, 0), Color(1, 0.15, 0.15, 0.5), 5.0)
	if tex:
		var wag := sin(time_acc * (22.0 if state == "charge" else 10.0)) * 0.06
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir * 0.85, 0.85 + wag))
		draw_texture(tex, Vector2(-128, -80), Color(1.5, 1.5, 1.5) if flash_timer > 0.0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-60, -85, 120, 12), Color(0.1, 0.1, 0.1, 0.85))
	draw_rect(Rect2(-58, -83, 116.0 * (float(hp) / float(max_hp)), 8), Color(0.95, 0.2, 0.25))
