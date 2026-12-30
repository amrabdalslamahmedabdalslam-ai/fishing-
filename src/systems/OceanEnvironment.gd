extends Node2D
class_name OceanEnvironment

var bg_rect: ColorRect
var mat: ShaderMaterial
var time_acc := 0.0
var bubbles := []
var corals := []

const STAGE_PALETTES := {
	1: [Color(0.06, 0.58, 0.88), Color(0.01, 0.16, 0.36)],
	2: [Color(0.04, 0.45, 0.72), Color(0.01, 0.10, 0.25)],
	3: [Color(0.08, 0.22, 0.48), Color(0.01, 0.04, 0.14)]
}

func _ready() -> void:
	bg_rect = ColorRect.new()
	bg_rect.size = Vector2(1280, 720)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/underwater.gdshader")
	bg_rect.material = mat
	add_child(bg_rect)
	set_stage_theme(GameManager.current_stage)

	for i in 32:
		bubbles.append({
			"p": Vector2(randf_range(0, 1280), randf_range(0, 720)),
			"r": randf_range(2.0, 6.5),
			"s": randf_range(35.0, 90.0)
		})
	var c_cols := [Color(0.88, 0.32, 0.45), Color(0.22, 0.75, 0.52), Color(0.92, 0.58, 0.18), Color(0.55, 0.35, 0.82)]
	for i in 14:
		corals.append({
			"x": i * 98.0 + randf_range(-15, 15),
			"h": randf_range(55.0, 130.0),
			"w": randf_range(18.0, 34.0),
			"col": c_cols[i % c_cols.size()],
			"phase": randf() * TAU
		})

func set_stage_theme(stage_id: int) -> void:
	var idx := clampi(stage_id, 1, 3)
	mat.set_shader_parameter("top_color", STAGE_PALETTES[idx][0])
	mat.set_shader_parameter("bottom_color", STAGE_PALETTES[idx][1])

func _process(delta: float) -> void:
	time_acc += delta
	for b in bubbles:
		b["p"].y -= b["s"] * delta
		b["p"].x += sin(time_acc * 2.2 + b["r"]) * 12.0 * delta
		if b["p"].y < -10.0:
			b["p"] = Vector2(randf_range(0, 1280), 730.0)
	queue_redraw()

func _draw() -> void:
	# قاع رملي ناعم
	draw_rect(Rect2(0, 675, 1280, 45), Color(0.82, 0.72, 0.52, 0.35))
	# شعاب مرجانية وأعشاب تتمايل
	for c in corals:
		var sway := sin(time_acc * 1.8 + c["phase"]) * 14.0
		var base_x: float = c["x"]
		var h: float = c["h"]
		var w: float = c["w"]
		var pts := PackedVector2Array([
			Vector2(base_x - w * 0.5, 720),
			Vector2(base_x + sway, 720 - h),
			Vector2(base_x + w * 0.5, 720)
		])
		draw_colored_polygon(pts, c["col"])
	# فقاعات الهوا
	for b in bubbles:
		draw_circle(b["p"], b["r"], Color(0.85, 0.98, 1.0, 0.3))
		draw_arc(b["p"], b["r"], 0, TAU, 14, Color(1, 1, 1, 0.5), 1.2)
