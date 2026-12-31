class_name LobbyUI
extends RefCounted

const UI := preload("res://src/ui/UIStyle.gd")
const DAILY_REWARDS: Array[int] = [50, 75, 100, 150, 200, 300, 500]
const STAGE_NAMES: Array[String] = ["الشعاب المرجانية", "الأعماق الزرقاء", "خندق القرش الزعيم"]
const STAGE_DESCS: Array[String] = ["كل الأسماك الأصغر واكبر بسرعة", "تخطَّ القناديل واجمع اللآلئ", "اهزم القرش الزعيم للفوز!"]

static func hit_rects() -> Dictionary:
	var d: Dictionary = {
		"missions": Rect2(24, 212, 232, 60),
		"shop": Rect2(24, 286, 232, 60),
		"daily": Rect2(24, 360, 232, 60),
		"achievements": Rect2(24, 434, 232, 60),
		"sound": Rect2(1100, 16, 74, 44),
		"settings": Rect2(1184, 16, 72, 44),
		"coins": Rect2(902, 16, 186, 44),
		"start": Rect2(886, 574, 370, 88),
		"modal_close": Rect2(490, 558, 300, 56),
		"daily_claim": Rect2(490, 492, 300, 56),
		"set_sound": Rect2(420, 236, 440, 62),
		"set_vib": Rect2(420, 316, 440, 62),
		"set_reset": Rect2(420, 412, 440, 62),
	}
	for i in 3:
		d["stage_%d" % (i + 1)] = Rect2(886 + i * 127, 498, 116, 58)
	return d

static func _hr(r: Dictionary, k: String) -> Rect2:
	return r[k]

static func can_claim_daily() -> bool:
	return str(SaveManager.data.get("daily_last_date", "")) != Time.get_date_string_from_system()

static func can_afford_new_skin() -> bool:
	var coins: int = ShopManager.get_coins()
	for sid in ShopManager.SKIN_ORDER:
		var k: String = str(sid)
		if not ShopManager.is_owned(k):
			var info: Dictionary = ShopManager.SKINS[k]
			if coins >= int(info.get("price", 999999)):
				return true
	return false

static func count_achievements() -> int:
	var done: Dictionary = SaveManager.data.get("achievements", {})
	return done.size()

static func buzz(ms: int = 18) -> void:
	if bool(SaveManager.data.get("vibration_enabled", true)):
		Input.vibrate_handheld(ms)
