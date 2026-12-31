class_name MenusUI
extends RefCounted
const UI := preload("res://src/ui/UIStyle.gd")
static func _hero(ctrl: Control, tex: Texture2D, rect: Rect2, tint: Color, ms: int) -> void:
	if not tex: return
	var fi: int = (ms / 120) % 8
	var cols: int = 4 if tex.get_width() < tex.get_height() * 4 else 8
	var rows: int = 2 if cols == 4 else 1
	var fw: float = float(tex.get_width()) / float(cols)
	var fh: float = float(tex.get_height()) / float(rows)
	ctrl.draw_texture_rect_region(tex, rect, Rect2(float(fi % cols) * fw, float(floori(float(fi) / float(cols))) * fh, fw, fh), tint)
static func _coin(ctrl: Control, tex: Texture2D, rect: Rect2, ms: int) -> void:
	if not tex: return
	var fi: int = (ms / 110) % 8
	ctrl.draw_texture_rect_region(tex, rect, Rect2(float(fi % 4) * 60.0, float(floori(float(fi) / 4.0)) * 60.0, 60.0, 60.0))
static func _buzz(ms: int = 18) -> void:
	if bool(SaveManager.data.get("vibration_enabled", true)): Input.vibrate_handheld(ms)
static func _skin_rect(i: int) -> Rect2:
	return Rect2(452.0 + float(i % 5) * 154.0, 132.0 + float(floori(float(i) / 5.0)) * 228.0, 140.0, 212.0)
static func _try_buy(hud, sid: String) -> void:
	var d: Dictionary = ShopManager.SKINS[sid]
	if sid == ShopManager.get_active(): return
	var owned: bool = ShopManager.is_owned(sid)
	if ShopManager.buy_or_equip(sid):
		AudioManager.play_sfx("gold" if not owned else "btn", 1.1); _buzz(26)
		hud._queue_toast(("تم تجهيز: " if owned else "تم شراء وتجهيز: ") + str(d["name"]), Color(0.55, 1.0, 0.65) if owned else Color.GOLD)
	else:
		AudioManager.play_sfx("btn", 0.7); _buzz(16)
		hud._queue_toast("الرصيد غير كافٍ (%d عملة)" % int(d["price"]), Color(1.0, 0.45, 0.45))
static func handle_shop(hud, pos: Vector2) -> bool:
	var sel_id: String = str(Engine.get_meta("shop_preview", ShopManager.get_active()))
	if not ShopManager.SKINS.has(sel_id): sel_id = ShopManager.get_active()
	for i in ShopManager.SKIN_ORDER.size():
		if _skin_rect(i).has_point(pos):
			var sid: String = str(ShopManager.SKIN_ORDER[i])
			if sid != sel_id:
				Engine.set_meta("shop_preview", sid); AudioManager.play_sfx("btn"); _buzz(12)
			else: _try_buy(hud, sid)
			return true
	if Rect2(96, 520, 308, 50).has_point(pos): _try_buy(hud, sel_id); return true
	if Rect2(490, 598, 300, 52).has_point(pos) or not Rect2(44, 48, 1192, 624).has_point(pos):
		var back: String = str(hud.prev_state)
		hud.state = back; hud.get_tree().paused = (back != "playing"); AudioManager.play_sfx("btn"); _buzz(12)
	return true
