extends CanvasLayer
signal lobby_action(action: String)

class_name GameHUD

signal start_game_requested(stage_id: int)
signal restart_game_requested(stage_id: int)

var stamina_ratio := 1.0
var state := "menu" # menu, playing, paused, missions, story, win, gameover
var prev_state := "menu"
var selected_stage := 1
var missions_tab := 1
var shop_page := 0
var end_title := ""
var end_sub := ""
var story_lines := []
var story_idx := 0
var story_after_win := false
var toast_queue: Array = []
var toast_text := ""
var toast_col := Color.GOLD
var toast_timer := 0.0
var last_tap_ms := 0
var tex_medals: Texture2D
var tex_gold: Texture2D
var tex_life: Texture2D
var tex_coin: Texture2D
var tex_hero: Texture2D

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://assets/art/medals.png"): tex_medals = load("res://assets/art/medals.png")
	if ResourceLoader.exists("res://assets/art/hud_gold.png"): tex_gold = load("res://assets/art/hud_gold.png")
	if ResourceLoader.exists("res://assets/art/hud_life.png"): tex_life = load("res://assets/art/hud_life.png")
	if ResourceLoader.exists("res://assets/art/gold_coin.png"): tex_coin = load("res://assets/art/gold_coin.png")
	if ResourceLoader.exists("res://assets/art/playbfish.png"): tex_hero = load("res://assets/art/playbfish.png")
	EventBus.stamina_updated.connect(func(r): stamina_ratio = r)
	EventBus.stage_completed.connect(_on_stage_completed)
	EventBus.game_over.connect(_on_game_over)
	EventBus.mission_completed.connect(_on_mission_completed)
	AchievementManager.achievement_unlocked.connect(_on_ach_unlocked)
	var max_st := clampi(int(SaveManager.data.get("unlocked_stage", 1)), 1, 3)
	selected_stage = clampi(int(Engine.get_meta("selected_stage", 1)), 1, max_st)
	if bool(Engine.get_meta("auto_start_run", false)):
		Engine.set_meta("auto_start_run", false)
		state = "playing"
		get_tree().paused = false
	else:
		get_tree().paused = true

func _queue_toast(txt: String, col: Color) -> void:
	if toast_timer <= 0.0:
		toast_text = txt
		toast_col = col
		toast_timer = 3.0
	elif toast_queue.size() < 4:
		toast_queue.append({"txt": txt, "col": col})

func _on_ach_unlocked(_id: String, title: String) -> void:
	_queue_toast("إنجاز جديد: " + title, Color.GOLD)
	AudioManager.play_sfx("gold", 1.08)

func _on_mission_completed(_id: String, title: String, reward: int) -> void:
	_queue_toast("مهمة مكتملة: " + title + " (+" + str(reward) + ")", Color(0.45, 1.0, 0.58))

func _on_stage_completed(st: int, sc: int) -> void:
	story_lines = StoryManager.OUTRO_SCENES.get(st, [])
	story_idx = 0
	story_after_win = true
	state = "story" if story_lines.size() > 0 else "win"
	var next_st := mini(3, st + 1)
	selected_stage = next_st
	if next_st > int(SaveManager.data.get("unlocked_stage", 1)):
		SaveManager.data["unlocked_stage"] = next_st
		SaveManager.save_game()
	end_title = "مبروك يا بطل! خلصت المرحلة " + str(st) + "!"
	end_sub = "النقاط: " + str(sc) + "  |  أعلى رقم: " + str(SaveManager.data["high_score"])
	get_tree().paused = true

func _on_game_over(sc: int) -> void:
	state = "gameover"
	end_title = "حظ أوفر يا صياد!"
	end_sub = "نقاطك: " + str(sc) + "  |  أعلى رقم: " + str(SaveManager.data["high_score"])
	get_tree().paused = true

func _get_stage_missions(st: int) -> Array:
	var out := []
	var done_map: Dictionary = SaveManager.data.get("completed_missions", {})
	var live := (state != "menu" and st == GameManager.current_stage)
	for mid in MissionManager.MISSIONS.keys():
		var m: Dictionary = MissionManager.MISSIONS[mid]
		if int(m["stage"]) != st: continue
		var sid := String(mid)
		var done := bool(done_map.get(sid, false))
		var tgt := int(m["target"])
		var prog := tgt if done else (int(MissionManager.progress_map.get(sid, 0)) if live else 0)
		out.append({"id": sid, "title": String(m["title"]), "desc": String(m["desc"]), "shape": String(m["shape"]), "medal": int(m["medal"]), "reward": int(m["reward"]), "progress": prog, "target": tgt, "done": done})
	return out

func _count_done(st: int = 0) -> int:
	var done_map: Dictionary = SaveManager.data.get("completed_missions", {})
	if st == 0: return done_map.size()
	var c := 0
	for mid in MissionManager.MISSIONS.keys():
		if int(MissionManager.MISSIONS[mid]["stage"]) == st and bool(done_map.get(mid, false)): c += 1
	return c

func _open_missions(tab_stage: int) -> void:
	prev_state = state
	missions_tab = clampi(tab_stage, 1, 3)
	state = "missions"
	get_tree().paused = true
	AudioManager.play_sfx("btn")

