extends Area2D
class_name PowerItem

# 1: Pearl (+150 pts), 2: Magnet (7s), 3: Shield (1 hit)
var item_type := 1
var time_acc := 0.0
var speed_y := 45.0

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
	var pulse := 1.0 + sin(time_acc * 6.0) * 0.1
	var cols := {1: Color(0.95, 0.95, 1.0), 2: Color(1.0, 0.25, 0.75), 3: Color(0.2, 0.85, 1.0)}
	var labels := {1: "★", 2: "M", 3: "S"}
	var c: Color = cols[item_type]
	draw_circle(Vector2.ZERO, 20.0 * pulse, Color(c.r, c.g, c.b, 0.28))
	draw_circle(Vector2.ZERO, 14.0 * pulse, c)
	draw_arc(Vector2.ZERO, 15.0 * pulse, 0, TAU, 20, Color.WHITE, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(-6, 6), labels[item_type], HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.08, 0.15))