static func draw_shop(ctrl: Control, font: Font, vw: float, hud) -> void:
	var ms: int = Time.get_ticks_msec(); var t: float = float(ms) * 0.001
	var cur_id: String = ShopManager.get_active()
	var sel_id: String = str(Engine.get_meta("shop_preview", cur_id))
	if not ShopManager.SKINS.has(sel_id): sel_id = cur_id
	var coins: int = ShopManager.get_coins()
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.88))
	UI.draw_panel(ctrl, Rect2(44, 48, 1192, 624), Color(0.03, 0.12, 0.27, 0.97), Color.GOLD, 18.0, 3.0, true)
	ctrl.draw_string(font, Vector2(74, 98), "متجر السكينات الملكي", HORIZONTAL_ALIGNMENT_LEFT, 540, 27, Color.GOLD)
	UI.draw_panel(ctrl, Rect2(968, 66, 236, 46), Color(0.24, 0.14, 0.03, 0.95), Color.GOLD, 10.0, 2.0, false)
	_coin(ctrl, hud.tex_coin, Rect2(980, 74, 30, 30), ms)
	ctrl.draw_string(font, Vector2(1010, 96), str(coins) + " عملة", HORIZONTAL_ALIGNMENT_CENTER, 182, 18, Color.GOLD)
	var pd: Dictionary = ShopManager.SKINS[sel_id]; var p_rar: String = str(pd.get("rarity", "عادي")); var p_col: Color = UI.rarity_color(p_rar)
	UI.draw_panel(ctrl, Rect2(72, 128, 356, 456), Color(0.04, 0.14, 0.32, 0.96), p_col, 14.0, 2.5, true)
	ctrl.draw_circle(Vector2(250, 250), 92.0 + sin(t * 2.2) * 5.0, Color(p_col.r, p_col.g, p_col.b, 0.14))
	UI.draw_hex_halo(ctrl, Vector2(250, 250), 80.0, Color(p_col.r, p_col.g, p_col.b, 0.65), t)
	_hero(ctrl, hud.tex_hero, Rect2(170, 182.0 + sin(t * 2.6) * 7.0, 160, 130), pd.get("tint", Color.WHITE), ms)
	ctrl.draw_string(font, Vector2(86, 352), str(pd.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 328, 22, Color.WHITE)
	ctrl.draw_string(font, Vector2(86, 376), "[ " + p_rar + " ]", HORIZONTAL_ALIGNMENT_CENTER, 328, 15, p_col)
	ctrl.draw_multiline_string(font, Vector2(92, 396), str(pd.get("bio", "")), HORIZONTAL_ALIGNMENT_CENTER, 316.0, 13, 2, Color(0.84, 0.94, 1.0))
	var spd: float = float(pd.get("spd_mult", 1.0)); var stm: float = float(pd.get("stam_mult", 1.0))
	ctrl.draw_string(font, Vector2(96, 448), "السرعة  +%d%%" % roundi((spd - 1.0) * 100.0), HORIZONTAL_ALIGNMENT_LEFT, 300, 13, Color(0.55, 0.95, 1.0))
	UI.draw_bar(ctrl, Rect2(96, 456, 308, 12), (spd - 0.85) / 0.40, Color(0.25, 0.85, 1.0), Color(0.6, 0.92, 1.0))
	ctrl.draw_string(font, Vector2(96, 488), "الطاقة   +%d%%" % roundi((stm - 1.0) * 100.0), HORIZONTAL_ALIGNMENT_LEFT, 300, 13, Color(0.55, 1.0, 0.72))
	UI.draw_bar(ctrl, Rect2(96, 496, 308, 12), (stm - 0.85) / 0.40, Color(0.30, 0.95, 0.65), Color(0.6, 1.0, 0.8))
	var p_act: bool = (sel_id == cur_id); var p_own: bool = ShopManager.is_owned(sel_id); var p_price: int = int(pd.get("price", 0))
	var b_txt: String = "مجهّز حالياً" if p_act else ("تجهيز السكين" if p_own else ("شراء — %d عملة" % p_price))
	var b_bg: Color = Color(0.14, 0.42, 0.24, 0.96) if p_act else (Color(0.10, 0.40, 0.72, 0.98) if p_own else (Color(0.95, 0.56, 0.06, 0.98) if coins >= p_price else Color(0.28, 0.16, 0.18, 0.95)))
	UI.draw_btn(ctrl, font, Rect2(96, 520, 308, 50), b_txt, b_bg, Color.GOLD if (not p_act and coins >= p_price) or p_act else Color(0.6, 0.7, 0.8), Color.WHITE, 18, 10.0, t if (not p_act and (p_own or coins >= p_price)) else -1.0)
	for i in ShopManager.SKIN_ORDER.size():
		var sid: String = str(ShopManager.SKIN_ORDER[i]); var d: Dictionary = ShopManager.SKINS[sid]
		var rc: Color = UI.rarity_color(str(d.get("rarity", "عادي"))); var cr: Rect2 = _skin_rect(i)
		var is_sel: bool = (sid == sel_id); var is_act: bool = (sid == cur_id); var own: bool = ShopManager.is_owned(sid)
		var dr: Rect2 = Rect2(cr.position.x, cr.position.y - (4.0 if is_sel else 0.0), cr.size.x, cr.size.y)
		UI.draw_panel(ctrl, dr, Color(0.10, 0.24, 0.46, 0.97) if is_sel else Color(0.05, 0.15, 0.30, 0.94), Color.GOLD if is_sel else rc, 10.0, 2.8 if is_sel else 1.6, true)
		ctrl.draw_string(font, Vector2(dr.position.x, dr.position.y + 20), str(d.get("rarity", "")), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x, 12, rc)
		_hero(ctrl, hud.tex_hero, Rect2(dr.position.x + 22, dr.position.y + 34, 96, 78), d.get("tint", Color.WHITE), ms)
		ctrl.draw_string(font, Vector2(dr.position.x + 4, dr.position.y + 138), str(d.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x - 8, 13, Color.GOLD if is_act else Color.WHITE)
		var pr_r := Rect2(dr.position.x + 12, dr.position.y + 160, dr.size.x - 24, 34)
		UI.draw_panel(ctrl, pr_r, Color(0.12, 0.44, 0.24, 0.95) if is_act else (Color(0.10, 0.30, 0.56, 0.95) if own else Color(0.32, 0.20, 0.05, 0.95)), Color.GOLD if is_act or not own else Color(0.45, 0.85, 1.0), 7.0, 1.5, false)
		ctrl.draw_string(font, Vector2(pr_r.position.x, pr_r.position.y + 23), "مجهّز" if is_act else ("مملوك" if own else str(int(d.get("price", 0)))), HORIZONTAL_ALIGNMENT_CENTER, pr_r.size.x, 14, Color.GOLD if not own else Color.WHITE)
	UI.draw_btn(ctrl, font, Rect2(490, 598, 300, 52), "رجوع", Color(0.12, 0.28, 0.52, 0.96), Color.GOLD, Color.WHITE, 21, 12.0)
static func draw_pause(ctrl: Control, font: Font, vw: float, hud) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.78))
	UI.draw_panel(ctrl, Rect2(340, 118, 600, 484), Color(0.04, 0.14, 0.31, 0.97), Color(0.42, 0.86, 1.0), 18.0, 3.0, true)
	ctrl.draw_string(font, Vector2(360, 174), "اللعبة متوقفة", HORIZONTAL_ALIGNMENT_CENTER, 560, 30, Color.GOLD)
	ctrl.draw_string(font, Vector2(360, 206), "المرحلة %d  •  أعلى رقم: %d" % [int(GameManager.current_stage), int(SaveManager.data.get("high_score", 0))], HORIZONTAL_ALIGNMENT_CENTER, 560, 15, Color(0.80, 0.94, 1.0))
	UI.draw_btn(ctrl, font, Rect2(410, 238, 460, 62), "استكمال اللعب", Color(0.96, 0.56, 0.06, 0.98), Color.GOLD, Color.WHITE, 23, 12.0, t)
	UI.draw_btn(ctrl, font, Rect2(410, 316, 460, 60), "إعادة المرحلة", Color(0.10, 0.32, 0.58, 0.96), Color(0.45, 0.85, 1.0), Color.WHITE, 21, 12.0)
	UI.draw_btn(ctrl, font, Rect2(410, 392, 222, 60), "المهمات", Color(0.07, 0.25, 0.48, 0.96), Color(0.42, 0.86, 1.0), Color.WHITE, 20, 12.0)
	UI.draw_btn(ctrl, font, Rect2(648, 392, 222, 60), "المتجر", Color(0.36, 0.22, 0.05, 0.96), Color.GOLD, Color.GOLD, 20, 12.0)
	UI.draw_btn(ctrl, font, Rect2(410, 468, 460, 60), "العودة للوبي", Color(0.42, 0.14, 0.18, 0.96), Color(0.95, 0.45, 0.45), Color.WHITE, 21, 12.0)