static func handle_input(hud, pos: Vector2) -> bool:
	var r: Dictionary = hit_rects()
	var st: String = str(hud.state)
	if st == "menu":
		if _hr(r, "sound").has_point(pos):
			SaveManager.data["sound_enabled"] = not bool(SaveManager.data.get("sound_enabled", true))
			SaveManager.save_game()
			AudioManager.apply_sound_setting()
			AudioManager.play_sfx("btn")
			buzz()
			return true
		if _hr(r, "settings").has_point(pos):
			Engine.set_meta("reset_confirm", false)
			hud.prev_state = "menu"
			hud.state = "settings"
			AudioManager.play_sfx("btn")
			buzz()
			return true
		if _hr(r, "missions").has_point(pos):
			SaveManager.data["mission_dot"] = false
			hud._open_missions(hud.selected_stage)
			buzz()
			return true
		if _hr(r, "shop").has_point(pos) or _hr(r, "coins").has_point(pos):
			hud.prev_state = "menu"
			hud.state = "shop"
			hud.get_tree().paused = true
			AudioManager.play_sfx("btn")
			buzz()
			return true
		if _hr(r, "daily").has_point(pos):
			hud.prev_state = "menu"
			hud.state = "daily"
			AudioManager.play_sfx("btn")
			buzz()
			return true
		if _hr(r, "achievements").has_point(pos):
			hud.prev_state = "menu"
			hud.state = "achievements"
			AudioManager.play_sfx("btn")
			buzz()
			return true
		var max_st: int = int(SaveManager.data.get("unlocked_stage", 1))
		for i in 3:
			if _hr(r, "stage_%d" % (i + 1)).has_point(pos) and (i + 1) <= max_st:
				hud.selected_stage = i + 1
				AudioManager.play_sfx("btn")
				buzz(12)
				return true
		if _hr(r, "start").has_point(pos):
			hud.state = "playing"
			hud.get_tree().paused = false
			AudioManager.play_sfx("start")
			buzz(28)
			hud.start_game_requested.emit(hud.selected_stage)
			return true
		return false
	if st in ["daily", "achievements", "settings"]:
		if st == "daily" and can_claim_daily() and _hr(r, "daily_claim").has_point(pos):
			var day_idx: int = int(SaveManager.data.get("daily_day", 0)) % 7
			var rew: int = DAILY_REWARDS[day_idx]
			SaveManager.data["daily_day"] = (day_idx + 1) % 7
			SaveManager.data["daily_last_date"] = Time.get_date_string_from_system()
			ShopManager.add_coins(rew)
			SaveManager.save_game()
			AudioManager.play_sfx("gold", 1.1)
			hud._queue_toast("استلمت مكافأة اليوم: +" + str(rew) + " عملة!", Color.GOLD)
			buzz(35)
			return true
		if st == "settings":
			if _hr(r, "set_sound").has_point(pos):
				SaveManager.data["sound_enabled"] = not bool(SaveManager.data.get("sound_enabled", true))
				SaveManager.save_game()
				AudioManager.apply_sound_setting()
				AudioManager.play_sfx("btn")
				buzz()
				return true
			if _hr(r, "set_vib").has_point(pos):
				SaveManager.data["vibration_enabled"] = not bool(SaveManager.data.get("vibration_enabled", true))
				SaveManager.save_game()
				AudioManager.play_sfx("btn")
				buzz(24)
				return true
			if _hr(r, "set_reset").has_point(pos):
				if bool(Engine.get_meta("reset_confirm", false)):
					var rst := {"high_score": 0, "unlocked_stage": 1, "total_fish_eaten": 0, "total_medals": 0, "coins": 0, "owned_skins": ["classic"], "active_skin": "classic", "achievements": {}, "completed_missions": {}, "daily_day": 0, "daily_last_date": ""}
					for k in rst:
						SaveManager.data[k] = rst[k]
					SaveManager.save_game()
					hud.selected_stage = 1
					Engine.set_meta("reset_confirm", false)
					hud._queue_toast("تم تصفير التقدّم بنجاح", Color(1.0, 0.55, 0.3))
				else:
					Engine.set_meta("reset_confirm", true)
				AudioManager.play_sfx("btn")
				buzz(30)
				return true
		if _hr(r, "modal_close").has_point(pos) or not Rect2(180, 96, 920, 540).has_point(pos):
			Engine.set_meta("reset_confirm", false)
			hud.state = hud.prev_state
			AudioManager.play_sfx("btn")
			buzz(12)
			return true
		return true
	return false
