extends Node2D
class_name OceanEnvironment

var bg_rect: ColorRect
var mat: ShaderMaterial
var time_acc := 0.0
var bubbles := []
var corals := []
var tex_pink: Texture2D
var tex_green: Texture2D

const STAGE_PALETTES := {
	1: [Color(0.06, 0.58, 0.88), Color(0.01, 0.16, 0.36)],
	2: [Color(0.04, 0.45, 0.72), Color(0.01, 0.10, 0.25)],
	3: [Color(0.08, 0.22, 0.48), Color(0.01, 0.04, 0.14)]
}

func _ready() -> void:
	tex_pink = load("res://assets/sprites/coral_pink.png")
	tex_green = load("res://assets/sprites/coral_green.png")
	bg_rect = ColorRect.new()
	bg_rect.size = Vector2(2400, 1200)
	bg_rect.position = Vector2(-300, -100)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/underwater.gdshader")
	bg_rect.material = mat
	add_child(bg_rect)
	set_stage_theme(GameManager.current_stage)

	for i in 38:
		bubbles.append({"p": Vector2(randf_range(0, 1800), randf_range(0, 720)), "r": randf_range(2.5, 7.0), "s": randf_range(35.0, 90.0)})
	for i in 16:
		corals.append({"x": i * 115.0 + 30.0, "sc": randf_range(0.55, 0.95), "pink": i % 2 == 0, "phase": randf() * TAU})

func set_stage_theme(stage_id: int) -> void:
	var idx := clampi(stage_id, 1, 3)
	mat.set_shader_parameter("top_color", STAGE_PALETTES[idx][0])
	mat.set_shader_parameter("bottom_color", STAGE_PALETTES[idx][1])

func _process(delta: float) -> void:
	time_acc += delta
	var vw := get_viewport_rect().size.x
	for b in bubbles:
		b["p"].y -= b["s"] * delta
		b["p"].x += sin(time_acc * 2.2 + b["r"]) * 12.0 * delta
		if b["p"].y < -10.0:
			b["p"] = Vector2(randf_range(0, maxf(1280.0, vw)), 730.0)
	queue_redraw()

func _draw() -> void:
	var vw := maxf(1280.0, get_viewport_rect().size.x)
	# قاع رملي ذهبي بعرض الشاشة بالكامل
	draw_rect(Rect2(-100, 665, vw + 200, 120), Color(0.88, 0.76, 0.48, 0.92))
	draw_rect(Rect2(-100, 665, vw + 200, 10), Color(0.96, 0.86, 0.60, 0.95))
	# شعاب مرجانية عالية الدقة تتمايل في القاع
	for c in corals:
		var tex := tex_pink if c["pink"] else tex_green
		if tex:
			var sway := sin(time_acc * 1.8 + c["phase"]) * 0.08
			var sc: float = c["sc"]
			draw_set_transform(Vector2(c["x"], 685), sway, Vector2(sc, sc))
			draw_texture(tex, Vector2(-90, -210))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in bubbles:
		draw_circle(b["p"], b["r"], Color(0.85, 0.98, 1.0, 0.35))
		draw_arc(b["p"], b["r"], 0, TAU, 14, Color(1, 1, 1, 0.6), 1.3)