static func draw_end(ctrl: Control, font: Font, vw: float, hud) -> void:
	var ms: int = Time.get_ticks_msec(); var t: float = float(ms) * 0.001
	var is_win: bool = (str(hud.state) == "win"); var st: int = clampi(int(GameManager.current_stage), 1, 3)
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.82) if is_win else Color(0.12, 0.02, 0.04, 0.84))
	if is_win: UI.draw_god_rays(ctrl, vw, t)
	UI.draw_panel(ctrl, Rect2(250, 88, 780, 544), Color(0.04, 0.14, 0.31, 0.97) if is_win else Color(0.12, 0.06, 0.10, 0.97), Color.GOLD if is_win else Color(0.98, 0.38, 0.38), 20.0, 3.2, true)
	var title: String = str(hud.end_title) if str(hud.end_title) != "" else ("انتصار أسطوري!" if is_win else "انتهت المحاولة")
	ctrl.draw_string(font, Vector2(270, 152), title, HORIZONTAL_ALIGNMENT_CENTER, 740, 34, Color.GOLD if is_win else Color(1.0, 0.48, 0.48))
	if str(Engine.get_meta("end_anim_state", "")) != str(hud.state):
		Engine.set_meta("end_anim_state", str(hud.state)); Engine.set_meta("end_open_ms", ms)
	var open_ms: int = int(Engine.get_meta("end_open_ms", ms)); var stars: int = clampi(1 + floori(float(hud._count_done(st)) * 0.7), 1, 3) if is_win else 0
	if is_win:
		for i in 3:
			var el: float = float(ms - open_ms - i * 190) / 260.0
			var rad: float = (34.0 if i == 1 else 26.0) * maxf(0.1, 0.0 if el < 0.0 else (1.0 + sin(minf(el, 1.0) * PI) * 0.25))
			UI.draw_star(ctrl, Vector2(548.0 + float(i) * 92.0, 214.0 - (10.0 if i == 1 else 0.0)), rad, Color.GOLD if i < stars else Color(0.18, 0.26, 0.38), Color.WHITE)
	else: ctrl.draw_string(font, Vector2(270, 210), "طوّر سمكتك من المتجر وجرّب مرة تانية!", HORIZONTAL_ALIGNMENT_CENTER, 740, 18, Color(0.95, 0.84, 0.86))
	if bool(Engine.get_meta("end_new_best", false)):
		UI.draw_panel(ctrl, Rect2(490, 258, 300, 36), Color(0.55, 0.36, 0.05, 0.96), Color.GOLD, 9.0, 2.0, false)
		UI.draw_shine(ctrl, Rect2(490, 258, 300, 36), t, 0.9, 0.28)
		ctrl.draw_string(font, Vector2(490, 282), "رقم قياسي جديد!", HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color.GOLD)
	UI.draw_panel(ctrl, Rect2(290, 312, 700, 62), Color(0.02, 0.08, 0.20, 0.88), Color(0.4, 0.72, 0.95), 10.0, 1.5, false)
	ctrl.draw_string(font, Vector2(304, 349), str(hud.end_sub), HORIZONTAL_ALIGNMENT_CENTER, 672, 18, Color.WHITE)
	var labels: Array[String] = ["أعلى رقم", "العملات", "الميداليات"]
	var vals: Array[String] = [str(int(SaveManager.data.get("high_score", 0))), str(ShopManager.get_coins()), str(hud._count_done(0)) + "/10"]
	for i in 3:
		var sr := Rect2(290.0 + float(i) * 240.0, 394.0, 220.0, 92.0)
		UI.draw_panel(ctrl, sr, Color(0.06, 0.17, 0.34, 0.95), Color.GOLD if i == 1 else Color(0.42, 0.84, 1.0), 12.0, 2.0, true)
		ctrl.draw_string(font, Vector2(sr.position.x, sr.position.y + 32), labels[i], HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color(0.78, 0.92, 1.0))
		ctrl.draw_string(font, Vector2(sr.position.x, sr.position.y + 72), vals[i], HORIZONTAL_ALIGNMENT_CENTER, 220, 26, Color.GOLD if i != 2 else Color.WHITE)
	if is_win and st < 3:
		UI.draw_btn(ctrl, font, Rect2(674, 520, 326, 66), "المرحلة التالية", Color(0.96, 0.56, 0.06, 0.98), Color.GOLD, Color.WHITE, 23, 14.0, t)
		UI.draw_btn(ctrl, font, Rect2(466, 520, 194, 66), "إعادة", Color(0.10, 0.32, 0.58, 0.96), Color(0.45, 0.85, 1.0), Color.WHITE, 20, 12.0)
	else:
		UI.draw_btn(ctrl, font, Rect2(674, 520, 326, 66), "العب تاني", Color(0.96, 0.56, 0.06, 0.98), Color.GOLD, Color.WHITE, 24, 14.0, t)
		UI.draw_btn(ctrl, font, Rect2(466, 520, 194, 66), "المتجر", Color(0.36, 0.22, 0.05, 0.96), Color.GOLD, Color.GOLD, 20, 12.0)
	UI.draw_btn(ctrl, font, Rect2(280, 520, 172, 66), "اللوبي", Color(0.14, 0.24, 0.42, 0.96), Color(0.65, 0.82, 1.0), Color.WHITE, 20, 12.0)
