extends Node2D
class_name OceanEnvironment

var bg_rect: ColorRect
var bg_sprite: Sprite2D
var bg_textures := {}
var mat: ShaderMaterial
var time_acc := 0.0
var cur_stage := 1
var px_off := 0.0
var corals_mid := []
var corals_fg := []
var tex_pink: Texture2D
var tex_green: Texture2D
var ridge_far := PackedVector2Array()
var ridge_mid := PackedVector2Array()
var sand_far_pts := PackedVector2Array()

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
	bg_rect.show_behind_parent = true
	mat = ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/underwater.gdshader")
	bg_rect.material = mat
	add_child(bg_rect)
	for i in range(1, 4):
		var bp := "res://assets/bg/bg%d.jpg" % i
		if ResourceLoader.exists(bp): bg_textures[i] = load(bp)
	bg_sprite = Sprite2D.new()
	bg_sprite.centered = true
	bg_sprite.show_behind_parent = true
	add_child(bg_sprite)
	set_stage_theme(GameManager.current_stage)
	for i in 15:
		corals_mid.append({"x": i * 135.0 - 160.0, "sc": randf_range(0.36, 0.56), "pink": i % 3 == 0, "phase": randf() * TAU})
	for i in 20:
		corals_fg.append({"x": i * 105.0 - 220.0, "sc": randf_range(0.56, 0.96), "pink": i % 2 == 0, "phase": randf() * TAU})
	_init_particles()

func set_stage_theme(stage_id: int) -> void:
	cur_stage = clampi(stage_id, 1, 3)
	if mat:
		mat.set_shader_parameter("top_color", STAGE_PALETTES[cur_stage][0])
		mat.set_shader_parameter("bottom_color", STAGE_PALETTES[cur_stage][1])
	if bg_sprite and bg_textures.has(cur_stage):
		bg_sprite.texture = bg_textures[cur_stage]

func _init_particles() -> void:
	var snow := CPUParticles2D.new()
	snow.amount = 42
	snow.lifetime = 8.0
	snow.preprocess = 4.0
	snow.position = Vector2(640, 360)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(760, 380)
	snow.direction = Vector2(0.35, -1.0)
	snow.spread = 180.0
	snow.gravity = Vector2(0, -3)
	snow.initial_velocity_min = 6.0
	snow.initial_velocity_max = 18.0
	snow.scale_amount_min = 0.20
	snow.scale_amount_max = 0.50
	snow.texture = _make_dot_tex(false)
	snow.color_ramp = _make_alpha_ramp(0.38)
	add_child(snow)

	var bub := CPUParticles2D.new()
	bub.amount = 34
	bub.lifetime = 7.5
	bub.preprocess = 5.0
	bub.position = Vector2(640, 680)
	bub.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bub.emission_rect_extents = Vector2(760, 12)
	bub.direction = Vector2(0.0, -1.0)
	bub.spread = 10.0
	bub.gravity = Vector2(0, -16)
	bub.initial_velocity_min = 38.0
	bub.initial_velocity_max = 86.0
	bub.scale_amount_min = 0.25
	bub.scale_amount_max = 0.68
	bub.texture = _make_dot_tex(true)
	bub.color_ramp = _make_alpha_ramp(0.75)
	add_child(bub)

func _make_dot_tex(is_ring: bool) -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.width = 24 if is_ring else 16
	gt.height = gt.width
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	if is_ring:
		g.set_color(0, Color(0.82, 0.98, 1.0, 0.16))
		g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		g.add_point(0.72, Color(0.95, 1.0, 1.0, 0.88))
	else:
		g.set_color(0, Color(0.88, 0.98, 1.0, 1.0))
		g.set_color(1, Color(0.88, 0.98, 1.0, 0.0))
	gt.gradient = g
	return gt

func _make_alpha_ramp(peak_a: float) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	g.add_point(0.15, Color(1.0, 1.0, 1.0, peak_a))
	g.add_point(0.80, Color(1.0, 1.0, 1.0, peak_a * 0.85))
	return g

