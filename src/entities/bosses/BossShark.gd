extends Area2D
class_name BossShark

signal boss_defeated(bonus_points: int)

var max_hp := 5
var hp := 5
var state := "patrol" # patrol, telegraph, charge, stunned
var state_timer := 2.5
var dir := -1.0
var visual_dir := -1.0
var time_acc := 0.0
var flash_timer := 0.0
var swim_speed_cur := 9.0
var swim_phase := 0.0
var anim_t := 0.0
var player_ref: PlayerFish = null
var tex: Texture2D
var sprite: Sprite2D
var fish_mat: ShaderMaterial

func _ready() -> void:
	tex = load("res://assets/art/fish6.png")
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.hframes = 4
	sprite.vframes = 2
	sprite.show_behind_parent = true
	var sh := load("res://assets/shaders/fish_swim.gdshader") as Shader
	if sh:
		fish_mat = ShaderMaterial.new()
		fish_mat.shader = sh
		fish_mat.set_shader_parameter("swim_speed", 0.0)
		fish_mat.set_shader_parameter("hframes", 4.0)
		fish_mat.set_shader_parameter("vframes", 2.0)
		fish_mat.set_shader_parameter("outline_width", 0.75)
		fish_mat.set_shader_parameter("shimmer_strength", 0.24)
		fish_mat.set_shader_parameter("countershade", 0.24)
		fish_mat.set_shader_parameter("sat_boost", 1.08)
		fish_mat.set_shader_parameter("contrast_boost", 1.08)
		sprite.material = fish_mat
	add_child(sprite)

func setup(p_node: PlayerFish) -> void:
	player_ref = p_node
	global_position = Vector2(1150, 360)
	hp = max_hp
	state = "patrol"
	state_timer = 2.2
	dir = -1.0
	visual_dir = dir
	swim_phase = 0.0
	anim_t = 0.0

func _physics_process(delta: float) -> void:
	time_acc += delta
	flash_timer = max(0.0, flash_timer - delta)
	state_timer -= delta
	match state:
		"patrol":
			global_position.x += dir * 165.0 * delta
			global_position.y = 360.0 + sin(time_acc * 2.2) * 190.0
			if global_position.x < 180.0: dir = 1.0
			elif global_position.x > 1100.0: dir = -1.0
			if state_timer <= 0.0:
				state = "telegraph"
				state_timer = 1.1
				if is_instance_valid(player_ref):
					dir = sign(player_ref.global_position.x - global_position.x)
					if dir == 0.0: dir = -1.0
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
	visual_dir = lerpf(visual_dir, dir, 1.0 - exp(-10.0 * delta))
	var target_swim := 24.0 if state == "charge" else (15.0 if state == "telegraph" else (4.5 if state == "stunned" else 9.5))
	var target_amp := 0.036 if state == "charge" else (0.018 if state == "telegraph" else (0.012 if state == "stunned" else 0.022))
	swim_speed_cur = lerpf(swim_speed_cur, target_swim, 1.0 - exp(-8.0 * delta))
	swim_phase = fmod(swim_phase + swim_speed_cur * delta, TAU)
	anim_t = fmod(anim_t + delta * clampf(swim_speed_cur * 1.0, 4.5, 22.0), 8.0)
	if sprite:
		sprite.frame = int(anim_t)
		sprite.scale = Vector2(visual_dir * 0.72, 0.72)
		var target_rot := sin(time_acc * 14.0) * 0.08 if state == "stunned" else (cos(time_acc * 2.2) * 0.07 * visual_dir if state == "patrol" else 0.0)
		sprite.rotation = lerp_angle(sprite.rotation, target_rot, 1.0 - exp(-9.0 * delta))
	if fish_mat:
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("phase", swim_phase)
		fish_mat.set_shader_parameter("swim_amp", target_amp)
		if flash_timer > 0.0:
			fish_mat.set_shader_parameter("flash_amount", clampf(flash_timer / 0.6, 0.0, 1.0) * 0.85)
			fish_mat.set_shader_parameter("flash_color", Color(1.0, 1.0, 1.0))
		elif state == "telegraph":
			fish_mat.set_shader_parameter("flash_amount", (0.5 + 0.5 * sin(time_acc * 22.0)) * 0.28)
			fish_mat.set_shader_parameter("flash_color", Color(1.0, 0.2, 0.2))
		else:
			fish_mat.set_shader_parameter("flash_amount", 0.0)
	queue_redraw()

func can_be_damaged(player_pos: Vector2) -> bool:
	if state == "stunned" or GameManager.is_frenzy: return true
	return (dir > 0 and player_pos.x < global_position.x - 20.0) or (dir < 0 and player_pos.x > global_position.x + 20.0)

func take_hit() -> bool:
	if flash_timer > 0.0: return false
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-60, -85, 120, 12), Color(0.1, 0.1, 0.1, 0.85))
	draw_rect(Rect2(-58, -83, 116.0 * (float(hp) / float(max_hp)), 8), Color(0.95, 0.2, 0.25))