static func draw_story(ctrl: Control, font: Font, vw: float, hud) -> void:
	if hud.story_idx >= hud.story_lines.size(): return
	var ms: int = Time.get_ticks_msec(); var t: float = float(ms) * 0.001
	var line: Dictionary = hud.story_lines[hud.story_idx]; var col: Color = line.get("col", Color.GOLD)
	var key: String = "%d_%d" % [int(hud.story_idx), int(bool(hud.story_after_win))]
	if str(Engine.get_meta("story_key", "")) != key: Engine.set_meta("story_key", key); Engine.set_meta("story_t0", ms)
	var full_txt: String = str(line.get("text", ""))
	var shown: int = clampi(int(float(ms - int(Engine.get_meta("story_t0", ms))) * 0.045), 0, full_txt.length())
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.72))
	ctrl.draw_rect(Rect2(0, 0, vw, 78), Color(0.0, 0.02, 0.06, 0.94))
	ctrl.draw_rect(Rect2(0, 648, vw, 72), Color(0.0, 0.02, 0.06, 0.94))
	UI.draw_btn(ctrl, font, Rect2(1078, 18, 166, 44), "تخطي", Color(0.14, 0.24, 0.42, 0.94), Color(0.6, 0.85, 1.0), Color.WHITE, 16, 10.0)
	UI.draw_panel(ctrl, Rect2(140, 382, 1000, 250), Color(0.03, 0.12, 0.28, 0.96), col, 18.0, 3.0, true)
	ctrl.draw_circle(Vector2(246, 486 + sin(t * 2.5) * 4.0), 54.0, col)
	ctrl.draw_circle(Vector2(264, 472 + sin(t * 2.5) * 4.0), 12.0, Color.WHITE)
	ctrl.draw_circle(Vector2(269, 472 + sin(t * 2.5) * 4.0), 6.0, Color.BLACK)
	UI.draw_panel(ctrl, Rect2(328, 356, 260, 44), col, Color.WHITE, 10.0, 2.0, true)
	ctrl.draw_string(font, Vector2(328, 385), str(line.get("speaker", "")), HORIZONTAL_ALIGNMENT_CENTER, 260, 20, Color(0.04, 0.08, 0.16))
	ctrl.draw_multiline_string(font, Vector2(332, 434), full_txt.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, 760.0, 21, 3, Color.WHITE)
	var is_last: bool = (int(hud.story_idx) == hud.story_lines.size() - 1 and not bool(hud.story_after_win))
	UI.draw_btn(ctrl, font, Rect2(796, 560, 314, 56), "ابدأ المعركة!" if is_last else "كمل الحوار", Color(0.96, 0.56, 0.06, 0.98), Color.GOLD, Color.WHITE, 21, 12.0, t)
