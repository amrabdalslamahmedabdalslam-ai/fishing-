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
	var rad := 62.0
	var col := Color.WHITE if flash_timer > 0.0 else (Color(0.55, 0.65, 0.78) if state == "stunned" else Color(0.22, 0.34, 0.52))
	if state == "telegraph":
		draw_line(Vector2.ZERO, Vector2(dir * 900.0, 0), Color(1, 0.15, 0.15, 0.45), 4.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))
	var wag := sin(time_acc * (22.0 if state == "charge" else 10.0)) * 16.0
	var tail := PackedVector2Array([Vector2(-rad * 0.9, 0), Vector2(-rad * 1.8, -rad * 0.65 + wag), Vector2(-rad * 1.8, rad * 0.65 + wag)])
	draw_colored_polygon(tail, col.darkened(0.25))
	var fin := PackedVector2Array([Vector2(-10, -rad * 0.6), Vector2(15, -rad * 1.25), Vector2(32, -rad * 0.55)])
	draw_colored_polygon(fin, col.darkened(0.15))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir * 1.35, 0.75))
	draw_circle(Vector2.ZERO, rad, col)
	draw_circle(Vector2(0, rad * 0.25), rad * 0.65, Color(0.88, 0.92, 0.96, 0.7))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1.0))
	draw_circle(Vector2(rad * 0.55, -rad * 0.18), 11.0, Color.YELLOW)
	draw_circle(Vector2(rad * 0.62, -rad * 0.18), 5.0, Color.BLACK)

	# شريط صحة الزعيم فوقه
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-50, -rad - 28, 100, 10), Color(0.1, 0.1, 0.1, 0.8))
	draw_rect(Rect2(-48, -rad - 26, 96.0 * (float(hp) / float(max_hp)), 6), Color(0.95, 0.2, 0.25))
