extends Area2D
class_name PlayerFish

@export var base_speed := 520.0
@export var dash_multiplier := 1.65
@export var touch_offset := Vector2(0.0, -48.0)

var velocity := Vector2.ZERO
var facing := 1.0
var stamina := 1.0
var is_dashing := false
var invulnerable_timer := 0.0
var shock_timer := 0.0
var has_shield := false
var magnet_timer := 0.0
var eat_squash := 0.0
var time_acc := 0.0
var trail_bubbles := []

func _ready() -> void:
	EventBus.player_grew.connect(_on_player_grew)
	_update_scale_for_tier(GameManager.player_tier)

func _physics_process(delta: float) -> void:
	time_acc += delta
	eat_squash = max(0.0, eat_squash - delta * 4.5)
	if shock_timer > 0.0:
		shock_timer -= delta
	if magnet_timer > 0.0:
		magnet_timer -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
		visible = int(invulnerable_timer * 16.0) % 2 == 0
	else:
		visible = true

	var wants_dash := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("ui_accept")
	if wants_dash and stamina > 0.08:
		is_dashing = true
		stamina = max(0.0, stamina - delta * 0.65)
	else:
		is_dashing = false
		stamina = min(1.0, stamina + delta * 0.35)
	EventBus.stamina_updated.emit(stamina)

	var target := get_global_mouse_position()
	if DisplayServer.is_touchscreen_available():
		target += touch_offset

	var diff := target - global_position
	var max_spd := base_speed * (0.35 if shock_timer > 0.0 else (dash_multiplier if is_dashing else 1.0))
	var desired := diff.limit_length(max_spd) if diff.length() > 10.0 else Vector2.ZERO
	velocity = velocity.lerp(desired, 1.0 - exp(-12.0 * delta))
	global_position += velocity * delta
	global_position.x = clamp(global_position.x, 45.0, 1235.0)
	global_position.y = clamp(global_position.y, 85.0, 680.0)

	if abs(velocity.x) > 14.0:
		facing = sign(velocity.x)
	rotation = clamp(velocity.y / 650.0, -0.35, 0.35) * facing
	if is_dashing and randf() < 0.45:
		trail_bubbles.append({"p": Vector2(-28.0 * facing, randf_range(-8, 8)), "r": randf_range(2.5, 5.5), "a": 0.85})
	for i in range(trail_bubbles.size() - 1, -1, -1):
		trail_bubbles[i]["p"].x -= facing * 110.0 * delta
		trail_bubbles[i]["p"].y -= 35.0 * delta
		trail_bubbles[i]["a"] -= delta * 1.8
		if trail_bubbles[i]["a"] <= 0.0:
			trail_bubbles.remove_at(i)
	queue_redraw()

func trigger_eat_feedback() -> void:
	eat_squash = 1.0

func trigger_damage_invulnerability() -> void:
	invulnerable_timer = 1.8
	velocity = Vector2.ZERO

func _on_player_grew(new_stage: int, _growth: float) -> void:
	_update_scale_for_tier(new_stage)

func _update_scale_for_tier(tier: int) -> void:
	var target_scale := 0.85 + (tier * 0.32)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * target_scale, 0.25).set_trans(Tween.TRANS_BACK)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for tb in trail_bubbles:
		draw_circle(tb["p"], tb["r"], Color(0.85, 0.98, 1.0, tb["a"] * 0.5))
	var rad := 26.0
	var col := Color(0.4, 0.9, 1.0) if shock_timer > 0.0 else (Color(1.0, 0.85, 0.1) if GameManager.is_frenzy else Color(1.0, 0.42, 0.08))
	var sx := facing * (1.0 + eat_squash * 0.22)
	var sy := 1.0 - (eat_squash * 0.16)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	var wag := sin(time_acc * (22.0 if is_dashing else 14.0)) * rad * 0.28
	var tail := PackedVector2Array([Vector2(-rad * 0.85, 0), Vector2(-rad * 1.7, -rad * 0.6 + wag), Vector2(-rad * 1.45, 0), Vector2(-rad * 1.7, rad * 0.6 + wag)])
	draw_colored_polygon(tail, col.darkened(0.25))
	var fin := PackedVector2Array([Vector2(-rad * 0.25, -rad * 0.55), Vector2(rad * 0.15, -rad * 1.12), Vector2(rad * 0.4, -rad * 0.52)])
	draw_colored_polygon(fin, col.lightened(0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx * 1.28, sy * 0.8))
	draw_circle(Vector2.ZERO, rad, col)
	draw_circle(Vector2(0, rad * 0.22), rad * 0.68, Color(1.0, 0.95, 0.82, 0.65))
	draw_circle(Vector2(-rad * 0.1, -rad * 0.22), rad * 0.72, col.lightened(0.22))
	# فم يفتح وقت الأكل أو الاندفاع
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	var mouth_open := clampf(eat_squash * 12.0 + (4.0 if is_dashing else 1.5), 1.0, 12.0)
	var mouth := PackedVector2Array([Vector2(rad * 0.65, rad * 0.12), Vector2(rad * 1.22, rad * 0.12 - mouth_open), Vector2(rad * 1.22, rad * 0.12 + mouth_open)])
	draw_colored_polygon(mouth, Color(0.35, 0.05, 0.08))
	# زعنفة جانبية وخياشيم
	draw_arc(Vector2(rad * 0.25, 0), rad * 0.42, -0.7, 0.7, 12, col.darkened(0.35), 2.2)
	var pfin := PackedVector2Array([Vector2(0, rad * 0.1), Vector2(-rad * 0.35, rad * 0.55 + wag * 0.3), Vector2(rad * 0.15, rad * 0.45)])
	draw_colored_polygon(pfin, col.lightened(0.25))
	# عين ولمعة 2004
	draw_circle(Vector2(rad * 0.58, -rad * 0.2), rad * 0.26, Color.WHITE)
	draw_circle(Vector2(rad * 0.66, -rad * 0.2), rad * 0.13, Color.BLACK)
	draw_circle(Vector2(rad * 0.62, -rad * 0.25), rad * 0.05, Color.WHITE)
	if has_shield:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_arc(Vector2.ZERO, rad * 1.48, 0, TAU, 28, Color(0.2, 0.9, 1.0, 0.85), 3.0)