static func handle_pause(hud, pos: Vector2) -> bool:
	if Rect2(410, 238, 460, 62).has_point(pos):
		hud.state = "playing"; hud.get_tree().paused = false; AudioManager.play_sfx("btn"); _buzz(16)
	elif Rect2(410, 316, 460, 60).has_point(pos):
		hud.state = "playing"; hud.get_tree().paused = false; AudioManager.play_sfx("start"); _buzz(24); hud.restart_game_requested.emit(int(GameManager.current_stage))
	elif Rect2(410, 392, 222, 60).has_point(pos):
		hud._open_missions(int(GameManager.current_stage)); _buzz(14)
	elif Rect2(648, 392, 222, 60).has_point(pos):
		hud.prev_state = "paused"; hud.state = "shop"; hud.get_tree().paused = true; AudioManager.play_sfx("btn"); _buzz(14)
	elif Rect2(410, 468, 460, 60).has_point(pos):
		hud.state = "menu"; hud.get_tree().paused = true; AudioManager.play_sfx("btn"); _buzz(14)
	return true
static func handle_end(hud, pos: Vector2) -> bool:
	var st: int = clampi(int(GameManager.current_stage), 1, 3); var is_win: bool = (str(hud.state) == "win")
	if Rect2(280, 520, 172, 66).has_point(pos):
		Engine.set_meta("end_anim_state", ""); hud.state = "menu"; hud.get_tree().paused = true; AudioManager.play_sfx("btn"); _buzz(14)
	elif Rect2(466, 520, 194, 66).has_point(pos):
		if is_win and st < 3:
			Engine.set_meta("end_anim_state", ""); hud.state = "playing"; hud.get_tree().paused = false; AudioManager.play_sfx("start"); _buzz(24); hud.restart_game_requested.emit(st)
		else:
			hud.prev_state = str(hud.state); hud.state = "shop"; hud.get_tree().paused = true; AudioManager.play_sfx("btn"); _buzz(14)
	elif Rect2(674, 520, 326, 66).has_point(pos):
		var target_st: int = mini(3, st + 1) if (is_win and st < 3) else st
		Engine.set_meta("end_anim_state", ""); hud.selected_stage = target_st; hud.state = "playing"; hud.get_tree().paused = false; AudioManager.play_sfx("start"); _buzz(28); hud.restart_game_requested.emit(target_st)
	return true
