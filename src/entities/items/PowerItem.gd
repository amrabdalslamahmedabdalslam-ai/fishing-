extends Area2D
class_name PowerItem

# 1: Gold Coin (+150 pts), 2: Magnet (7s), 3: Shield (1 hit)
var item_type := 1
var time_acc := 0.0
var speed_y := 45.0
var coin_tex: Texture2D
var shield_tex: Texture2D

func _ready() -> void:
	coin_tex = load("res://assets/art/gold_coin.png")
	shield_tex = load("res://assets/art/shield_icon.png")

func setup(type_id: int, pos: Vector2) -> void:
	item_type = clampi(type_id, 1, 3)
	global_position = pos
	time_acc = randf() * TAU

func _physics_process(delta: float) -> void:
	time_acc += delta
	global_position.y -= speed_y * delta
	global_position.x += sin(time_acc * 3.0) * 18.0 * delta
	if global_position.y < -40.0:
		ObjectPool.release(self)
	else:
		queue_redraw()

func _draw() -> void:
	var pulse := 1.0 + sin(time_acc * 6.0) * 0.09
	if item_type == 1 and coin_tex:
		var fi := int(time_acc * 12.0) % 8
		var src := Rect2((fi % 4) * 60, floori(fi / 4.0) * 60, 60, 60)
		draw_circle(Vector2.ZERO, 24.0 * pulse, Color(1.0, 0.88, 0.25, 0.22))
		draw_texture_rect_region(coin_tex, Rect2(-22.0 * pulse, -22.0 * pulse, 44.0 * pulse, 44.0 * pulse), src)
	elif item_type == 3 and shield_tex:
		draw_circle(Vector2.ZERO, 24.0 * pulse, Color(0.2, 0.9, 1.0, 0.26))
		draw_texture_rect(shield_tex, Rect2(-21.0 * pulse, -21.0 * pulse, 42.0 * pulse, 42.0 * pulse), false)
	else:
		var c := Color(1.0, 0.25, 0.75)
		draw_circle(Vector2.ZERO, 20.0 * pulse, Color(c.r, c.g, c.b, 0.28))
		draw_circle(Vector2.ZERO, 14.0 * pulse, c)
		draw_arc(Vector2.ZERO, 15.0 * pulse, 0, TAU, 20, Color.WHITE, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(-6, 6), "M", HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.08, 0.15))
