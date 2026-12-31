extends Area2D
class_name PlayerFish

@export var base_speed := 520.0
@export var dash_multiplier := 1.65
@export var touch_offset := Vector2(0.0, -48.0)

var velocity := Vector2.ZERO
var facing := 1.0
var visual_facing := 1.0
var stamina := 1.0
var is_dashing := false
var invulnerable_timer := 0.0
var shock_timer := 0.0
var has_shield := false
var magnet_timer := 0.0
var eat_squash := 0.0
var swim_speed_cur := 8.5
var swim_phase := 0.0
var anim_t := 0.0
var cur_tier_visual := 0
var base_sprite_sc := 1.05
var trail_bubbles := []
var tier_tex := {}
var shield_tex: Texture2D
var sprite: Sprite2D
var fish_mat: ShaderMaterial

const TIER_CFG := {
	1: {"path": "res://assets/art/playfish.png", "sc": 1.05, "ol": 0.9},
	2: {"path": "res://assets/art/playmfish.png", "sc": 0.86, "ol": 1.1},
	3: {"path": "res://assets/art/playbfish.png", "sc": 0.72, "ol": 1.4}
}

func _ready() -> void:
	for k in TIER_CFG.keys():
		tier_tex[k] = load(String(TIER_CFG[k]["path"]))
	shield_tex = load("res://assets/art/shield_bubble.png")
	sprite = Sprite2D.new()
	sprite.centered = true
	sprite.hframes = 4
	sprite.vframes = 2
	var sh := load("res://assets/shaders/fish_swim.gdshader") as Shader
	if sh:
		fish_mat = ShaderMaterial.new()
		fish_mat.shader = sh
		fish_mat.set_shader_parameter("swim_speed", 0.0)
		fish_mat.set_shader_parameter("hframes", 4.0)
		fish_mat.set_shader_parameter("vframes", 2.0)
		fish_mat.set_shader_parameter("shimmer_strength", 0.22)
		fish_mat.set_shader_parameter("countershade", 0.22)
		fish_mat.set_shader_parameter("sat_boost", 1.10)
		fish_mat.set_shader_parameter("contrast_boost", 1.07)
		sprite.material = fish_mat
	add_child(sprite)
	EventBus.player_grew.connect(_on_player_grew)
	_update_scale_for_tier(GameManager.player_tier)