static func handle_story(hud, pos: Vector2) -> bool:
	if Rect2(1078, 18, 166, 44).has_point(pos): hud.story_idx = hud.story_lines.size()
	elif Rect2(796, 560, 314, 56).has_point(pos): hud.story_idx += 1; AudioManager.play_sfx("btn"); _buzz(12)
	else: return true
	if int(hud.story_idx) >= hud.story_lines.size():
		if bool(hud.story_after_win): Engine.set_meta("end_anim_state", ""); hud.state = "win"
		else: hud.state = "playing"; hud.get_tree().paused = false; AudioManager.play_sfx("start"); hud.start_game_requested.emit(int(hud.selected_stage))
	return true
static func handle_missions(hud, pos: Vector2) -> bool:
	for i in 3:
		if Rect2(320.0 + float(i) * 220.0, 156.0, 200.0, 44.0).has_point(pos):
			hud.missions_tab = i + 1; AudioManager.play_sfx("btn"); _buzz(12); return true
	if Rect2(490, 574, 300, 54).has_point(pos) or not Rect2(120, 72, 1040, 576).has_point(pos):
		var back: String = str(hud.prev_state); hud.state = back; hud.get_tree().paused = (back != "playing"); AudioManager.play_sfx("btn"); _buzz(12)
	return true
