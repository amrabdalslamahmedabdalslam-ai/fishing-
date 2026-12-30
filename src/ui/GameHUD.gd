extends CanvasLayer
class_name GameHUD

signal start_game_requested(stage_id: int)
signal restart_game_requested(stage_id: int)

var stamina_ratio := 1.0
var state := "menu" # menu, playing, paused, win, gameover
var selected_stage := 1
var end_title := ""
var end_sub := ""
var story_lines := []
var story_idx := 0
var story_after_win := false
var toast_title := ""
var toast_timer := 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.stamina_updated.connect(func(r): stamina_ratio = r)
	EventBus.stage_completed.connect(_on_stage_completed)
	EventBus.game_over.connect(_on_game_over)
	AchievementManager.achievement_unlocked.connect(_on_ach_unlocked)
	get_tree().paused = true

func _on_ach_unlocked(_id: String, title: String) -> void:
	toast_title = "إنجاز جديد: " + title
	toast_timer = 3.2
	AudioManager.play_tone(520.0, 980.0, 0.25)

func _on_stage_completed(st: int, sc: int) -> void:
	story_lines = StoryManager.OUTRO_SCENES.get(st, [])
	story_idx = 0
	story_after_win = true
	state = "story" if story_lines.size() > 0 else "win"
	var next_st := mini(3, st + 1)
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

func _input(event: InputEvent) -> void:
	if not ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		return
	var pos: Vector2 = event.position
	if state == "playing":
		if Rect2(1210, 12, 52, 44).has_point(pos):
			state = "paused"
			get_tree().paused = true
		return
	if state == "story":
		if Rect2(470, 480, 340, 68).has_point(pos):
			story_idx += 1
			if story_idx >= story_lines.size():
				if story_after_win:
					state = "win"
				else:
					state = "playing"
					get_tree().paused = false
					start_game_requested.emit(selected_stage)
		return
	if state == "paused":
		if Rect2(470, 410, 340, 76).has_point(pos):
			state = "playing"
			get_tree().paused = false
		return
	if state == "menu":
		if Rect2(860, 195, 60, 44).has_point(pos):
			SaveManager.data["sound_enabled"] = not bool(SaveManager.data.get("sound_enabled", true))
			SaveManager.save_game()
			return
		var max_st := int(SaveManager.data.get("unlocked_stage", 1))
		for i in 3:
			if Rect2(390 + i * 175, 345, 155, 46).has_point(pos) and (i + 1) <= max_st:
				selected_stage = i + 1
				return
	if Rect2(470, 430, 340, 76).has_point(pos):
		get_tree().paused = false
		var prev := state
		if prev == "menu":
			story_lines = StoryManager.INTRO_SCENES.get(selected_stage, [])
			story_idx = 0
			story_after_win = false
			if story_lines.size() > 0:
				state = "story"
				return
		get_tree().paused = false
		state = "playing"
		if prev == "menu":
			start_game_requested.emit(selected_stage)
		else:
			restart_game_requested.emit(selected_stage)

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
	var ctrl := get_child(0) as Control
	if ctrl:
		ctrl.queue_redraw()