func _input(event: InputEvent) -> void:
	if not ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)): return
	var now := Time.get_ticks_msec()
	if now - last_tap_ms < 160: return
	last_tap_ms = now
	var pos: Vector2 = event.position
	var vw := maxf(1280.0, get_viewport().get_visible_rect().size.x)
	if state == "playing":
		if Rect2(vw - 62, 12, 50, 44).has_point(pos):
			state = "paused"
			get_tree().paused = true
			AudioManager.play_sfx("btn")
		elif Rect2(vw - 146, 12, 76, 44).has_point(pos) or Rect2(14, 76, 268, 94).has_point(pos):
			_open_missions(GameManager.current_stage)
		return
	if state == "shop":
		for p_i in 2:
			if Rect2(410 + p_i * 280, 152, 180, 36).has_point(pos):
				shop_page = p_i
				AudioManager.play_sfx("btn")
				return
		for i in 5:
			var idx := shop_page * 5 + i
			if idx >= ShopManager.SKIN_ORDER.size(): break
			if Rect2(98 + i * 216, 206, 208, 294).has_point(pos):
				var sid: String = ShopManager.SKIN_ORDER[idx]
				var d: Dictionary = ShopManager.SKINS[sid]
				if sid == ShopManager.get_active(): return
				var was_owned := ShopManager.is_owned(sid)
				if ShopManager.buy_or_equip(sid):
					AudioManager.play_sfx("btn")
					_queue_toast(("تم تجهيز: " if was_owned else "تم شراء وتجهيز: ") + String(d["name"]), Color(0.55, 1.0, 0.65) if was_owned else Color.GOLD)
				else:
					_queue_toast("الرصيد غير كافٍ (" + str(d["price"]) + " عملة)", Color(1.0, 0.45, 0.45))
				return
		if Rect2(490, 536, 300, 54).has_point(pos) or not Rect2(70, 96, 1140, 520).has_point(pos):
			state = prev_state
			get_tree().paused = (state != "playing")
			AudioManager.play_sfx("btn")
		return
	if state == "missions":
		for i in 3:
			if Rect2(386 + i * 176, 166, 156, 38).has_point(pos):
				missions_tab = i + 1
				AudioManager.play_sfx("btn")
				return
		if Rect2(490, 536, 300, 56).has_point(pos) or not Rect2(190, 105, 900, 510).has_point(pos):
			state = prev_state
			get_tree().paused = (state != "playing")
			AudioManager.play_sfx("btn")
		return
	if state == "story":
		if Rect2(470, 480, 340, 68).has_point(pos):
			AudioManager.play_sfx("btn")
			story_idx += 1
			if story_idx >= story_lines.size():
				if story_after_win:
					state = "win"
				else:
					state = "playing"
					get_tree().paused = false
					AudioManager.play_sfx("start")
					start_game_requested.emit(selected_stage)
		return
	if state == "menu":
		if _hit["sound"].has_point(pos):
			SaveManager.data["sound_enabled"] = not bool(SaveManager.data.get("sound_enabled", true))
			SaveManager.save_game()
			AudioManager.apply_sound_setting()
			AudioManager.play_sfx("btn")
			return
		if _hit["missions"].has_point(pos):
			_open_missions(selected_stage)
			return
		if _hit["shop"].has_point(pos):
			prev_state = "menu"
			state = "shop"
			get_tree().paused = true
			AudioManager.play_sfx("btn")
			return
		var max_st := int(SaveManager.data.get("unlocked_stage", 1))
		for i in 3:
			if _hit["stage_%d" % (i + 1)].has_point(pos) and (i + 1) <= max_st:
				selected_stage = i + 1
				AudioManager.play_sfx("btn")
				return
		if _hit["start"].has_point(pos):
			state = "playing"
			get_tree().paused = false
			AudioManager.play_sfx("start")
			start_game_requested.emit(selected_stage)
		return
	if state in ["paused", "win", "gameover"]:
		if Rect2(440, 378, 198, 48).has_point(pos):
			_open_missions(selected_stage if state == "menu" else GameManager.current_stage)
			return
		if Rect2(648, 378, 192, 48).has_point(pos):
			prev_state = state
			state = "shop"
			get_tree().paused = true
			AudioManager.play_sfx("btn")
			return
		if state in ["paused", "win", "gameover"] and Rect2(330, 534, 290, 44).has_point(pos):
			AudioManager.play_sfx("btn")
			state = "menu"
			get_tree().paused = true
			return
		if state in ["paused", "win", "gameover"] and Rect2(660, 534, 290, 44).has_point(pos):
			AudioManager.play_sfx("start")
			get_tree().paused = false
			state = "playing"
			restart_game_requested.emit(GameManager.current_stage)
			return
		if Rect2(440, 448, 400, 74).has_point(pos):
			AudioManager.play_sfx("btn")
			if state == "paused":
				state = "playing"
				get_tree().paused = false
			elif state == "menu":
				state = "playing"
				get_tree().paused = false
				AudioManager.play_sfx("start")
				start_game_requested.emit(selected_stage)
			else:
				var target_st := mini(3, GameManager.current_stage + 1) if state == "win" else GameManager.current_stage
				get_tree().paused = false
				state = "playing"
				AudioManager.play_sfx("start")
				restart_game_requested.emit(target_st)

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and not toast_queue.is_empty():
			var nxt: Dictionary = toast_queue.pop_front()
			toast_text = String(nxt["txt"])
			toast_col = nxt["col"]
			toast_timer = 3.0
	var ctrl := get_child(0) as Control
	if ctrl: ctrl.queue_redraw()