func _physics_process(delta: float) -> void:
	eat_squash = max(0.0, eat_squash - delta * 4.5)
	if shock_timer > 0.0: shock_timer -= delta
	if magnet_timer > 0.0: magnet_timer -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
		visible = int(invulnerable_timer * 16.0) % 2 == 0
	else:
		visible = true
	var wants_dash := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("ui_accept")
	if wants_dash and stamina > 0.08:
		is_dashing = true
		var st_m := float(ShopManager.get_active_data().get("stam_mult", 1.0))
		stamina = max(0.0, stamina - delta * (0.65 / st_m))
	else:
		is_dashing = false
		stamina = min(1.0, stamina + delta * 0.35)
	EventBus.stamina_updated.emit(stamina)
	var target := get_global_mouse_position()
	if DisplayServer.is_touchscreen_available():
		target += touch_offset
	var diff := target - global_position
	var sk_m := float(ShopManager.get_active_data().get("spd_mult", 1.0))
	var max_spd := base_speed * sk_m * (0.35 if shock_timer > 0.0 else (dash_multiplier if is_dashing else 1.0))
	var desired := diff.limit_length(max_spd) if diff.length() > 10.0 else Vector2.ZERO
	velocity = velocity.lerp(desired, 1.0 - exp(-(11.5 if desired.length() > 0.0 else 5.2) * delta))
	global_position += velocity * delta
	global_position.x = clamp(global_position.x, 45.0, maxf(1280.0, get_viewport_rect().size.x) - 45.0)
	global_position.y = clamp(global_position.y, 85.0, 680.0)
	if abs(velocity.x) > 14.0:
		facing = sign(velocity.x)
	visual_facing = lerpf(visual_facing, facing, 1.0 - exp(-14.0 * delta))
	rotation = lerp_angle(rotation, clamp(velocity.y / 650.0, -0.35, 0.35) * facing, 1.0 - exp(-10.0 * delta))
	var target_swim := 22.0 if is_dashing else (6.0 if shock_timer > 0.0 else (8.0 + (velocity.length() / base_speed) * 7.0))
	swim_speed_cur = lerpf(swim_speed_cur, target_swim, 1.0 - exp(-8.0 * delta))
	swim_phase = fmod(swim_phase + swim_speed_cur * delta, TAU)
	anim_t = fmod(anim_t + delta * clampf(swim_speed_cur * 1.1, 7.0, 22.0), 8.0)
	if sprite:
		sprite.frame = int(anim_t)
		var sx := visual_facing * base_sprite_sc * (1.0 + eat_squash * 0.28)
		var sy := base_sprite_sc * (1.0 - eat_squash * 0.20)
		sprite.scale = Vector2(sx, sy)
		var sk: Dictionary = ShopManager.get_active_data()
		sprite.modulate = Color(0.5, 0.95, 1.0) if shock_timer > 0.0 else (Color(1.25, 1.15, 0.7) if GameManager.is_frenzy else sk["tint"])
	if fish_mat:
		fish_mat.set_shader_parameter("frame_idx", float(sprite.frame))
		fish_mat.set_shader_parameter("phase", swim_phase)
		fish_mat.set_shader_parameter("swim_amp", 0.036 if is_dashing else 0.018)
		fish_mat.set_shader_parameter("flash_amount", 0.35 if shock_timer > 0.0 else (0.16 if GameManager.is_frenzy else 0.0))
		fish_mat.set_shader_parameter("flash_color", Color(0.45, 0.95, 1.0) if shock_timer > 0.0 else Color(1.0, 0.92, 0.45))
	if is_dashing and randf() < 0.45:
		trail_bubbles.append({"p": Vector2(-28.0 * facing, randf_range(-8, 8)), "r": randf_range(2.5, 5.5), "a": 0.85})
	for i in range(trail_bubbles.size() - 1, -1, -1):
		trail_bubbles[i]["p"].x -= facing * 110.0 * delta
		trail_bubbles[i]["p"].y -= 35.0 * delta
		trail_bubbles[i]["a"] -= delta * 1.8
		if trail_bubbles[i]["a"] <= 0.0: trail_bubbles.remove_at(i)
	queue_redraw()

func trigger_eat_feedback() -> void:
	eat_squash = 1.0

func trigger_damage_invulnerability() -> void:
	invulnerable_timer = 1.8
	velocity = Vector2.ZERO

func _on_player_grew(new_stage: int, _growth: float) -> void:
	_update_scale_for_tier(new_stage)

func _update_scale_for_tier(tier: int) -> void:
	var t := clampi(tier, 1, 3)
	if t == cur_tier_visual: return
	cur_tier_visual = t
	var cfg: Dictionary = TIER_CFG[t]
	base_sprite_sc = float(cfg["sc"])
	if sprite: sprite.texture = tier_tex.get(t)
	if fish_mat: fish_mat.set_shader_parameter("outline_width", float(cfg["ol"]))
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * (0.85 + t * 0.32), 0.25).set_trans(Tween.TRANS_BACK)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for tb in trail_bubbles:
		draw_circle(tb["p"], tb["r"], Color(0.85, 0.98, 1.0, tb["a"] * 0.5))
	if has_shield:
		if shield_tex:
			draw_texture_rect(shield_tex, Rect2(-46, -46, 92, 92), false, Color(1, 1, 1, 0.78))
		else:
			draw_arc(Vector2.ZERO, 38.0, 0, TAU, 32, Color(0.2, 0.9, 1.0, 0.85), 3.5)
