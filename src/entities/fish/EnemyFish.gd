extends Area2D
class_name EnemyFish

var species_id := 1
var tier := 1
var base_speed := 130.0
var points := 15
var dir := 1.0
var phase := 0.0
var time_acc := 0.0
var is_chasing := false
var is_puffed := false
var puff_timer := 0.0
var player_ref: PlayerFish = null
var textures := {}
var textures := {}

const SPECIES_DATA := {
	1: {"tier": 1, "speed": 135.0, "pts": 15, "rad": 17.0, "col": Color(1.0, 0.82, 0.15)},
	2: {"tier": 1, "speed": 165.0, "pts": 25, "rad": 19.0, "col": Color(0.25, 0.92, 0.72)},
	3: {"tier": 2, "speed": 145.0, "pts": 45, "rad": 27.0, "col": Color(0.35, 0.72, 1.0)},
	4: {"tier": 2, "speed": 110.0, "pts": 60, "rad": 28.0, "col": Color(0.85, 0.55, 0.95)},
	5: {"tier": 3, "speed": 190.0, "pts": 120, "rad": 42.0, "col": Color(0.92, 0.25, 0.32)}
}

func _ready() -> void:
	textures = {1: load("res://assets/sprites/fish_1.png"), 2: load("res://assets/sprites/fish_2.png"), 3: load("res://assets/sprites/fish_3.png"), 4: load("res://assets/sprites/fish_puffer.png"), 5: load("res://assets/sprites/shark.png")}

func _ready() -> void:
	textures = {1: load("res://assets/sprites/fish_1.png"), 2: load("res://assets/sprites/fish_2.png"), 3: load("res://assets/sprites/fish_3.png"), 4: load("res://assets/sprites/fish_puffer.png"), 5: load("res://assets/sprites/shark.png")}

func setup(sp_id: int, start_pos: Vector2, move_dir: float, p_node: PlayerFish) -> void:
	species_id = clampi(sp_id, 1, 5)
	var d: Dictionary = SPECIES_DATA[species_id]
	tier = d["tier"]
	base_speed = d["speed"]
	points = d["pts"]
	global_position = start_pos
	dir = move_dir
	phase = randf() * TAU
	player_ref = p_node
	is_chasing = false
	is_puffed = false
	puff_timer = randf_range(1.0, 3.0)
	var shape := $CollisionShape2D.shape as CircleShape2D
	if shape:
		shape.radius = d["rad"] * 0.85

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

	if is_instance_valid(player_ref):
		var to_p := player_ref.global_position - global_position
		var dist := to_p.length()
		if effective_tier <= GameManager.player_tier and dist < 165.0:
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

	if global_position.x < -160.0 or global_position.x > 1440.0:
		ObjectPool.release(self)
	else:
		queue_redraw()

func get_effective_tier() -> int:
	return 3 if is_puffed else tier

func _draw() -> void:
	var d: Dictionary = SPECIES_DATA[species_id]
	var t: Texture2D = textures.get(species_id)
	if t:
		var sc: float = (d["rad"] / 68.0) * (1.45 if is_puffed else 1.0)
		var wag := sin(time_acc * 13.0 + phase) * 0.05
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir * sc, sc + wag))
		draw_texture(t, Vector2(-128, -80), Color(1.3, 0.7, 0.7) if is_puffed else Color.WHITE)
	if is_chasing or is_puffed:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_string(ThemeDB.fallback_font, Vector2(-6, -d["rad"] - 14), "!", HORIZONTAL_ALIGNMENT_CENTER, -1, 24, Color.RED)