func _draw_ui(ctrl: Control) -> void:
	var font := ThemeDB.fallback_font
	var vw := maxf(1280.0, ctrl.get_viewport_rect().size.x)
	ctrl.draw_rect(Rect2(0, 0, vw, 68), Color(0.02, 0.12, 0.28, 0.88))
	ctrl.draw_line(Vector2(0, 68), Vector2(vw, 68), Color(0.95, 0.78, 0.2), 3.0)
	if tex_coin:
		var fi := (Time.get_ticks_msec() / 110) % 8
		ctrl.draw_texture_rect_region(tex_coin, Rect2(14, 14, 34, 34), Rect2((fi % 4) * 60, floori(fi / 4.0) * 60, 60, 60))
	elif tex_gold:
		ctrl.draw_texture_rect(tex_gold, Rect2(14, 16, 48, 22), false)
	ctrl.draw_string(font, Vector2(54, 35), "النقاط: " + str(GameManager.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	ctrl.draw_string(font, Vector2(54, 57), "أعلى: " + str(SaveManager.data["high_score"]) + "  |  ميداليات: " + str(_count_done(0)) + "/9", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.92, 1.0))
	var bx := vw * 0.5 - 200.0
	ctrl.draw_rect(Rect2(bx, 12, 400, 24), Color(0.05, 0.08, 0.16), true)
	ctrl.draw_rect(Rect2(bx + 3, 15, 394 * (GameManager.growth / 100.0), 18), Color(0.25, 0.92, 0.38), true)
	ctrl.draw_rect(Rect2(bx, 12, 400, 24), Color(1.0, 0.84, 0.2), false, 2.0)
	ctrl.draw_string(font, Vector2(bx, 30), "المرحلة " + str(GameManager.player_tier) + " / 3", HORIZONTAL_ALIGNMENT_CENTER, 400, 16, Color.WHITE)
	ctrl.draw_rect(Rect2(bx + 50, 42, 300, 12), Color(0.05, 0.08, 0.16), true)
	ctrl.draw_rect(Rect2(bx + 52, 44, 296 * stamina_ratio, 8), Color(0.2, 0.85, 1.0), true)
	var lx := vw - 312.0
	if tex_life:
		for i in max(0, GameManager.lives):
			ctrl.draw_texture_rect(tex_life, Rect2(lx + i * 38, 12, 34, 22), false)
	else:
		var hearts := ""
		for i in max(0, GameManager.lives): hearts += "♥ "
		ctrl.draw_string(font, Vector2(lx, 34), hearts, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.28, 0.35))
	var c_txt := "هجوم كاسح! x2" if GameManager.is_frenzy else ("تتابع: " + str(GameManager.combo))
	ctrl.draw_string(font, Vector2(lx, 57), c_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.GOLD if GameManager.is_frenzy else Color(0.8, 0.95, 1.0))
	var mb := Rect2(vw - 146, 12, 76, 44)
	ctrl.draw_rect(mb, Color(0.16, 0.36, 0.56))
	ctrl.draw_rect(mb, Color.GOLD, false, 2.0)
	ctrl.draw_string(font, Vector2(mb.position.x, 31), "مهمات", HORIZONTAL_ALIGNMENT_CENTER, 76, 15, Color.GOLD)
	ctrl.draw_string(font, Vector2(mb.position.x, 49), str(_count_done(GameManager.current_stage)) + "/" + str(4 if GameManager.current_stage == 1 else 3), HORIZONTAL_ALIGNMENT_CENTER, 76, 13, Color.WHITE)
	var pb := Rect2(vw - 62, 12, 50, 44)
	ctrl.draw_rect(pb, Color(0.1, 0.25, 0.48))
	ctrl.draw_rect(pb, Color.GOLD, false, 2.0)
	ctrl.draw_string(font, Vector2(pb.position.x, 41), "II", HORIZONTAL_ALIGNMENT_CENTER, 50, 22, Color.WHITE)
	if false:
		var ms := _get_stage_missions(GameManager.current_stage)
		ctrl.draw_rect(Rect2(14, 76, 268, 94), Color(0.02, 0.11, 0.24, 0.72))
		ctrl.draw_rect(Rect2(14, 76, 268, 94), Color(0.95, 0.78, 0.2, 0.65), false, 1.5)
		for i in mini(3, ms.size()):
			var m: Dictionary = ms[i]
			var ry := 82.0 + i * 28.0
			var done := bool(m["done"])
			var ratio := 1.0 if done else clampf(float(m["progress"]) / maxf(1.0, float(m["target"])), 0.0, 1.0)
			ctrl.draw_rect(Rect2(19, ry, 258 * ratio, 23), Color(0.16, 0.54, 0.34, 0.55) if done else Color(0.14, 0.46, 0.76, 0.48))
			_draw_shape_icon(ctrl, String(m["shape"]), Vector2(33, ry + 11.5), 8.0, Color.GOLD if done else Color(0.75, 0.94, 1.0))
			ctrl.draw_string(font, Vector2(47, ry + 17), String(m["title"]), HORIZONTAL_ALIGNMENT_LEFT, 166, 13, Color(0.55, 1.0, 0.65) if done else Color.WHITE)
			ctrl.draw_string(font, Vector2(215, ry + 17), "✓" if done else (str(m["progress"]) + "/" + str(m["target"])), HORIZONTAL_ALIGNMENT_RIGHT, 56, 13, Color.GOLD if done else Color(0.85, 0.95, 1.0))
	_draw_overlays(ctrl, font, vw)
	if toast_timer > 0.0:
		var ty := 24.0 if state in ["shop", "missions"] else 80.0
		ctrl.draw_rect(Rect2(vw * 0.5 - 230, ty, 460, 44), Color(0.08, 0.28, 0.16, 0.95))
		ctrl.draw_rect(Rect2(vw * 0.5 - 230, ty, 460, 44), toast_col, false, 2.5)
		ctrl.draw_string(font, Vector2(vw * 0.5 - 220, ty + 29.0), toast_text, HORIZONTAL_ALIGNMENT_CENTER, 440, 19, toast_col)