func _draw_ui(ctrl: Control) -> void:
	var font := ThemeDB.fallback_font
	var vw := maxf(1280.0, ctrl.get_viewport_rect().size.x)
	ctrl.draw_rect(Rect2(0, 0, vw, 68), Color(0.02, 0.12, 0.28, 0.86))
	ctrl.draw_line(Vector2(0, 68), Vector2(vw, 68), Color(0.95, 0.78, 0.2), 3.0)

	ctrl.draw_string(font, Vector2(24, 34), "النقاط: " + str(GameManager.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	ctrl.draw_string(font, Vector2(24, 58), "أعلى رقم: " + str(SaveManager.data["high_score"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.75, 0.9, 1.0))

	ctrl.draw_rect(Rect2(440, 12, 400, 24), Color(0.05, 0.08, 0.16), true)
	ctrl.draw_rect(Rect2(443, 15, 394 * (GameManager.growth / 100.0), 18), Color(0.25, 0.92, 0.38), true)
	ctrl.draw_rect(Rect2(440, 12, 400, 24), Color(1.0, 0.84, 0.2), false, 2.0)
	ctrl.draw_string(font, Vector2(585, 30), "المرحلة " + str(GameManager.player_tier) + " / 3", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

	ctrl.draw_rect(Rect2(490, 42, 300, 12), Color(0.05, 0.08, 0.16), true)
	ctrl.draw_rect(Rect2(492, 44, 296 * stamina_ratio, 8), Color(0.2, 0.85, 1.0), true)

	var hearts := ""
	for i in max(0, GameManager.lives):
		hearts += "♥ "
	ctrl.draw_string(font, Vector2(1010, 34), hearts, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.28, 0.35))
	var c_txt := "هجوم كاسح! x2" if GameManager.is_frenzy else ("تتابع: " + str(GameManager.combo))
	ctrl.draw_string(font, Vector2(1010, 58), c_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.GOLD if GameManager.is_frenzy else Color(0.8, 0.95, 1.0))

	# زرار الإيقاف المؤقت
	ctrl.draw_rect(Rect2(1210, 12, 52, 44), Color(0.1, 0.25, 0.48))
	ctrl.draw_rect(Rect2(1210, 12, 52, 44), Color.GOLD, false, 2.0)
	ctrl.draw_string(font, Vector2(1225, 41), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

	if toast_timer > 0.0:
		ctrl.draw_rect(Rect2(440, 82, 400, 46), Color(0.12, 0.35, 0.18, 0.95))
		ctrl.draw_rect(Rect2(440, 82, 400, 46), Color.GOLD, false, 2.5)
		ctrl.draw_string(font, Vector2(440, 112), toast_title, HORIZONTAL_ALIGNMENT_CENTER, 400, 20, Color.GOLD)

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
	if state != "playing":
		ctrl.draw_rect(Rect2(0, 0, vw, 720), Color(0.01, 0.06, 0.16, 0.80))
		ctrl.draw_rect(Rect2(340, 170, 600, 370), Color(0.04, 0.18, 0.38, 0.96))
		ctrl.draw_rect(Rect2(340, 170, 600, 370), Color(1.0, 0.82, 0.2), false, 4.0)
		var title := "مغامرة أعماق البحار" if state == "menu" else ("اللعبة متوقفة" if state == "paused" else end_title)
		var sub := "اختر المرحلة وابدأ المغامرة!" if state == "menu" else ("اضغط استكمال للمتابعة" if state == "paused" else end_sub)
		var btn := "ابدأ اللعب" if state == "menu" else ("استكمال" if state == "paused" else "العب تاني")
		ctrl.draw_string(font, Vector2(360, 255), title, HORIZONTAL_ALIGNMENT_CENTER, 560, 32, Color.GOLD)
		ctrl.draw_string(font, Vector2(360, 310), sub, HORIZONTAL_ALIGNMENT_CENTER, 560, 20, Color.WHITE)
		if state == "menu":
			var snd_on := bool(SaveManager.data.get("sound_enabled", true))
			ctrl.draw_rect(Rect2(860, 195, 60, 44), Color(0.15, 0.45, 0.25) if snd_on else Color(0.55, 0.18, 0.18))
			ctrl.draw_string(font, Vector2(860, 224), "صوت" if snd_on else "كتم", HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color.WHITE)
			var max_st := int(SaveManager.data.get("unlocked_stage", 1))
			for i in 3:
				var r := Rect2(390 + i * 175, 345, 155, 46)
				var unlocked := (i + 1) <= max_st
				var col := Color(0.95, 0.65, 0.1) if selected_stage == (i + 1) else (Color(0.1, 0.32, 0.58) if unlocked else Color(0.2, 0.2, 0.25))
				ctrl.draw_rect(r, col)
				ctrl.draw_rect(r, Color.GOLD if selected_stage == (i + 1) else Color.WHITE, false, 2.0)
				var lbl := ("مرحلة " + str(i + 1)) if unlocked else "مقفول"
				ctrl.draw_string(font, Vector2(r.position.x, r.position.y + 30), lbl, HORIZONTAL_ALIGNMENT_CENTER, 155, 18, Color.WHITE)
		ctrl.draw_rect(Rect2(470, 430, 340, 76), Color(0.95, 0.55, 0.1))
		ctrl.draw_rect(Rect2(470, 430, 340, 76), Color.GOLD, false, 3.0)
		ctrl.draw_string(font, Vector2(470, 478), btn, HORIZONTAL_ALIGNMENT_CENTER, 340, 28, Color.WHITE)
