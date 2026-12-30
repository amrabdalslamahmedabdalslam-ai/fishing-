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
var eat_squash := 0.0
var time_acc := 0.0

func _ready() -> void:
	EventBus.player_grew.connect(_on_player_grew)
	_update_scale_for_tier(GameManager.player_tier)

func _physics_process(delta: float) -> void:
	time_acc += delta
	eat_squash = max(0.0, eat_squash - delta * 4.5)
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
	var max_spd := base_speed * (dash_multiplier if is_dashing else 1.0)
	var desired := diff.limit_length(max_spd) if diff.length() > 10.0 else Vector2.ZERO
	velocity = velocity.lerp(desired, 1.0 - exp(-12.0 * delta))
	global_position += velocity * delta
	global_position.x = clamp(global_position.x, 45.0, 1235.0)
	global_position.y = clamp(global_position.y, 85.0, 680.0)

	if abs(velocity.x) > 14.0:
		facing = sign(velocity.x)
	rotation = clamp(velocity.y / 650.0, -0.35, 0.35) * facing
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
	var rad := 26.0
	var col := Color(1.0, 0.85, 0.1) if GameManager.is_frenzy else Color(1.0, 0.42, 0.08)
	var sx := facing * (1.0 + eat_squash * 0.22)
	var sy := 1.0 - (eat_squash * 0.16)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	var wag := sin(time_acc * (22.0 if is_dashing else 14.0)) * rad * 0.25
	var tail := PackedVector2Array([Vector2(-rad * 0.9, 0), Vector2(-rad * 1.65, -rad * 0.55 + wag), Vector2(-rad * 1.65, rad * 0.55 + wag)])
	draw_colored_polygon(tail, col.darkened(0.22))
	var fin := PackedVector2Array([Vector2(-rad * 0.2, -rad * 0.6), Vector2(rad * 0.15, -rad * 1.05), Vector2(rad * 0.35, -rad * 0.55)])
	draw_colored_polygon(fin, col.lightened(0.15))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx * 1.25, sy * 0.78))
	draw_circle(Vector2.ZERO, rad, col)
	draw_circle(Vector2(0, -rad * 0.18), rad * 0.75, col.lightened(0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
	draw_circle(Vector2(rad * 0.55, -rad * 0.18), rad * 0.24, Color.WHITE)
	draw_circle(Vector2(rad * 0.62, -rad * 0.18), rad * 0.12, Color.BLACK)
