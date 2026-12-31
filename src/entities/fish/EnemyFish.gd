extends Area2D
class_name EnemyFish

var species_id := 1
var tier := 1
var base_speed := 130.0
var points := 15
var dir := 1.0
var visual_dir := 1.0
var phase := 0.0
var time_acc := 0.0
var is_chasing := false
var is_fleeing := false
var is_puffed := false
var puff_timer := 0.0
var puff_visual := 1.0
var swim_speed_cur := 9.0
var swim_phase := 0.0
var anim_t := 0.0
var nf := 8
var player_ref: PlayerFish = null
var textures := {}
var sprite: Sprite2D
var fish_mat: ShaderMaterial

const SPECIES_DATA := {
	1: {"tier": 1, "speed": 135.0, "pts": 15, "rad": 17.0, "path": "res://assets/art/fish1.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.38, "ol": 0.75},
	2: {"tier": 1, "speed": 165.0, "pts": 25, "rad": 19.0, "path": "res://assets/art/fish2.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.56, "ol": 0.75},
	3: {"tier": 2, "speed": 145.0, "pts": 45, "rad": 27.0, "path": "res://assets/art/fish3.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.08, "ol": 1.0},
	4: {"tier": 2, "speed": 110.0, "pts": 60, "rad": 28.0, "path": "res://assets/art/fish4.png", "hf": 4, "vf": 2, "nf": 8, "sc": 0.74, "ol": 1.25},
	5: {"tier": 3, "speed": 190.0, "pts": 120, "rad": 42.0, "path": "res://assets/art/fish5.png", "hf": 4, "vf": 2, "nf": 8, "sc": 0.46, "ol": 2.2},
	6: {"tier": 1, "speed": 118.0, "pts": 35, "rad": 18.0, "path": "res://assets/art/octopus.png", "hf": 3, "vf": 1, "nf": 3, "sc": 1.48, "ol": 0.75}
}

func _ready() -> void:
	for k in SPECIES_DATA.keys():
		textures[k] = load(String(SPECIES_DATA[k]["path"]))
	sprite = Sprite2D.new()
	sprite.centered = true
	sprite.show_behind_parent = true
	var sh := load("res://assets/shaders/fish_swim.gdshader") as Shader
	if sh:
		fish_mat = ShaderMaterial.new()
		fish_mat.shader = sh
		fish_mat.set_shader_parameter("swim_speed", 0.0)
		fish_mat.set_shader_parameter("shimmer_strength", 0.14)
		sprite.material = fish_mat
	add_child(sprite)

func setup(sp_id: int, start_pos: Vector2, move_dir: float, p_node: PlayerFish) -> void:
	species_id = clampi(sp_id, 1, 6)
	var d: Dictionary = SPECIES_DATA[species_id]
	tier = int(d["tier"])
	base_speed = float(d["speed"])
	points = int(d["pts"])
	nf = int(d["nf"])
	var hf := int(d["hf"])
	var vf := int(d["vf"])
	var base_sc := float(d["sc"])
	global_position = start_pos
	dir = move_dir
	visual_dir = dir
	phase = randf() * TAU
	swim_phase = phase
	anim_t = randf() * float(nf)
	swim_speed_cur = 9.0
	player_ref = p_node
	is_chasing = false
	is_fleeing = false
	is_puffed = false
	puff_visual = 1.0
	puff_timer = randf_range(1.0, 3.0)
	if sprite:
		sprite.texture = textures.get(species_id)
		sprite.hframes = hf
		sprite.vframes = vf
		sprite.frame = clampi(int(anim_t), 0, nf - 1)
		sprite.scale = Vector2(visual_dir * base_sc, base_sc)
		sprite.rotation = 0.0
		sprite.modulate = Color.WHITE
	if fish_mat:
		fish_mat.set_shader_parameter("hframes", float(hf))
		fish_mat.set_shader_parameter("vframes", float(vf))
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("outline_width", float(d["ol"]))
		fish_mat.set_shader_parameter("flash_amount", 0.0)
		fish_mat.set_shader_parameter("phase", swim_phase)
	var shape := $CollisionShape2D.shape as CircleShape2D
	if shape: shape.radius = float(d["rad"]) * 0.85

func _physics_process(delta: float) -> void:
	time_acc += delta
	if species_id == 4:
		puff_timer -= delta
		if puff_timer <= 0.0:
			is_puffed = not is_puffed
			puff_timer = 2.2 if is_puffed else 3.2
	var effective_tier := 3 if is_puffed else tier
	var spd := base_speed
	is_chasing = false
	is_fleeing = false
	if is_instance_valid(player_ref):
		var to_p := player_ref.global_position - global_position
		var dist := to_p.length()
		if effective_tier <= GameManager.player_tier and dist < 165.0:
			is_fleeing = true
			dir = sign(-to_p.x) if abs(to_p.x) > 10.0 else dir
			spd *= 1.45
			global_position.y += sign(-to_p.y) * 95.0 * delta
		elif effective_tier > GameManager.player_tier and dist < 240.0 and player_ref.invulnerable_timer <= 0.0:
			is_chasing = true
			dir = sign(to_p.x) if abs(to_p.x) > 10.0 else dir
			spd *= 1.38
			global_position.y += sign(to_p.y) * 110.0 * delta
	global_position.x += dir * spd * delta
	global_position.y += sin(time_acc * 3.8 + phase) * 24.0 * delta
	global_position.y = clamp(global_position.y, 90.0, 665.0)
	var vw := maxf(1280.0, get_viewport_rect().size.x if is_inside_tree() else 1280.0)
	if global_position.x < -160.0 or global_position.x > vw + 160.0:
		ObjectPool.release(self)
		return
	visual_dir = lerpf(visual_dir, dir, 1.0 - exp(-12.0 * delta))
	puff_visual = lerpf(puff_visual, 1.42 if is_puffed else 1.0, 1.0 - exp(-10.0 * delta))
	var d: Dictionary = SPECIES_DATA[species_id]
	var sc := float(d["sc"]) * puff_visual
	var target_swim := 6.0 if is_puffed else (18.5 if (is_chasing or is_fleeing) else (8.5 + (base_speed / 160.0) * 3.0))
	var target_amp := 0.010 if species_id == 6 else (0.012 if is_puffed else (0.030 if (is_chasing or is_fleeing) else 0.018))
	swim_speed_cur = lerpf(swim_speed_cur, target_swim, 1.0 - exp(-8.0 * delta))
	swim_phase = fmod(swim_phase + swim_speed_cur * delta, TAU)
	var fps := 6.0 if species_id == 6 else clampf(swim_speed_cur * 1.05, 5.5, 20.0)
	anim_t = fmod(anim_t + delta * fps, float(nf))
	if sprite:
		sprite.frame = clampi(int(anim_t), 0, nf - 1)
		sprite.scale = Vector2(visual_dir * sc, sc)
		sprite.rotation = lerp_angle(sprite.rotation, sin(time_acc * 3.8 + phase) * 0.09 * visual_dir, 1.0 - exp(-10.0 * delta))
		sprite.modulate = Color(1.25, 0.72, 0.72) if is_puffed else Color.WHITE
	if fish_mat:
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("phase", swim_phase)
		fish_mat.set_shader_parameter("swim_amp", target_amp)
		fish_mat.set_shader_parameter("flash_amount", 0.25 if is_puffed else 0.0)
		fish_mat.set_shader_parameter("flash_color", Color(1.0, 0.35, 0.35))
	queue_redraw()

func get_effective_tier() -> int:
	return 3 if is_puffed else tier

func _draw() -> void:
	var d: Dictionary = SPECIES_DATA[species_id]
	if is_chasing or is_puffed:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_string(ThemeDB.fallback_font, Vector2(-6, -float(d["rad"]) - 14), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 24, Color.RED)