func _process(delta: float) -> void:
	time_acc += delta
	var target_px := sin(time_acc * 0.25) * 18.0
	if get_parent():
		var p: Node2D = get_parent().get("player") as Node2D
		if is_instance_valid(p):
			target_px = clampf((p.global_position.x - 640.0) * 0.22, -160.0, 160.0)
	px_off = lerpf(px_off, target_px, 1.0 - exp(-5.0 * delta))
	if bg_sprite and bg_sprite.texture:
		var vsz := get_viewport_rect().size
		var tsz := bg_sprite.texture.get_size()
		var vw := maxf(1280.0, vsz.x)
		var vh := maxf(720.0, vsz.y)
		if tsz.x > 0.0 and tsz.y > 0.0:
			var bsc := maxf((vw + 260.0) / tsz.x, (vh + 80.0) / tsz.y)
			bg_sprite.scale = Vector2(bsc, bsc)
			bg_sprite.position = Vector2(vw * 0.5 - px_off * 0.22, vh * 0.5)
	queue_redraw()

func _fill_ridge(arr: PackedVector2Array, vw: float, base_y: float, amp: float, freq: float, shift: float, ph: float) -> void:
	arr.clear()
	for i in range(19):
		var x := lerpf(-220.0, vw + 220.0, float(i) / 18.0)
		var y := base_y + sin((x + shift) * freq + ph) * amp + cos((x + shift) * freq * 2.1) * amp * 0.4
		arr.append(Vector2(x, y))
	arr.append(Vector2(vw + 220.0, 790.0))
	arr.append(Vector2(-220.0, 790.0))

func _draw() -> void:
	var vw := maxf(1280.0, get_viewport_rect().size.x)
	var pal: Array = STAGE_PALETTES[cur_stage]
	var top_c: Color = pal[0]
	var bot_c: Color = pal[1]
	var far_col := bot_c.lerp(top_c, 0.28)
	far_col.a = 0.24
	_fill_ridge(ridge_far, vw, 515.0, 58.0, 0.0042, px_off * 0.25, 0.0)
	draw_colored_polygon(ridge_far, far_col)
	var mid_col := bot_c.lerp(top_c, 0.14)
	mid_col.a = 0.30
	_fill_ridge(ridge_mid, vw, 590.0, 36.0, 0.0062, px_off * 0.45, 2.1)
	draw_colored_polygon(ridge_mid, mid_col)
	var mid_tint := bot_c.lerp(Color(0.85, 0.96, 1.0), 0.35)
	mid_tint.a = 0.38
	for c in corals_mid:
		var tex := tex_pink if c["pink"] else tex_green
		if tex:
			var sc: float = c["sc"]
			var sway := sin(time_acc * 1.15 + c["phase"]) * 0.05
			draw_set_transform(Vector2(c["x"] - px_off * 0.55, 656.0), sway, Vector2(sc, sc))
			pass # [REMOVED_CLASH] mid coral
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return
	# [REMOVED_CLASH]
	var sand_mix := 0.28 if cur_stage == 1 else (0.48 if cur_stage == 2 else 0.68)
	_fill_ridge(sand_far_pts, vw, 646.0, 7.0, 0.007, px_off * 0.70, 1.0)
	draw_colored_polygon(sand_far_pts, Color(0.76, 0.65, 0.40).lerp(bot_c, sand_mix + 0.18))
	draw_rect(Rect2(-220, 665, vw + 440, 130), Color(0.90, 0.78, 0.49).lerp(bot_c, sand_mix * 0.65))
	draw_rect(Rect2(-220, 665, vw + 440, 9), Color(0.98, 0.89, 0.63).lerp(top_c, sand_mix * 0.35))
	var caust_a := 0.14 if cur_stage == 1 else (0.10 if cur_stage == 2 else 0.06)
	for i in 10:
		var cx := fposmod(i * 185.0 - px_off * 0.85 + time_acc * 18.0, vw + 260.0) - 130.0
		draw_set_transform(Vector2(cx, 678.0 + float(i % 3) * 14.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 44.0 + sin(time_acc * 2.2 + float(i)) * 12.0, Color(0.75, 0.96, 1.0, caust_a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fg_tint := Color(0.95, 0.98, 1.0).lerp(bot_c, sand_mix * 0.22)
	for c in corals_fg:
		var tex := tex_pink if c["pink"] else tex_green
		if tex:
			var sc: float = c["sc"]
			var cx: float = c["x"] - px_off
			draw_set_transform(Vector2(cx, 686.0), 0.0, Vector2(1.0, 0.28))
			draw_circle(Vector2.ZERO, 46.0 * sc, Color(0.02, 0.08, 0.14, 0.30))
			draw_set_transform(Vector2(cx, 685.0), sin(time_acc * 1.8 + c["phase"]) * 0.08, Vector2(sc, sc))
			draw_texture(tex, Vector2(-90, -210), fg_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