static func draw_lobby(ctrl: Control, font: Font, vw: float, hud) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	var r: Dictionary = hit_rects()
	var sk: Dictionary = ShopManager.get_active_data()
	var sk_name: String = str(sk.get("name", "مرجان الكلاسيك"))
	var sk_rar: String = str(sk.get("rarity", "عادي"))
	var sk_tint: Color = sk.get("tint", Color.WHITE)
	var rar_col: Color = UI.rarity_color(sk_rar)
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.30))
	UI.draw_god_rays(ctrl, vw, t)
	ctrl.draw_rect(Rect2(0, 0, vw, 76), Color(0.02, 0.07, 0.18, 0.84))
	ctrl.draw_rect(Rect2(0, 74, vw, 2.5), Color(1.0, 0.80, 0.18, 0.90))
	ctrl.draw_string(font, Vector2(24, 36), "مغامرة أعماق البحار", HORIZONTAL_ALIGNMENT_LEFT, 480, 25, Color.GOLD)
	ctrl.draw_string(font, Vector2(24, 62), "المجهّز: " + sk_name + "  •  " + sk_rar, HORIZONTAL_ALIGNMENT_LEFT, 520, 14, rar_col)
	UI.draw_panel(ctrl, Rect2(720, 16, 170, 44), Color(0.05, 0.16, 0.34, 0.94), Color(0.35, 0.84, 1.0), 10.0, 2.0, false)
	UI.draw_star(ctrl, Vector2(744, 38), 12.0, Color.GOLD, Color.WHITE)
	ctrl.draw_string(font, Vector2(758, 45), str(hud._count_done(0)) + "/10 ميدالية", HORIZONTAL_ALIGNMENT_CENTER, 124, 15, Color.WHITE)
	var cr: Rect2 = _hr(r, "coins")
	UI.draw_panel(ctrl, cr, Color(0.24, 0.14, 0.03, 0.94), Color.GOLD, 10.0, 2.0, false)
	if hud.tex_coin:
		var cfi: int = (Time.get_ticks_msec() / 110) % 8
		ctrl.draw_texture_rect_region(hud.tex_coin, Rect2(912, 23, 30, 30), Rect2(float(cfi % 4) * 60.0, float(floori(float(cfi) / 4.0)) * 60.0, 60.0, 60.0))
	ctrl.draw_string(font, Vector2(938, 45), str(ShopManager.get_coins()), HORIZONTAL_ALIGNMENT_CENTER, 140, 17, Color.GOLD)
	var snd_on: bool = bool(SaveManager.data.get("sound_enabled", true))
	UI.draw_btn(ctrl, font, _hr(r, "sound"), "صوت" if snd_on else "كتم", Color(0.11, 0.44, 0.24, 0.96) if snd_on else Color(0.56, 0.15, 0.15, 0.96), Color.WHITE, Color.WHITE, 15, 9.0)
	UI.draw_btn(ctrl, font, _hr(r, "settings"), "ضبط", Color(0.12, 0.28, 0.50, 0.96), Color(0.55, 0.85, 1.0), Color.WHITE, 15, 9.0)
	var cx: float = 590.0
	for i in 14:
		var bx: float = cx - 180.0 + fmod(float(i) * 31.0 + t * (18.0 + float(i % 5) * 4.0), 360.0)
		var by: float = 560.0 - fmod(float(i) * 43.0 + t * (34.0 + float(i % 4) * 9.0), 470.0)
		ctrl.draw_circle(Vector2(bx, by), 2.2 + float(i % 4) * 1.4, Color(0.65, 0.92, 1.0, 0.12 + 0.08 * sin(t * 2.1 + float(i))))
	ctrl.draw_circle(Vector2(cx, 358.0), 162.0 + sin(t * 2.0) * 6.0, Color(rar_col.r, rar_col.g, rar_col.b, 0.12))
	UI.draw_hex_halo(ctrl, Vector2(cx, 358.0), 132.0 + sin(t * 1.7) * 4.0, Color(rar_col.r, rar_col.g, rar_col.b, 0.55), t)
	ctrl.draw_circle(Vector2(cx, 358.0), 104.0, Color(rar_col.r, rar_col.g, rar_col.b, 0.10))
	UI.draw_panel(ctrl, Rect2(cx - 135, 488, 270, 24), Color(0.05, 0.18, 0.36, 0.86), rar_col, 10.0, 2.0, true)
	ctrl.draw_rect(Rect2(cx - 90, 517, 180, 4), Color(0.35, 0.88, 1.0, 0.55))
	if hud.tex_hero:
		var fi: int = (Time.get_ticks_msec() / 120) % 8
		var cols: int = 4 if hud.tex_hero.get_width() < hud.tex_hero.get_height() * 4 else 8
		var rows: int = 2 if cols == 4 else 1
		var fw: float = float(hud.tex_hero.get_width()) / float(cols)
		var fh: float = float(hud.tex_hero.get_height()) / float(rows)
		var cy: float = 356.0 + sin(t * 2.2) * 11.0
		ctrl.draw_texture_rect_region(hud.tex_hero, Rect2(cx - 132, cy - 100, 264, 200), Rect2(float(fi % cols) * fw, float(floori(float(fi) / float(cols))) * fh, fw, fh), sk_tint)
	var spd_pct: int = roundi((float(sk.get("spd_mult", 1.0)) - 1.0) * 100.0)
	var stm_pct: int = roundi((float(sk.get("stam_mult", 1.0)) - 1.0) * 100.0)
	UI.draw_panel(ctrl, Rect2(cx - 148, 536, 296, 62), Color(0.03, 0.11, 0.25, 0.90), rar_col, 12.0, 2.0, true)
	ctrl.draw_string(font, Vector2(cx - 140, 562), sk_name + "  [" + sk_rar + "]", HORIZONTAL_ALIGNMENT_CENTER, 280, 17, rar_col)
	ctrl.draw_string(font, Vector2(cx - 140, 586), "سرعة +" + str(spd_pct) + "%   •   طاقة +" + str(stm_pct) + "%", HORIZONTAL_ALIGNMENT_CENTER, 280, 14, Color(0.84, 0.95, 1.0))
	var hs: int = int(SaveManager.data.get("high_score", 0))
	var lvl: int = 1 + floori(float(hs) / 100.0)
	var xp: float = float(hs % 100) / 100.0
	var rank: String = "أسطوري" if lvl >= 20 else ("ذهبي" if lvl >= 15 else ("فضي" if lvl >= 10 else ("برونزي" if lvl >= 5 else "مبتدئ")))
	UI.draw_panel(ctrl, Rect2(24, 92, 266, 94), Color(0.04, 0.13, 0.30, 0.94), Color(0.42, 0.86, 1.0), 12.0, 2.0, true)
	ctrl.draw_rect(Rect2(25, 104, 6, 70), Color.GOLD)
	UI.draw_star(ctrl, Vector2(60, 132), 20.0, Color.GOLD if lvl >= 10 else Color(0.35, 0.85, 1.0), Color.WHITE)
	ctrl.draw_string(font, Vector2(90, 120), "المستوى %d" % lvl, HORIZONTAL_ALIGNMENT_LEFT, 188, 17, Color.WHITE)
	ctrl.draw_string(font, Vector2(90, 142), rank + "  •  أعلى: %d" % hs, HORIZONTAL_ALIGNMENT_LEFT, 188, 13, Color.GOLD)
	UI.draw_bar(ctrl, Rect2(40, 160, 234, 12), xp, Color(0.28, 0.86, 1.0), Color(0.55, 0.9, 1.0))
	UI.draw_btn(ctrl, font, _hr(r, "missions"), "المهمات (%d/10)" % hud._count_done(0), Color(0.07, 0.23, 0.46, 0.95), Color(0.40, 0.86, 1.0), Color.WHITE, 18, 11.0, -1.0, Color(0.30, 0.86, 1.0))
	if bool(SaveManager.data.get("mission_dot", false)):
		UI.draw_red_dot(ctrl, Vector2(_hr(r, "missions").end.x - 6, _hr(r, "missions").position.y + 6), t)
	UI.draw_btn(ctrl, font, _hr(r, "shop"), "المتجر", Color(0.34, 0.20, 0.05, 0.95), Color.GOLD, Color.GOLD, 19, 11.0, t, Color.GOLD)
	if can_afford_new_skin():
		UI.draw_red_dot(ctrl, Vector2(_hr(r, "shop").end.x - 6, _hr(r, "shop").position.y + 6), t)
	UI.draw_btn(ctrl, font, _hr(r, "daily"), "الهدايا اليومية", Color(0.08, 0.34, 0.26, 0.95), Color(0.35, 0.95, 0.72), Color.WHITE, 18, 11.0, -1.0, Color(0.35, 0.95, 0.72))
	if can_claim_daily():
		UI.draw_red_dot(ctrl, Vector2(_hr(r, "daily").end.x - 6, _hr(r, "daily").position.y + 6), t)
	UI.draw_btn(ctrl, font, _hr(r, "achievements"), "الإنجازات (%d/%d)" % [count_achievements(), AchievementManager.LIST.size()], Color(0.24, 0.14, 0.42, 0.95), Color(0.78, 0.55, 1.0), Color.WHITE, 17, 11.0, -1.0, Color(0.78, 0.55, 1.0))
	UI.draw_panel(ctrl, Rect2(24, 514, 232, 48), Color(0.03, 0.10, 0.22, 0.82), Color(0.35, 0.65, 0.90), 10.0, 1.5, false)
	ctrl.draw_string(font, Vector2(24, 544), "أسماك مأكولة: %d" % int(SaveManager.data.get("total_fish_eaten", 0)), HORIZONTAL_ALIGNMENT_CENTER, 232, 15, Color(0.80, 0.94, 1.0))
	var si: int = clampi(int(hud.selected_stage) - 1, 0, 2)
	var s_done: int = hud._count_done(si + 1)
	UI.draw_panel(ctrl, Rect2(886, 386, 370, 96), Color(0.04, 0.14, 0.31, 0.92), Color(0.45, 0.86, 1.0), 12.0, 2.0, true)
	ctrl.draw_string(font, Vector2(904, 418), "مرحلة %d: %s" % [si + 1, STAGE_NAMES[si]], HORIZONTAL_ALIGNMENT_LEFT, 330, 18, Color.GOLD)
	ctrl.draw_string(font, Vector2(904, 443), STAGE_DESCS[si], HORIZONTAL_ALIGNMENT_LEFT, 330, 14, Color(0.85, 0.95, 1.0))
	for star_i in 3:
		UI.draw_star(ctrl, Vector2(920 + star_i * 30, 466), 10.0, Color.GOLD if star_i < s_done else Color(0.18, 0.26, 0.38), Color.WHITE)
	var max_st: int = int(SaveManager.data.get("unlocked_stage", 1))
	for i in 3:
		var sr: Rect2 = _hr(r, "stage_%d" % (i + 1))
		var unl: bool = (i + 1) <= max_st
		var sel: bool = (int(hud.selected_stage) == i + 1)
		var dr: Rect2 = Rect2(sr.position.x, sr.position.y - (5.0 if sel else 0.0), sr.size.x, sr.size.y)
		var bg: Color = Color(0.95, 0.60, 0.06, 0.98) if sel else (Color(0.08, 0.24, 0.48, 0.94) if unl else Color(0.16, 0.18, 0.24, 0.90))
		UI.draw_btn(ctrl, font, dr, ("مرحلة %d" % (i + 1)) if unl else "مقفول", bg, Color.GOLD if sel else Color(0.65, 0.84, 1.0), Color.WHITE, 16, 10.0, t if sel else -1.0)
	var pr: Rect2 = _hr(r, "start")
	var pulse: float = 0.5 + 0.5 * sin(t * 4.2)
	ctrl.draw_rect(Rect2(pr.position.x - 5, pr.position.y - 5, pr.size.x + 10, pr.size.y + 10), Color(1.0, 0.78, 0.12, 0.16 + pulse * 0.20))
	UI.draw_btn(ctrl, font, pr, "ابدأ اللعب", Color(0.98, 0.54, 0.05, 0.98), Color.GOLD, Color.WHITE, 34, 16.0, t)
	ctrl.draw_string(font, Vector2(886, 694), "تلميح: طوّر سمكتك من المتجر لسرعة وطاقة أكبر", HORIZONTAL_ALIGNMENT_CENTER, 370, 13, Color(0.75, 0.90, 1.0, 0.85))
