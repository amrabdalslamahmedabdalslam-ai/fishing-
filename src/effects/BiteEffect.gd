extends Node2D
class_name BiteEffect

var cump_tex: Texture2D
var drop_tex: Texture2D
var t := 0.0
var dur := 0.28
var drops: Array = []

func _ready() -> void:
	cump_tex = load("res://assets/art/cump.png")
	drop_tex = load("res://assets/art/water_drop.png")

func setup(pos: Vector2, facing: float = 1.0, sc: float = 1.0) -> void:
	global_position = pos
	scale = Vector2(signf(facing) * sc, sc)
	drops.clear()
	for i in 7:
		var ang := randf_range(-PI * 0.85, PI * 0.85)
		var spd := randf_range(90.0, 210.0)
		drops.append({
			"p": Vector2.ZERO,
			"v": Vector2(cos(ang), sin(ang)) * spd,
			"f": randi() % 5,
			"sz": randf_range(10.0, 18.0)
		})

func _process(delta: float) -> void:
	t += delta
	for d in drops:
		d["p"] += d["v"] * delta
		d["v"].y += 260.0 * delta
	if t >= dur:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var ratio := clampf(t / dur, 0.0, 1.0)
	var alpha := 1.0 - ratio * 0.85
	if cump_tex:
		var fi := mini(4, int(ratio * 5.0))
		var src := Rect2(fi * 108, 0, 108, 67)
		draw_texture_rect_region(cump_tex, Rect2(-54, -34, 108, 67), src, Color(1, 1, 1, alpha))
	if drop_tex:
		for d in drops:
			var ds := Rect2(int(d["f"]) * 13, 0, 13, 13)
			var s: float = d["sz"] * (1.0 - ratio * 0.45)
			draw_texture_rect_region(drop_tex, Rect2(d["p"].x - s * 0.5, d["p"].y - s * 0.5, s, s), ds, Color(0.85, 0.96, 1.0, alpha))