func _draw_overlays(ctrl: Control, font: Font, vw: float) -> void:
	if state == "shop":
		_draw_shop_modal(ctrl, font, vw)
		return
	if state == "missions":
		_draw_missions_modal(ctrl, font, vw)
		return
	if state == "story" and story_idx < story_lines.size():
		var line: Dictionary = story_lines[story_idx]
		ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.84))
		ctrl.draw_rect(Rect2(240, 210, 800, 355), Color(0.04, 0.16, 0.36, 0.96))
		ctrl.draw_rect(Rect2(240, 210, 800, 355), line["col"], false, 4.0)
		ctrl.draw_circle(Vector2(335, 315), 48.0, line["col"])
		ctrl.draw_circle(Vector2(352, 302), 11.0, Color.WHITE)
		ctrl.draw_circle(Vector2(356, 302), 5.5, Color.BLACK)
		ctrl.draw_string(font, Vector2(415, 275), line["speaker"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, line["col"])
		ctrl.draw_string(font, Vector2(415, 330), line["text"], HORIZONTAL_ALIGNMENT_LEFT, 590, 21, Color.WHITE)
		var s_btn := "ابدأ المعركة!" if (story_idx == story_lines.size() - 1 and not story_after_win) else "كمل الحوار ◀"
		ctrl.draw_rect(Rect2(470, 480, 340, 68), Color(0.95, 0.55, 0.1))
		ctrl.draw_rect(Rect2(470, 480, 340, 68), Color.GOLD, false, 3.0)
		ctrl.draw_string(font, Vector2(470, 523), s_btn, HORIZONTAL_ALIGNMENT_CENTER, 340, 25, Color.WHITE)
		return

	if state == "menu":
		_draw_lobby_menu(ctrl, font, vw)
		return
	if state != "playing":
		ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.84))
		ctrl.draw_rect(Rect2(290, 128, 700, 470), Color(0.04, 0.16, 0.34, 0.97))
		ctrl.draw_rect(Rect2(290, 128, 700, 470), Color(1.0, 0.82, 0.2), false, 3.5)
		var title := "مغامرة أعماق البحار" if state == "menu" else ("اللعبة متوقفة" if state == "paused" else end_title)
		var sub := "أعلى رقم: " + str(SaveManager.data["high_score"]) + "  |  ميداليات: " + str(_count_done(0)) + "/10  |  عملات: " + str(ShopManager.get_coins()) if state == "menu" else ("مؤقت متوقف — اختار متابعة أو إعادة" if state == "paused" else end_sub)
		var btn := "ابدأ اللعب" if state == "menu" else ("استكمال" if state == "paused" else "العب تاني")
		if state == "menu" and tex_hero:
			var fi := (Time.get_ticks_msec() / 120) % 8
			var sk: Dictionary = ShopManager.get_active_data()
			var hy := 134.0 + sin(Time.get_ticks_msec() * 0.004) * 5.0
			ctrl.draw_texture_rect_region(tex_hero, Rect2(vw * 0.5 - 42, hy, 84, 84), Rect2((fi % 4) * 140, floori(fi / 4.0) * 140, 140, 140), sk["tint"])
		var ty := 246.0 if state == "menu" else 212.0
		ctrl.draw_string(font, Vector2(310, ty), title, HORIZONTAL_ALIGNMENT_CENTER, 660, 32, Color.GOLD)
		ctrl.draw_string(font, Vector2(310, ty + 42), sub, HORIZONTAL_ALIGNMENT_CENTER, 660, 17, Color(0.85, 0.95, 1.0))
		if state == "menu":
			var snd_on := bool(SaveManager.data.get("sound_enabled", true))
			ctrl.draw_rect(Rect2(900, 148, 68, 42), Color(0.15, 0.45, 0.25) if snd_on else Color(0.55, 0.18, 0.18))
			ctrl.draw_rect(Rect2(900, 148, 68, 42), Color.WHITE, false, 1.5)
			ctrl.draw_string(font, Vector2(900, 175), "صوت" if snd_on else "كتم", HORIZONTAL_ALIGNMENT_CENTER, 68, 15, Color.WHITE)
			var max_st := int(SaveManager.data.get("unlocked_stage", 1))
			for i in 3:
				var r := Rect2(378 + i * 182, 315, 160, 44)
				var unlocked := (i + 1) <= max_st
				var col := Color(0.95, 0.65, 0.1) if selected_stage == (i + 1) else (Color(0.1, 0.32, 0.58) if unlocked else Color(0.2, 0.2, 0.25))
				ctrl.draw_rect(r, col)
				ctrl.draw_rect(r, Color.GOLD if selected_stage == (i + 1) else Color.WHITE, false, 2.0)
				ctrl.draw_string(font, Vector2(r.position.x, r.position.y + 29), ("مرحلة " + str(i + 1)) if unlocked else "مقفول", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color.WHITE)
		else:
			ctrl.draw_string(font, Vector2(310, 326), "ميداليات المرحلة: " + str(_count_done(GameManager.current_stage)) + "/" + str(4 if GameManager.current_stage == 1 else 3) + "  |  الإجمالي: " + str(_count_done(0)) + "/10  |  عملات: " + str(ShopManager.get_coins()), HORIZONTAL_ALIGNMENT_CENTER, 660, 16, Color(0.75, 0.94, 1.0))
		var mr := Rect2(440, 378, 198, 48)
		ctrl.draw_rect(mr, Color(0.12, 0.34, 0.58))
		ctrl.draw_rect(mr, Color.GOLD, false, 2.0)
		ctrl.draw_string(font, Vector2(mr.position.x, mr.position.y + 31), "المهمات (" + str(_count_done(0)) + "/10)", HORIZONTAL_ALIGNMENT_CENTER, 198, 18, Color.GOLD)
		var sr := Rect2(648, 378, 192, 48)
		ctrl.draw_rect(sr, Color(0.52, 0.32, 0.12))
		ctrl.draw_rect(sr, Color.GOLD, false, 2.0)
		ctrl.draw_string(font, Vector2(sr.position.x, sr.position.y + 31), "المتجر (" + str(ShopManager.get_coins()) + ")", HORIZONTAL_ALIGNMENT_CENTER, 192, 18, Color.GOLD)
		var pr := Rect2(440, 448, 400, 74)
		ctrl.draw_rect(pr, Color(0.95, 0.55, 0.1))
		ctrl.draw_rect(pr, Color.GOLD, false, 3.0)
		ctrl.draw_string(font, Vector2(pr.position.x, pr.position.y + 47), btn, HORIZONTAL_ALIGNMENT_CENTER, 400, 28, Color.WHITE)
		if state in ["paused", "win", "gameover"]:
			var hb := Rect2(330, 534, 290, 44)
			ctrl.draw_rect(hb, Color(0.12, 0.26, 0.48))
			ctrl.draw_rect(hb, Color.WHITE, false, 1.5)
			ctrl.draw_string(font, Vector2(hb.position.x, hb.position.y + 28), "القائمة الرئيسية", HORIZONTAL_ALIGNMENT_CENTER, 290, 17, Color.WHITE)
			var rb := Rect2(660, 534, 290, 44)
			ctrl.draw_rect(rb, Color(0.45, 0.22, 0.18))
			ctrl.draw_rect(rb, Color.GOLD, false, 1.5)
			ctrl.draw_string(font, Vector2(rb.position.x, rb.position.y + 28), "إعادة المرحلة", HORIZONTAL_ALIGNMENT_CENTER, 290, 17, Color.WHITE)