static func draw_modal(ctrl: Control, font: Font, vw: float, st: String) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	var r: Dictionary = hit_rects()
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.04, 0.12, 0.84))
	UI.draw_panel(ctrl, Rect2(180, 96, 920, 540), Color(0.04, 0.14, 0.31, 0.97), Color.GOLD, 18.0, 3.0, true)
	if st == "daily":
		ctrl.draw_string(font, Vector2(200, 146), "الهدايا اليومية (7 أيام)", HORIZONTAL_ALIGNMENT_CENTER, 880, 28, Color.GOLD)
		var ready: bool = can_claim_daily()
		var day_idx: int = int(SaveManager.data.get("daily_day", 0)) % 7
		ctrl.draw_string(font, Vector2(200, 176), "ادخل يومياً لتحصل على عملات إضافية — الجائزة الكبرى اليوم 7!", HORIZONTAL_ALIGNMENT_CENTER, 880, 15, Color(0.80, 0.94, 1.0))
		for i in 7:
			var cr: Rect2 = Rect2(230 + i * 210, 198, 190, 124) if i < 4 else (Rect2(230 + (i - 4) * 210, 342, 190, 124) if i < 6 else Rect2(650, 342, 400, 124))
			var is_done: bool = i < day_idx
			var is_now: bool = (i == day_idx) and ready
			var bg: Color = Color(0.08, 0.32, 0.20, 0.95) if is_done else (Color(0.55, 0.36, 0.05, 0.98) if is_now else Color(0.07, 0.19, 0.38, 0.94))
			var bd: Color = Color(0.35, 0.95, 0.65) if is_done else (Color.GOLD if is_now or i == 6 else Color(0.45, 0.72, 0.95))
			UI.draw_panel(ctrl, cr, bg, bd, 12.0, 2.5 if is_now else 1.8, true)
			if is_now:
				UI.draw_shine(ctrl, cr, t, 0.7, 0.24)
			ctrl.draw_string(font, Vector2(cr.position.x, cr.position.y + 34), "اليوم %d%s" % [i + 1, " ★ الكبرى" if i == 6 else ""], HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 18, Color.GOLD if i == 6 or is_now else Color.WHITE)
			ctrl.draw_string(font, Vector2(cr.position.x, cr.position.y + 74), "+%d" % DAILY_REWARDS[i], HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 26, Color.GOLD)
			ctrl.draw_string(font, Vector2(cr.position.x, cr.position.y + 104), "تم الاستلام" if is_done else ("جاهز الآن!" if is_now else "عملة"), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 14, Color(0.5, 1.0, 0.7) if is_done else Color(0.88, 0.95, 1.0))
		var btn_lbl: String = ("استلم +%d عملة" % DAILY_REWARDS[day_idx]) if ready else "عد غداً لمكافأتك"
		UI.draw_btn(ctrl, font, _hr(r, "daily_claim"), btn_lbl, Color(0.96, 0.56, 0.06, 0.98) if ready else Color(0.20, 0.24, 0.30, 0.95), Color.GOLD if ready else Color(0.5, 0.58, 0.68), Color.WHITE, 21, 12.0, t if ready else -1.0)
	elif st == "achievements":
		var total: int = AchievementManager.LIST.size()
		var done_map: Dictionary = SaveManager.data.get("achievements", {})
		var cnt: int = done_map.size()
		ctrl.draw_string(font, Vector2(200, 142), "الإنجازات  (%d / %d)" % [cnt, total], HORIZONTAL_ALIGNMENT_CENTER, 880, 27, Color.GOLD)
		UI.draw_bar(ctrl, Rect2(310, 162, 660, 18), float(cnt) / float(maxi(1, total)), Color(0.78, 0.48, 1.0), Color.GOLD)
		var idx: int = 0
		for aid in AchievementManager.LIST:
			var info: Dictionary = AchievementManager.LIST[aid]
			var unl: bool = bool(done_map.get(aid, false))
			var cr := Rect2(220 + (idx % 2) * 434, 206 + floori(float(idx) / 2.0) * 88, 406, 76)
			UI.draw_panel(ctrl, cr, Color(0.14, 0.24, 0.42, 0.96) if unl else Color(0.06, 0.14, 0.26, 0.90), Color.GOLD if unl else Color(0.32, 0.46, 0.64), 10.0, 2.0, true)
			UI.draw_star(ctrl, Vector2(cr.position.x + 34, cr.position.y + 38), 16.0, Color.GOLD if unl else Color(0.22, 0.30, 0.42), Color.WHITE)
			ctrl.draw_string(font, Vector2(cr.position.x + 62, cr.position.y + 31), str(info.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 330, 17, Color.GOLD if unl else Color(0.75, 0.84, 0.92))
			ctrl.draw_string(font, Vector2(cr.position.x + 62, cr.position.y + 56), str(info.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 330, 13, Color(0.85, 0.94, 1.0) if unl else Color(0.55, 0.66, 0.78))
			idx += 1
	elif st == "settings":
		ctrl.draw_string(font, Vector2(200, 162), "إعدادات اللعبة", HORIZONTAL_ALIGNMENT_CENTER, 880, 28, Color.GOLD)
		var snd_on: bool = bool(SaveManager.data.get("sound_enabled", true))
		var vib_on: bool = bool(SaveManager.data.get("vibration_enabled", true))
		var conf: bool = bool(Engine.get_meta("reset_confirm", false))
		UI.draw_btn(ctrl, font, _hr(r, "set_sound"), "المؤثرات الصوتية:  " + ("شغّال" if snd_on else "مكتوم"), Color(0.10, 0.40, 0.24, 0.96) if snd_on else Color(0.52, 0.16, 0.16, 0.96), Color.WHITE, Color.WHITE, 21, 12.0)
		UI.draw_btn(ctrl, font, _hr(r, "set_vib"), "الاهتزاز عند اللمس:  " + ("شغّال" if vib_on else "مغلق"), Color(0.10, 0.30, 0.54, 0.96) if vib_on else Color(0.24, 0.26, 0.34, 0.96), Color(0.45, 0.86, 1.0), Color.WHITE, 21, 12.0)
		UI.draw_btn(ctrl, font, _hr(r, "set_reset"), "اضغط تاني لتأكيد التصفير!" if conf else "تصفير التقدّم والعملات", Color(0.82, 0.14, 0.14, 0.98) if conf else Color(0.40, 0.14, 0.16, 0.94), Color.GOLD if conf else Color(0.95, 0.45, 0.45), Color.WHITE, 20, 12.0)
		ctrl.draw_string(font, Vector2(200, 518), "تطوير GeoAMR  •  مغامرة أعماق البحار", HORIZONTAL_ALIGNMENT_CENTER, 880, 16, Color(0.75, 0.90, 1.0))
	UI.draw_btn(ctrl, font, _hr(r, "modal_close"), "رجوع", Color(0.12, 0.28, 0.52, 0.96), Color.GOLD, Color.WHITE, 22, 12.0)
