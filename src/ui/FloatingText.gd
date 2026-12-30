extends Node2D
class_name FloatingText

var text := ""
var color := Color.WHITE
var alpha := 1.0

func setup(pos: Vector2, msg: String, col: Color = Color.WHITE) -> void:
	global_position = pos
	text = msg
	color = col
	alpha = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	global_position.y -= 52.0 * delta
	alpha -= delta * 1.15
	if alpha <= 0.0:
		ObjectPool.release(self)
	else:
		queue_redraw()

func _draw() -> void:
	var c := color
	c.a = clamp(alpha, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(0, 0, 0, c.a * 0.7))
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, c)