func _draw_shop_modal(ctrl: Control, font: Font, vw: float) -> void:
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.86))
	ctrl.draw_rect(Rect2(70, 96, 1140, 520), Color(0.04, 0.15, 0.33, 0.97))
	ctrl.draw_rect(Rect2(70, 96, 1140, 520), Color.GOLD, false, 3.5)
	ctrl.draw_string(font, Vector2(90, 136), "متجر الأسماك (10 بطاقات)  |  رصيدك: " + str(ShopManager.get_coins()) + " عملة", HORIZONTAL_ALIGNMENT_CENTER, 1100, 25, Color.GOLD)
	for p_i in 2:
		var tr := Rect2(410 + p_i * 280, 152, 180, 36)
		var act := (shop_page == p_i)
		ctrl.draw_rect(tr, Color(0.95, 0.62, 0.1) if act else Color(0.1, 0.28, 0.5))
		ctrl.draw_rect(tr, Color.GOLD if act else Color(0.65, 0.82, 0.95), false, 2.0)
		ctrl.draw_string(font, Vector2(tr.position.x, tr.position.y + 24), "صفحة 1 (1-5)" if p_i == 0 else "صفحة 2 (6-10)", HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color.WHITE)
	var active := ShopManager.get_active()
	for i in 5:
		var idx := shop_page * 5 + i
		if idx >= ShopManager.SKIN_ORDER.size(): break
		var sid: String = ShopManager.SKIN_ORDER[idx]
		var d: Dictionary = ShopManager.SKINS[sid]
		var owned := ShopManager.is_owned(sid)
		var is_act := (active == sid)
		var cr := Rect2(98 + i * 216, 206, 208, 294)
		ctrl.draw_rect(cr, Color(0.06, 0.28, 0.22, 0.96) if is_act else Color(0.06, 0.2, 0.42, 0.95))
		ctrl.draw_rect(cr, Color.GOLD if is_act else (Color(0.42, 1.0, 0.6) if owned else Color(0.5, 0.78, 1.0)), false, 2.5)
		var rar := String(d["rarity"])
		var rcol := Color(1.0, 0.82, 0.2) if rar == "أسطوري" else (Color(0.75, 0.55, 1.0) if rar == "ممتاز" else (Color(0.4, 0.9, 1.0) if rar == "نادر" else Color(0.8, 0.85, 0.9)))
		ctrl.draw_string(font, Vector2(cr.position.x + 8, cr.position.y + 22), rar, HORIZONTAL_ALIGNMENT_CENTER, 192, 13, rcol)
		# ---- FF-style: player card (level/rank) ----
	var hs := int(SaveManager.data.get("high_score", 0))
	var lvl := 1 + hs / 100
	var xp_in := hs % 100
	var xp_pct := float(xp_in) / 100.0
	var rank_name := "مبتدئ"
	if lvl >= 20:
		rank_name = "أسطوري"
	elif lvl >= 15:
		rank_name = "ذهبي"
	elif lvl >= 10:
		rank_name = "فضي"
	elif lvl >= 5:
		rank_name = "برونزي"
	var pc := Rect2(36, 96, 260, 66)
	ctrl.draw_rect(pc, Color(0.06, 0.16, 0.34, 0.95))
	ctrl.draw_rect(Rect2(pc.position.x, pc.position.y, 6, pc.size.y), Color.GOLD)
	ctrl.draw_rect(pc, Color(0.45, 0.85, 1.0), false, 2.0)
	ctrl.draw_string(font, Vector2(pc.position.x + 18, pc.position.y + 24), "المستوى %d" % lvl, HORIZONTAL_ALIGNMENT_LEFT, 200, 16, Color.WHITE)
	ctrl.draw_string(font, Vector2(pc.position.x + 18, pc.position.y + 44), rank_name, HORIZONTAL_ALIGNMENT_LEFT, 200, 14, Color.GOLD)
	ctrl.draw_rect(Rect2(pc.position.x + 18, pc.position.y + 50, 224, 8), Color(0.02, 0.08, 0.16, 0.92))
	ctrl.draw_rect(Rect2(pc.position.x + 18, pc.position.y + 50, 224 * xp_pct, 8), Color(0.35, 0.85, 1.0))
	ctrl.draw_rect(Rect2(pc.position.x + 18, pc.position.y + 50, 224, 8), Color(0.5, 0.85, 1.0), false, 1.2)

	# ---- FF-style: bubbles behind hero ----
	for i in 10:
		var bx := cx - 140.0 + fmod(float(i) * 27.0 + t * (22.0 + i * 3.0), 280.0)
		var by := 560.0 - fmod(float(i) * 41.0 + t * (45.0 + i * 5.0), 460.0)
		var br := 2.5 + float(i % 4) * 1.4
		var alpha := 0.14 + 0.08 * sin(t * 2.0 + float(i))
		ctrl.draw_circle(Vector2(bx, by), br, Color(0.6, 0.9, 1.0, alpha))
	# ---- FF-style: red dot on missions if flag set ----
	if bool(SaveManager.data.get("mission_dot", false)):
		var mp: Vector2 = _hit["missions"].position
		ctrl.draw_circle(Vector2(mp.x + 200, mp.y + 8), 11, Color(0.98, 0.2, 0.2))
		ctrl.draw_circle(Vector2(mp.x + 200, mp.y + 8), 6, Color.WHITE)

	if tex_hero:
			var fi := (Time.get_ticks_msec() / 130) % 8
			ctrl.draw_texture_rect_region(tex_hero, Rect2(cr.position.x + 54, cr.position.y + 28, 100, 100), Rect2((fi % 4) * 140, floori(fi / 4.0) * 140, 140, 140), d["tint"])
		ctrl.draw_string(font, Vector2(cr.position.x + 6, cr.position.y + 148), String(d["name"]), HORIZONTAL_ALIGNMENT_CENTER, 196, 17, Color.GOLD if is_act else Color.WHITE)
		ctrl.draw_string(font, Vector2(cr.position.x + 10, cr.position.y + 174), String(d["bio"]), HORIZONTAL_ALIGNMENT_CENTER, 188, 12, Color(0.82, 0.92, 1.0))
		ctrl.draw_string(font, Vector2(cr.position.x + 6, cr.position.y + 226), "مُفعّل ✓" if is_act else ("مملوك" if owned else (str(d["price"]) + " عملة")), HORIZONTAL_ALIGNMENT_CENTER, 196, 15, Color(0.55, 1.0, 0.65) if owned else Color.GOLD)
		var br := Rect2(cr.position.x + 8, 444, 192, 42)
		var bcol := Color(0.18, 0.52, 0.34) if is_act else (Color(0.14, 0.44, 0.72) if owned else (Color(0.92, 0.56, 0.1) if ShopManager.get_coins() >= int(d["price"]) else Color(0.28, 0.3, 0.36)))
		ctrl.draw_rect(br, bcol)
		ctrl.draw_rect(br, Color.GOLD if is_act else Color.WHITE, false, 1.5)
		ctrl.draw_string(font, Vector2(br.position.x, br.position.y + 27), "مُجهّز" if is_act else ("تجهيز" if owned else "شراء"), HORIZONTAL_ALIGNMENT_CENTER, 192, 17, Color.WHITE)
	var cb := Rect2(490, 536, 300, 54)
	ctrl.draw_rect(cb, Color(0.95, 0.55, 0.1))
	ctrl.draw_rect(cb, Color.GOLD, false, 3.0)
	ctrl.draw_string(font, Vector2(cb.position.x, cb.position.y + 36), "رجوع", HORIZONTAL_ALIGNMENT_CENTER, 300, 24, Color.WHITE)

