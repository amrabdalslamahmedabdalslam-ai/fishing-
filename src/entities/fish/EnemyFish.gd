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
var prev_y := 0.0
var vy_smooth := 0.0
var lunge_timer := 0.0
var lunge_cd := 0.0
var bubbles: Array = []
var bubble_cd := 0.0
var player_ref: PlayerFish = null
var textures := {}
var sprite: Sprite2D
var fish_mat: ShaderMaterial

const SPECIES_DATA := {
	1: {"tier": 1, "speed": 135.0, "pts": 15, "rad": 17.0, "path": "res://assets/art/fish1.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.38, "ol": 0.42},
	2: {"tier": 1, "speed": 165.0, "pts": 25, "rad": 19.0, "path": "res://assets/art/fish2.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.56, "ol": 0.42},
	3: {"tier": 2, "speed": 145.0, "pts": 45, "rad": 27.0, "path": "res://assets/art/fish3.png", "hf": 4, "vf": 2, "nf": 8, "sc": 1.08, "ol": 0.50},
	4: {"tier": 2, "speed": 110.0, "pts": 60, "rad": 28.0, "path": "res://assets/art/fish4.png", "hf": 4, "vf": 2, "nf": 8, "sc": 0.74, "ol": 0.65},
	5: {"tier": 3, "speed": 190.0, "pts": 120, "rad": 42.0, "path": "res://assets/art/fish5.png", "hf": 4, "vf": 2, "nf": 8, "sc": 0.46, "ol": 0.90},
	6: {"tier": 1, "speed": 118.0, "pts": 35, "rad": 18.0, "path": "res://assets/art/octopus.png", "hf": 3, "vf": 1, "nf": 3, "sc": 1.48, "ol": 0.42},
	7: {"tier": 1, "speed": 175.0, "pts": 20, "rad": 14.0, "path": "res://assets/art/sardine.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.25, "ol": 0.35},
	8: {"tier": 1, "speed": 128.0, "pts": 22, "rad": 18.0, "path": "res://assets/art/clownfish.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.27, "ol": 0.35},
	9: {"tier": 2, "speed": 182.0, "pts": 48, "rad": 24.0, "path": "res://assets/art/blue_tang.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.35, "ol": 0.35},
	10: {"tier": 2, "speed": 212.0, "pts": 75, "rad": 24.0, "path": "res://assets/art/barracuda.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.42, "ol": 0.40},
	11: {"tier": 3, "speed": 132.0, "pts": 145, "rad": 38.0, "path": "res://assets/art/manta_ray.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.56, "ol": 0.45},
	12: {"tier": 3, "speed": 242.0, "pts": 185, "rad": 34.0, "path": "res://assets/art/swordfish.png", "hf": 1, "vf": 1, "nf": 1, "sc": 0.56, "ol": 0.45}
}

func _ready() -> void:
	var p := get_parent()
	if p and p.has_meta("_fish_tex_cache"):
		textures = p.get_meta("_fish_tex_cache")
	sprite = Sprite2D.new()
	sprite.centered = true
	var sh: Shader = null
	if p and p.has_meta("_fish_sh_cache"):
		sh = p.get_meta("_fish_sh_cache") as Shader
	elif ResourceLoader.exists("res://assets/shaders/fish_swim.gdshader"):
		sh = load("res://assets/shaders/fish_swim.gdshader") as Shader
	if sh:
		fish_mat = ShaderMaterial.new()
		fish_mat.shader = sh
		fish_mat.set_shader_parameter("swim_speed", 0.0)
		fish_mat.set_shader_parameter("shimmer_strength", 0.22)
		fish_mat.set_shader_parameter("countershade", 0.20)
		fish_mat.set_shader_parameter("sat_boost", 1.12)
		fish_mat.set_shader_parameter("contrast_boost", 1.07)
		sprite.material = fish_mat
	add_child(sprite)

func on_pool_acquire() -> void:
	bubbles.clear()
	lunge_timer = 0.0
	lunge_cd = 0.0
	vy_smooth = 0.0
	bubble_cd = 0.0

func on_pool_release() -> void:
	bubbles.clear()
	is_chasing = false
	is_fleeing = false
	is_puffed = false

func setup(sp_id: int, start_pos: Vector2, move_dir: float, p_node: PlayerFish) -> void:
	species_id = clampi(sp_id, 1, 12)
	var d: Dictionary = SPECIES_DATA[species_id]
	if not textures.has(species_id):
		var path := String(d["path"])
		if ResourceLoader.exists(path):
			textures[species_id] = load(path)
	tier = int(d["tier"])
	base_speed = float(d["speed"])
	points = int(d["pts"])
	nf = int(d["nf"])
	var hf := int(d["hf"])
	var vf := int(d["vf"])
	var base_sc := float(d["sc"])
	global_position = start_pos
	prev_y = start_pos.y
	vy_smooth = 0.0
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
	lunge_timer = 0.0
	lunge_cd = 0.0
	bubbles.clear()
	if sprite:
		sprite.texture = textures.get(species_id, textures.get(1))
		sprite.hframes = hf
		sprite.vframes = vf
		sprite.frame = clampi(int(anim_t), 0, maxi(0, nf - 1))
		sprite.scale = Vector2(visual_dir * base_sc, base_sc)
		sprite.rotation = 0.0
		sprite.modulate = Color.WHITE
	if fish_mat:
		fish_mat.set_shader_parameter("hframes", float(hf))
		fish_mat.set_shader_parameter("vframes", float(vf))
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("outline_width", float(d["ol"]))
		fish_mat.set_shader_parameter("flash_amount", 0.0)
		fish_mat.set_shader_parameter("threat_amount", 0.0)
		fish_mat.set_shader_parameter("phase", swim_phase)
	var shape := $CollisionShape2D.shape as CircleShape2D
	if shape:
		shape.radius = float(d["rad"]) * 0.85

func _physics_process(delta: float) -> void:
	time_acc += delta
	lunge_cd = maxf(0.0, lunge_cd - delta)
	lunge_timer = maxf(0.0, lunge_timer - delta)
	if species_id == 4:
		puff_timer -= delta
		if puff_timer <= 0.0:
			is_puffed = not is_puffed
			puff_timer = 2.2 if is_puffed else 3.2
	var eff_t := 3 if is_puffed else tier
	var spd := base_speed
	is_chasing = false
	is_fleeing = false
	var ar := 270.0 if (species_id == 10 or species_id == 12) else 240.0
	var fr := 195.0 if (species_id == 7 or species_id == 9) else 165.0
	if is_instance_valid(player_ref):
		var to_p := player_ref.global_position - global_position
		var dist := to_p.length()
		if eff_t <= GameManager.player_tier and dist < fr:
			is_fleeing = true
			dir = sign(-to_p.x) if absf(to_p.x) > 10.0 else dir
			spd *= 1.52 if species_id == 7 else 1.45
			global_position.y += sign(-to_p.y) * (120.0 if species_id == 9 else 95.0) * delta
		elif eff_t > GameManager.player_tier and dist < ar and player_ref.invulnerable_timer <= 0.0:
			is_chasing = true
			dir = sign(to_p.x) if absf(to_p.x) > 10.0 else dir
			if (species_id == 10 or species_id == 12) and lunge_cd <= 0.0 and dist < 230.0:
				lunge_timer = 0.45
				lunge_cd = 2.2
			spd *= 1.65 if lunge_timer > 0.0 else 1.38
			global_position.y += sign(to_p.y) * (128.0 if lunge_timer > 0.0 else 108.0) * delta
	var ba := 32.0 if species_id == 8 else (16.0 if species_id == 11 else 24.0)
	var bs := 4.6 if species_id == 8 else (2.4 if species_id == 11 else 3.8)
	global_position.x += dir * spd * delta
	global_position.y = clampf(global_position.y + sin(time_acc * bs + phase) * ba * delta, 90.0, 665.0)
	var vw := maxf(1280.0, get_viewport_rect().size.x if is_inside_tree() else 1280.0)
	if (dir < 0.0 and global_position.x < -220.0) or (dir > 0.0 and global_position.x > vw + 220.0):
		ObjectPool.release(self)
		return
	var vy := (global_position.y - prev_y) / maxf(0.001, delta)
	prev_y = global_position.y
	vy_smooth = lerpf(vy_smooth, vy, 1.0 - exp(-9.0 * delta))
	visual_dir = lerpf(visual_dir, dir, 1.0 - exp(-12.0 * delta))
	puff_visual = lerpf(puff_visual, 1.42 if is_puffed else 1.0, 1.0 - exp(-10.0 * delta))
	var d: Dictionary = SPECIES_DATA[species_id]
	var sc := float(d["sc"]) * puff_visual
	var bank_y := 1.0 + absf(dir - visual_dir) * 0.05
	var t_sw := 5.5 if is_puffed else (20.0 if lunge_timer > 0.0 else (18.0 if (is_chasing or is_fleeing) else (5.8 if species_id == 11 else (8.5 + (base_speed / 160.0) * 3.0))))
	var t_am := 0.010 if species_id == 6 else (0.012 if is_puffed else (0.036 if species_id == 11 else (0.032 if (is_chasing or is_fleeing or lunge_timer > 0.0) else 0.020)))
	swim_speed_cur = lerpf(swim_speed_cur, t_sw, 1.0 - exp(-8.0 * delta))
	swim_phase = fmod(swim_phase + swim_speed_cur * delta, TAU)
	if nf > 1:
		anim_t = fmod(anim_t + delta * (6.0 if species_id == 6 else clampf(swim_speed_cur * 1.05, 5.5, 20.0)), float(nf))
	if sprite:
		sprite.frame = clampi(int(anim_t), 0, maxi(0, nf - 1))
		sprite.scale = Vector2(visual_dir * sc, sc * bank_y)
		sprite.rotation = lerp_angle(sprite.rotation, clampf(vy_smooth / 480.0, -0.28, 0.28) * visual_dir, 1.0 - exp(-10.0 * delta))
		sprite.modulate = Color(1.22, 0.72, 0.72) if is_puffed else Color.WHITE
	if fish_mat:
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("phase", swim_phase)
		fish_mat.set_shader_parameter("swim_amp", t_am)
		fish_mat.set_shader_parameter("threat_amount", 0.90 if (is_chasing or is_puffed) else 0.0)
		fish_mat.set_shader_parameter("flash_amount", 0.22 if is_puffed else (0.14 if lunge_timer > 0.0 else 0.0))
		fish_mat.set_shader_parameter("flash_color", Color(1.0, 0.35, 0.35) if is_puffed else Color(1.0, 0.92, 0.65))
	bubble_cd -= delta
	if (is_chasing or is_fleeing or lunge_timer > 0.0) and bubble_cd <= 0.0 and bubbles.size() < 4:
		bubbles.append({"p": global_position + Vector2(-visual_dir * float(d["rad"]) * 0.95, randf_range(-6.0, 6.0)), "r": randf_range(2.2, 4.4), "life": 0.65})
		bubble_cd = 0.16
	for i in range(bubbles.size() - 1, -1, -1):
		var b: Dictionary = bubbles[i]
		b["life"] = float(b["life"]) - delta
		var bp: Vector2 = b["p"]
		b["p"] = bp + Vector2(-dir * 12.0 * delta, -42.0 * delta)
		if float(b["life"]) <= 0.0:
			bubbles.remove_at(i)
	queue_redraw()

func get_effective_tier() -> int:
	return 3 if is_puffed else tier

func _draw() -> void:
	var rad := float(SPECIES_DATA[species_id]["rad"])
	draw_set_transform(Vector2(0.0, rad * 1.15), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, rad * 1.15, Color(0.0, 0.04, 0.10, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in bubbles:
		var bp: Vector2 = b["p"]
		var lp: Vector2 = bp - global_position
		var a := clampf(float(b["life"]) / 0.65, 0.0, 1.0) * 0.55
		var rr := float(b["r"])
		draw_arc(lp, rr, 0.0, TAU, 10, Color(0.76, 0.95, 1.0, a), 1.3, true)
		draw_circle(lp + Vector2(-rr * 0.3, -rr * 0.3), rr * 0.28, Color(1.0, 1.0, 1.0, a))
	if is_chasing or is_puffed:
		var cy := -rad * puff_visual - 22.0 + sin(time_acc * 12.0) * 2.5
		var pts := PackedVector2Array([Vector2(0, cy - 10.0), Vector2(8.0, cy), Vector2(0, cy + 10.0), Vector2(-8.0, cy)])
		draw_colored_polygon(pts, Color(1.0, 0.24, 0.16, 0.92))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1.0, 0.95, 0.85, 0.95), 1.6, true)
		draw_circle(Vector2(0, cy + 3.2), 1.8, Color.WHITE)
		draw_rect(Rect2(-1.4, cy - 5.2, 2.8, 6.0), Color.WHITE)
