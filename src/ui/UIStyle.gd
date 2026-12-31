class_name UIStyle
extends RefCounted

static func rarity_color(rar: String) -> Color:
	if rar == "أسطوري":
		return Color(1.0, 0.82, 0.18)
	if rar == "ممتاز":
		return Color(0.78, 0.48, 1.0)
	if rar == "نادر":
		return Color(0.28, 0.88, 1.0)
	return Color(0.72, 0.82, 0.92)

static func chamfer_poly(r: Rect2, cut: float = 12.0) -> PackedVector2Array:
	var c: float = minf(cut, minf(r.size.x, r.size.y) * 0.42)
	var x0: float = r.position.x
	var y0: float = r.position.y
	var x1: float = r.end.x
	var y1: float = r.end.y
	return PackedVector2Array([
		Vector2(x0 + c, y0), Vector2(x1, y0),
		Vector2(x1, y1 - c), Vector2(x1 - c, y1),
		Vector2(x0, y1), Vector2(x0, y0 + c),
	])

static func draw_panel(ctrl: Control, r: Rect2, bg: Color, border: Color, cut: float = 12.0, bw: float = 2.0, shadow: bool = true) -> void:
	if shadow:
		var sr := Rect2(r.position + Vector2(4.0, 6.0), r.size)
		ctrl.draw_colored_polygon(chamfer_poly(sr, cut), Color(0.0, 0.02, 0.08, 0.52))
	var pts: PackedVector2Array = chamfer_poly(r, cut)
	ctrl.draw_colored_polygon(pts, bg)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ctrl.draw_polyline(closed, border, bw, true)

static func draw_shine(ctrl: Control, r: Rect2, t: float, speed: float = 0.75, alpha: float = 0.24) -> void:
	var ph: float = fmod(t * speed, 3.8)
	if ph >= 1.0:
		return
	var band: float = clampf(r.size.x * 0.22, 24.0, 72.0)
	var sh: float = minf(22.0, r.size.y * 0.38)
	var cx: float = r.position.x - band + ph * (r.size.x + band * 2.0)
	var x0: float = r.position.x + minf(6.0, r.size.x * 0.1)
	var x1: float = r.end.x - minf(6.0, r.size.x * 0.1)
	var tl: float = clampf(cx, x0, x1)
	var tr: float = clampf(cx + band, x0, x1)
	var br: float = clampf(cx + band - sh, x0, x1)
	var bl: float = clampf(cx - sh, x0, x1)
	if tr > tl + 1.0 and br > bl + 1.0:
		var p := PackedVector2Array([Vector2(tl, r.position.y + 2.0), Vector2(tr, r.position.y + 2.0), Vector2(br, r.end.y - 2.0), Vector2(bl, r.end.y - 2.0)])
		ctrl.draw_colored_polygon(p, Color(1.0, 1.0, 1.0, alpha))
static func draw_btn(ctrl: Control, font: Font, r: Rect2, label: String, bg: Color, border: Color, txt_col: Color, fsize: int = 20, cut: float = 12.0, t: float = -1.0, accent: Color = Color(0, 0, 0, 0)) -> void:
	draw_panel(ctrl, r, bg, border, cut, 2.5, true)
	ctrl.draw_rect(Rect2(r.position.x + cut, r.position.y + 2.0, maxf(0.0, r.size.x - cut - 4.0), minf(12.0, r.size.y * 0.25)), Color(1.0, 1.0, 1.0, 0.18))
	if accent.a > 0.0:
		ctrl.draw_rect(Rect2(r.position.x + 1.0, r.position.y + cut, 6.0, maxf(0.0, r.size.y - cut - 2.0)), accent)
	if t >= 0.0:
		draw_shine(ctrl, r, t, 0.65, 0.22)
	var ty: float = r.position.y + r.size.y * 0.5 + float(fsize) * 0.34
	ctrl.draw_string(font, Vector2(r.position.x + 1.5, ty + 2.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fsize, Color(0.0, 0.0, 0.0, 0.55))
	ctrl.draw_string(font, Vector2(r.position.x, ty), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fsize, txt_col)

static func draw_bar(ctrl: Control, r: Rect2, ratio: float, fill: Color, border: Color) -> void:
	var p: float = clampf(ratio, 0.0, 1.0)
	ctrl.draw_rect(r, Color(0.02, 0.06, 0.14, 0.92))
	if p > 0.0:
		var fw: float = r.size.x * p
		ctrl.draw_rect(Rect2(r.position.x, r.position.y, fw, r.size.y), fill)
		ctrl.draw_rect(Rect2(r.position.x, r.position.y, fw, r.size.y * 0.4), Color(1.0, 1.0, 1.0, 0.28))
	ctrl.draw_rect(r, border, false, 1.4)

static func draw_red_dot(ctrl: Control, pos: Vector2, t: float) -> void:
	var s: float = 1.0 + 0.12 * sin(t * 5.2)
	ctrl.draw_circle(pos, 12.0 * s, Color(1.0, 0.2, 0.2, 0.32))
	ctrl.draw_circle(pos, 8.5 * s, Color(0.98, 0.16, 0.18))
	ctrl.draw_arc(pos, 8.5 * s, 0.0, TAU, 18, Color.WHITE, 1.8, true)

static func draw_god_rays(ctrl: Control, vw: float, t: float) -> void:
	for i in 4:
		var bx: float = vw * (0.18 + float(i) * 0.21) + sin(t * 0.35 + float(i) * 1.4) * 28.0
		var w_top: float = 54.0 + float(i % 2) * 28.0
		var w_bot: float = w_top * 3.1
		var sway: float = 95.0 + float(i) * 18.0
		var a: float = 0.045 + 0.02 * sin(t * 0.9 + float(i))
		var pts := PackedVector2Array([Vector2(bx - w_top * 0.5, 0.0), Vector2(bx + w_top * 0.5, 0.0), Vector2(bx + sway + w_bot * 0.5, 720.0), Vector2(bx + sway - w_bot * 0.5, 720.0)])
		ctrl.draw_colored_polygon(pts, Color(0.55, 0.88, 1.0, a))

static func draw_star(ctrl: Control, center: Vector2, rad: float, fill: Color, border: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rr: float = rad if (i % 2 == 0) else rad * 0.44
		pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
	ctrl.draw_colored_polygon(pts, fill)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ctrl.draw_polyline(closed, border, 1.6, true)

static func draw_hex_halo(ctrl: Control, center: Vector2, rad: float, col: Color, t: float) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		var ang: float = t * 0.35 + float(i) * TAU / 6.0
		pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ctrl.draw_polyline(closed, col, 2.2, true)