func _draw_shape_icon(ctrl: Control, shape: String, c: Vector2, r: float, col: Color) -> void:
	match shape:
		"bolt": ctrl.draw_colored_polygon(PackedVector2Array([c+Vector2(r*0.15,-r),c+Vector2(-r*0.65,r*0.1),c+Vector2(r*0.05,r*0.1),c+Vector2(-r*0.15,r),c+Vector2(r*0.65,-r*0.1),c+Vector2(-r*0.05,-r*0.1)]), col)
		"clock":
			ctrl.draw_arc(c, r*0.9, 0.0, TAU, 16, col, 2.0)
			ctrl.draw_line(c, c+Vector2(0,-r*0.55), col, 2.0)
			ctrl.draw_line(c, c+Vector2(r*0.42,0), col, 2.0)
		"diamond": ctrl.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*0.85,0),c+Vector2(0,r),c+Vector2(-r*0.85,0)]), col)
		"target":
			ctrl.draw_arc(c, r*0.9, 0.0, TAU, 16, col, 2.0)
			ctrl.draw_arc(c, r*0.45, 0.0, TAU, 12, col, 1.5)
			ctrl.draw_circle(c, r*0.2, col)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI*0.5+float(i)*(PI/5.0)
				pts.append(c+Vector2(cos(a),sin(a))*(r if i%2==0 else r*0.45))
			ctrl.draw_colored_polygon(pts, col)
		"shield": ctrl.draw_colored_polygon(PackedVector2Array([c+Vector2(0,-r),c+Vector2(r*0.82,-r*0.45),c+Vector2(r*0.65,r*0.35),c+Vector2(0,r),c+Vector2(-r*0.65,r*0.35),c+Vector2(-r*0.82,-r*0.45)]), col)
		"crown": ctrl.draw_colored_polygon(PackedVector2Array([c+Vector2(-r*0.85,r*0.6),c+Vector2(-r*0.9,-r*0.45),c+Vector2(-r*0.35,0),c+Vector2(0,-r*0.85),c+Vector2(r*0.35,0),c+Vector2(r*0.9,-r*0.45),c+Vector2(r*0.85,r*0.6)]), col)
		_: ctrl.draw_circle(c, r*0.75, col)

