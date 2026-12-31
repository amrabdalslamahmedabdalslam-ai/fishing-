extends Control

@export_file("*.tscn") var next_scene_path: String = "res://src/levels/main.tscn"

const LOGO_PATHS: Array[String] = [
	"res://assets/geoamr_splash.png",
	"res://assets/geoamr_splash.jpg",
]

var _logo: TextureRect
var _glow: TextureRect
var _flash: ColorRect
var _tween: Tween
var _skipping: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.25, 0.66, 0.96, 0.85), Color(0.04, 0.31, 0.61, 0.35), Color(0.0, 0.0, 0.0, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var glow_tex := GradientTexture2D.new()
	glow_tex.gradient = grad
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(0.5, 0.0)
	glow_tex.width = 256
	glow_tex.height = 256
	_glow = TextureRect.new()
	_glow.texture = glow_tex
	_glow.material = add_mat
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_glow)
	_logo = TextureRect.new()
	for p in LOGO_PATHS:
		if ResourceLoader.exists(p):
			_logo.texture = load(p) as Texture2D
			break
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_logo)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.9, 0.65, 0.0)
	_flash.material = add_mat
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	resized.connect(_layout)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_layout()
	_play_intro()

func _layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var logo_side: float = minf(vp.x, vp.y) * 0.72
	_logo.size = Vector2(logo_side, logo_side)
	_logo.position = (vp - _logo.size) * 0.5
	_logo.pivot_offset = _logo.size * 0.5
	var glow_side: float = logo_side * 1.45
	_glow.size = Vector2(glow_side, glow_side)
	_glow.position = (vp - _glow.size) * 0.5
	_glow.pivot_offset = _glow.size * 0.5

func _play_intro() -> void:
	if _skipping:
		return
	_logo.scale = Vector2(0.86, 0.86)
	_logo.modulate.a = 0.0
	_glow.scale = Vector2(0.65, 0.65)
	_glow.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_interval(0.15)
	_tween.tween_property(_logo, "modulate:a", 1.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_logo, "scale", Vector2.ONE, 1.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_glow, "modulate:a", 0.55, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_glow, "scale", Vector2(1.1, 1.1), 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_flash, "color:a", 0.22, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_flash, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_logo, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_glow, "modulate:a", 0.25, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_logo, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_glow, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_go_next)

func _input(event: InputEvent) -> void:
	if _skipping:
		return
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_skipping = true
		if _tween and _tween.is_valid():
			_tween.kill()
		var fade := create_tween()
		fade.tween_property(_logo, "modulate:a", 0.0, 0.2)
		fade.parallel().tween_property(_glow, "modulate:a", 0.0, 0.2)
		fade.parallel().tween_property(_flash, "color:a", 0.0, 0.15)
		fade.tween_callback(_go_next)

func _go_next() -> void:
	if not is_inside_tree():
		return
	if ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)
	else:
		push_error("SplashScreen: scene not found: " + next_scene_path)