static func draw_missions(ctrl: Control, font: Font, vw: float, hud) -> void:
	var t: float = Time.get_ticks_msec() * 0.001; var total_done: int = int(hud._count_done(0))
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.86))
	UI.draw_panel(ctrl, Rect2(120, 72, 1040, 576), Color(0.03, 0.12, 0.27, 0.97), Color.GOLD, 18.0, 3.0, true)
	ctrl.draw_string(font, Vector2(140, 118), "المهمات والميداليات  (%d / 10)" % total_done, HORIZONTAL_ALIGNMENT_CENTER, 1000, 27, Color.GOLD)
	UI.draw_bar(ctrl, Rect2(340, 130, 600, 14), float(total_done) / 10.0, Color(0.32, 0.88, 1.0), Color.GOLD)
	for i in 3:
		var tr := Rect2(320.0 + float(i) * 220.0, 156.0, 200.0, 44.0); var act: bool = (int(hud.missions_tab) == i + 1)
		UI.draw_btn(ctrl, font, tr, "مرحلة %d  (%d/%d)" % [i + 1, int(hud._count_done(i + 1)), hud._get_stage_missions(i + 1).size()], Color(0.95, 0.58, 0.06, 0.98) if act else Color(0.09, 0.24, 0.46, 0.95), Color.GOLD if act else Color(0.55, 0.80, 1.0), Color.WHITE, 16, 10.0, t if act else -1.0)
	var ms: Array = hud._get_stage_missions(int(hud.missions_tab)); var gap: float = 9.0
	var ch: float = clampf((344.0 - gap * float(maxi(0, ms.size() - 1))) / float(maxi(1, ms.size())), 54.0, 76.0)
	for i in ms.size():
		var mm: Dictionary = ms[i]; var ry: float = 214.0 + float(i) * (ch + gap); var done: bool = bool(mm.get("done", false))
		var prog: int = int(mm.get("progress", 0)); var tgt: int = maxi(1, int(mm.get("target", 1)))
		var ratio: float = 1.0 if done else clampf(float(prog) / float(tgt), 0.0, 1.0)
		UI.draw_panel(ctrl, Rect2(158, ry, 964, ch), Color(0.06, 0.26, 0.19, 0.96) if done else Color(0.05, 0.16, 0.34, 0.95), Color.GOLD if done else Color(0.42, 0.78, 1.0), 11.0, 2.2 if done else 1.6, true)
		ctrl.draw_circle(Vector2(204, ry + ch * 0.5), 21.0, Color(0.14, 0.44, 0.28, 0.9) if done else Color(0.08, 0.26, 0.48, 0.9))
		hud._draw_shape_icon(ctrl, str(mm.get("shape", "")), Vector2(204, ry + ch * 0.5), 14.0, Color.GOLD if done else Color(0.75, 0.94, 1.0))
		ctrl.draw_string(font, Vector2(242, ry + 22), str(mm.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 590, 18, Color(0.55, 1.0, 0.65) if done else Color.WHITE)
		ctrl.draw_string(font, Vector2(242, ry + 38), str(mm.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 590, 12, Color(0.84, 0.93, 1.0))
		UI.draw_bar(ctrl, Rect2(242, ry + ch - 12.0, 590.0, 8.0), ratio, Color(0.35, 0.95, 0.62) if done else Color(0.28, 0.82, 1.0), Color(0.65, 0.90, 1.0))
		var br := Rect2(856, ry + (ch - 42.0) * 0.5, 246.0, 42.0)
		UI.draw_panel(ctrl, br, Color(0.12, 0.46, 0.26, 0.96) if done else Color(0.09, 0.22, 0.42, 0.96), Color.GOLD if done else Color(0.45, 0.84, 1.0), 8.0, 1.6, false)
		ctrl.draw_string(font, Vector2(br.position.x, br.position.y + 27), "مكتملة" if done else ("%d/%d  (+%d عملة)" % [prog, tgt, floori(float(mm.get("reward", 0)) / 5.0)]), HORIZONTAL_ALIGNMENT_CENTER, 246, 15, Color(0.65, 1.0, 0.72) if done else Color.GOLD)
	UI.draw_btn(ctrl, font, Rect2(490, 574, 300, 54), "رجوع", Color(0.12, 0.28, 0.52, 0.96), Color.GOLD, Color.WHITE, 21, 12.0)
static func draw_missions(ctrl: Control, font: Font, vw: float, hud) -> void:
	var t: float = Time.get_ticks_msec() * 0.001; var total_done: int = int(hud._count_done(0))
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.86))
	UI.draw_panel(ctrl, Rect2(120, 72, 1040, 576), Color(0.03, 0.12, 0.27, 0.97), Color.GOLD, 18.0, 3.0, true)
	ctrl.draw_string(font, Vector2(140, 118), "المهمات والميداليات  (%d / 10)" % total_done, HORIZONTAL_ALIGNMENT_CENTER, 1000, 27, Color.GOLD)
	UI.draw_bar(ctrl, Rect2(340, 130, 600, 14), float(total_done) / 10.0, Color(0.32, 0.88, 1.0), Color.GOLD)
	for i in 3:
		var tr := Rect2(320.0 + float(i) * 220.0, 156.0, 200.0, 44.0); var act: bool = (int(hud.missions_tab) == i + 1)
		UI.draw_btn(ctrl, font, tr, "مرحلة %d  (%d/%d)" % [i + 1, int(hud._count_done(i + 1)), hud._get_stage_missions(i + 1).size()], Color(0.95, 0.58, 0.06, 0.98) if act else Color(0.09, 0.24, 0.46, 0.95), Color.GOLD if act else Color(0.55, 0.80, 1.0), Color.WHITE, 16, 10.0, t if act else -1.0)
	var ms: Array = hud._get_stage_missions(int(hud.missions_tab)); var gap: float = 9.0
	var ch: float = clampf((344.0 - gap * float(maxi(0, ms.size() - 1))) / float(maxi(1, ms.size())), 54.0, 76.0)
	for i in ms.size():
		var mm: Dictionary = ms[i]; var ry: float = 214.0 + float(i) * (ch + gap); var done: bool = bool(mm.get("done", false))
		var prog: int = int(mm.get("progress", 0)); var tgt: int = maxi(1, int(mm.get("target", 1)))
		var ratio: float = 1.0 if done else clampf(float(prog) / float(tgt), 0.0, 1.0)
		UI.draw_panel(ctrl, Rect2(158, ry, 964, ch), Color(0.06, 0.26, 0.19, 0.96) if done else Color(0.05, 0.16, 0.34, 0.95), Color.GOLD if done else Color(0.42, 0.78, 1.0), 11.0, 2.2 if done else 1.6, true)
		ctrl.draw_circle(Vector2(204, ry + ch * 0.5), 21.0, Color(0.14, 0.44, 0.28, 0.9) if done else Color(0.08, 0.26, 0.48, 0.9))
		hud._draw_shape_icon(ctrl, str(mm.get("shape", "")), Vector2(204, ry + ch * 0.5), 14.0, Color.GOLD if done else Color(0.75, 0.94, 1.0))
		ctrl.draw_string(font, Vector2(242, ry + 22), str(mm.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 590, 18, Color(0.55, 1.0, 0.65) if done else Color.WHITE)
		ctrl.draw_string(font, Vector2(242, ry + 38), str(mm.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 590, 12, Color(0.84, 0.93, 1.0))
		UI.draw_bar(ctrl, Rect2(242, ry + ch - 12.0, 590.0, 8.0), ratio, Color(0.35, 0.95, 0.62) if done else Color(0.28, 0.82, 1.0), Color(0.65, 0.90, 1.0))
		var br := Rect2(856, ry + (ch - 42.0) * 0.5, 246.0, 42.0)
		UI.draw_panel(ctrl, br, Color(0.12, 0.46, 0.26, 0.96) if done else Color(0.09, 0.22, 0.42, 0.96), Color.GOLD if done else Color(0.45, 0.84, 1.0), 8.0, 1.6, false)
		ctrl.draw_string(font, Vector2(br.position.x, br.position.y + 27), "مكتملة" if done else ("%d/%d  (+%d عملة)" % [prog, tgt, floori(float(mm.get("reward", 0)) / 5.0)]), HORIZONTAL_ALIGNMENT_CENTER, 246, 15, Color(0.65, 1.0, 0.72) if done else Color.GOLD)
	UI.draw_btn(ctrl, font, Rect2(490, 574, 300, 54), "رجوع", Color(0.12, 0.28, 0.52, 0.96), Color.GOLD, Color.WHITE, 21, 12.0)