func _draw_missions_modal(ctrl: Control, font: Font, vw: float) -> void:
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.86))
	ctrl.draw_rect(Rect2(190, 105, 900, 510), Color(0.04, 0.15, 0.33, 0.97))
	ctrl.draw_rect(Rect2(190, 105, 900, 510), Color.GOLD, false, 3.5)
	ctrl.draw_string(font, Vector2(210, 148), "المهمات والميداليات (" + str(_count_done(0)) + "/10)", HORIZONTAL_ALIGNMENT_CENTER, 860, 26, Color.GOLD)
	for i in 3:
		var tr := Rect2(386 + i * 176, 166, 156, 38)
		var act := (missions_tab == (i + 1))
		ctrl.draw_rect(tr, Color(0.95, 0.62, 0.1) if act else Color(0.1, 0.28, 0.5))
		ctrl.draw_rect(tr, Color.GOLD if act else Color(0.65, 0.82, 0.95), false, 2.0)
		ctrl.draw_string(font, Vector2(tr.position.x, tr.position.y + 25), "مرحلة " + str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 156, 17, Color.WHITE)
	var ms := _get_stage_missions(missions_tab)
	var ch: float = 68.0 if ms.size() <= 4 else 54.0
	for i in ms.size():
		var mm: Dictionary = ms[i]
		var ry: float = 218.0 + float(i) * (ch + 9.0)
		var done := bool(mm["done"])
		var ratio := 1.0 if done else clampf(float(mm["progress"]) / maxf(1.0, float(mm["target"])), 0.0, 1.0)
		var mr := Rect2(226, ry, 828, ch)
		ctrl.draw_rect(mr, Color(0.07, 0.3, 0.22, 0.95) if done else Color(0.06, 0.2, 0.42, 0.95))
		ctrl.draw_rect(Rect2(mr.position.x + 2, mr.position.y + 2, (mr.size.x - 4.0) * ratio, mr.size.y - 4.0), Color(0.18, 0.56, 0.34, 0.45) if done else Color(0.14, 0.46, 0.76, 0.4))
		ctrl.draw_rect(mr, Color.GOLD if done else Color(0.5, 0.78, 1.0), false, 2.0)
		_draw_shape_icon(ctrl, String(mm["shape"]), Vector2(262, ry + ch * 0.5), 16.0, Color.GOLD if done else Color(0.75, 0.94, 1.0))
		ctrl.draw_string(font, Vector2(294, ry + 26), String(mm["title"]), HORIZONTAL_ALIGNMENT_LEFT, 520, 20, Color(0.55, 1.0, 0.65) if done else Color.WHITE)
		ctrl.draw_string(font, Vector2(294, ry + 50), String(mm["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Color(0.84, 0.93, 1.0))
		ctrl.draw_string(font, Vector2(860, ry + 28), "مكتملة ✓" if done else (str(mm["progress"]) + " / " + str(mm["target"])), HORIZONTAL_ALIGNMENT_RIGHT, 174, 18, Color.GOLD if done else Color.WHITE)
		ctrl.draw_string(font, Vector2(860, ry + 51), "+" + str(mm["reward"]) + " نقطة", HORIZONTAL_ALIGNMENT_RIGHT, 174, 14, Color(1.0, 0.88, 0.45))
	var cb := Rect2(490, 536, 300, 56)
	ctrl.draw_rect(cb, Color(0.95, 0.55, 0.1))
	ctrl.draw_rect(cb, Color.GOLD, false, 3.0)
	ctrl.draw_string(font, Vector2(cb.position.x, cb.position.y + 37), "رجوع", HORIZONTAL_ALIGNMENT_CENTER, 300, 24, Color.WHITE)

func _lobby_hit_rects() -> Dictionary:
	var d := {
		"missions": Rect2(36, 210, 210, 62),
		"shop": Rect2(36, 290, 210, 62),
		"sound": Rect2(1176, 18, 76, 44),
		"start": Rect2(898, 574, 340, 86),
	}
	for i in 3:
		d["stage_%d" % (i + 1)] = Rect2(898 + i * 116, 512, 108, 48)
	return d


func _lobby_hit(pos: Vector2) -> String:
	var hit := _lobby_hit_rects()
	for k in ["missions", "shop", "sound", "start"]:
		if hit[k].has_point(pos):
			return k
	for i in 3:
		var k2 := "stage_%d" % (i + 1)
		if hit[k2].has_point(pos):
			return k2
	return ""


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var action := _lobby_hit(event.position)
	if action == "":
		return
	accept_event()
	match action:
		"missions":
			if has_method("_open_missions"):
				_open_missions()
			else:
				lobby_action.emit("missions")
		"shop":
			if has_method("_open_shop"):
				_open_shop()
			else:
				lobby_action.emit("shop")
		"sound":
			SaveManager.data["sound_enabled"] = not bool(SaveManager.data.get("sound_enabled", true))
			if SaveManager.has_method("save"):
				SaveManager.save()
			queue_redraw()
		"start":
			if has_method("_start_game"):
				_start_game()
			else:
				lobby_action.emit("start")
		_:
			if action.begins_with("stage_"):
				var n := int(action.substr(6))
				if n <= int(SaveManager.data.get("unlocked_stage", 1)):
					selected_stage = n
					queue_redraw()


func _draw_lobby_menu(ctrl: Control, font: Font, vw: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var _hit := _lobby_hit_rects()
	ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.05, 0.14, 0.34))
	ctrl.draw_rect(Rect2(0, 0, vw, 82), Color(0.02, 0.08, 0.20, 0.78))
	ctrl.draw_rect(Rect2(0, 80, vw, 2.5), Color(1.0, 0.78, 0.15, 0.85))
	ctrl.draw_string(font, Vector2(36, 40), "مغامرة أعماق البحار", HORIZONTAL_ALIGNMENT_LEFT, 420, 26, Color.GOLD)
	ctrl.draw_string(font, Vector2(36, 66), "أعلى رقم: " + str(SaveManager.data["high_score"]) + "  |  المرحلة المختارة: " + str(selected_stage), HORIZONTAL_ALIGNMENT_LEFT, 420, 15, Color(0.78, 0.94, 1.0))
	ctrl.draw_rect(Rect2(830, 18, 160, 44), Color(0.05, 0.16, 0.34, 0.92))
	ctrl.draw_rect(Rect2(830, 18, 160, 44), Color(0.4, 0.82, 1.0), false, 2.0)
	ctrl.draw_string(font, Vector2(830, 47), "ميداليات " + str(_count_done(0)) + "/10", HORIZONTAL_ALIGNMENT_CENTER, 160, 16, Color.WHITE)
	ctrl.draw_rect(Rect2(1002, 18, 162, 44), Color(0.24, 0.15, 0.04, 0.92))
	ctrl.draw_rect(Rect2(1002, 18, 162, 44), Color.GOLD, false, 2.0)
	ctrl.draw_string(font, Vector2(1002, 47), "عملات " + str(ShopManager.get_coins()), HORIZONTAL_ALIGNMENT_CENTER, 162, 16, Color.GOLD)
	var snd_on := bool(SaveManager.data.get("sound_enabled", true))
	ctrl.draw_rect(_hit["sound"], Color(0.12, 0.44, 0.24, 0.95) if snd_on else Color(0.55, 0.16, 0.16, 0.95))
	ctrl.draw_rect(_hit["sound"], Color.WHITE, false, 2.0)
	ctrl.draw_string(font, Vector2(1176, 47), "صوت" if snd_on else "كتم", HORIZONTAL_ALIGNMENT_CENTER, 76, 16, Color.WHITE)
	var cx := vw * 0.5
	var cy := 365.0 + sin(t * 2.2) * 11.0
	ctrl.draw_circle(Vector2(cx, 365.0), 155.0 + sin(t * 2.0) * 6.0, Color(0.08, 0.45, 0.85, 0.14))
	ctrl.draw_circle(Vector2(cx, 365.0), 112.0, Color(0.25, 0.72, 1.0, 0.12))
	ctrl.draw_rect(Rect2(cx - 120, 505, 240, 10), Color(1.0, 0.82, 0.22, 0.55))
	ctrl.draw_rect(Rect2(cx - 80, 515, 160, 4), Color(0.35, 0.85, 1.0, 0.45))
	if tex_hero:
		var fi := (Time.get_ticks_msec() / 120) % 8
		var f_w := float(tex_hero.get_width()) / 8.0
		var f_h := float(tex_hero.get_height())
		ctrl.draw_texture_rect_region(tex_hero, Rect2(cx - 130, cy - 95, 260, 190), Rect2(fi * f_w, 0, f_w, f_h))
	ctrl.draw_rect(_hit["missions"], Color(0.07, 0.24, 0.48, 0.94))
	ctrl.draw_rect(Rect2(36, 210, 8, 62), Color(0.3, 0.82, 1.0))
	ctrl.draw_rect(_hit["missions"], Color(0.45, 0.85, 1.0), false, 2.0)
	ctrl.draw_string(font, Vector2(54, 248), "المهمات (" + str(_count_done(0)) + "/10)", HORIZONTAL_ALIGNMENT_CENTER, 182, 19, Color.WHITE)
	ctrl.draw_rect(_hit["shop"], Color(0.34, 0.20, 0.06, 0.94))
	ctrl.draw_rect(Rect2(36, 290, 8, 62), Color.GOLD)
	ctrl.draw_rect(_hit["shop"], Color.GOLD, false, 2.0)
	ctrl.draw_string(font, Vector2(54, 328), "المتجر (" + str(ShopManager.get_coins()) + ")", HORIZONTAL_ALIGNMENT_CENTER, 182, 19, Color.GOLD)
	var max_st := int(SaveManager.data.get("unlocked_stage", 1))
	for i in 3:
		var r := _hit["stage_%d" % (i + 1)]
		var unlocked := (i + 1) <= max_st
		var sel := (selected_stage == (i + 1))
		var col := Color(0.95, 0.62, 0.08, 0.96) if sel else (Color(0.08, 0.24, 0.48, 0.92) if unlocked else Color(0.16, 0.18, 0.24, 0.88))
		ctrl.draw_rect(r, col)
		ctrl.draw_rect(r, Color.GOLD if sel else Color(0.7, 0.85, 1.0), false, 2.5 if sel else 1.5)
		ctrl.draw_string(font, Vector2(r.position.x, r.position.y + 31), ("مرحلة " + str(i + 1)) if unlocked else "مقفول", HORIZONTAL_ALIGNMENT_CENTER, 108, 16, Color.WHITE)
	var pr := _hit["start"]
	var pulse := 0.5 + 0.5 * sin(t * 4.2)
	ctrl.draw_rect(Rect2(pr.position.x - 4, pr.position.y - 4, pr.size.x + 8, pr.size.y + 8), Color(1.0, 0.78, 0.12, 0.18 + pulse * 0.18))
	ctrl.draw_rect(pr, Color(0.98, 0.56, 0.06, 0.98))
	ctrl.draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 18), Color(1.0, 0.84, 0.35, 0.32))
	ctrl.draw_rect(pr, Color.GOLD, false, 3.5)
	ctrl.draw_string(font, Vector2(pr.position.x, pr.position.y + 54), "ابدأ اللعب", HORIZONTAL_ALIGNMENT_CENTER, 340, 34, Color.WHITE)
