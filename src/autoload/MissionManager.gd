extends Node

const MISSIONS := {
	"s1_dash_hunt": {"stage": 1, "shape": "bolt", "type": "dash_eat", "target": 5, "reward": 200, "medal": 0, "title": "هجوم سريع", "desc": "كل 5 سمكات أثناء الاندفاع"},
	"s1_speed_spree": {"stage": 1, "shape": "clock", "type": "timed_eat", "target": 7, "window": 18.0, "reward": 250, "medal": 1, "title": "تحدي السرعة", "desc": "كل 7 سمكات في 18 ثانية"},
	"s1_treasure": {"stage": 1, "shape": "diamond", "type": "collect_any", "target": 3, "reward": 250, "medal": 2, "title": "صائد الكنوز", "desc": "اجمع 3 لآلئ أو قدرات"},
	"s1_octopus_hunt": {"stage": 1, "shape": "target", "type": "species_eat", "species": 6, "target": 3, "reward": 300, "medal": 3, "title": "صياد الأخطبوط", "desc": "كل 3 أخطبوطات في البحر"},
	"s2_puffer_hunter": {"stage": 2, "shape": "target", "type": "species_eat", "species": 4, "target": 3, "reward": 300, "medal": 0, "title": "قناص البافر", "desc": "كل 3 سمكات بافر"},
	"s2_frenzy_twice": {"stage": 2, "shape": "star", "type": "frenzy_trigger", "target": 2, "reward": 350, "medal": 1, "title": "جنون الأعماق", "desc": "فعّل الهجوم الكاسح مرتين"},
	"s2_clean_run": {"stage": 2, "shape": "shield", "type": "no_hit_streak", "target": 8, "reward": 350, "medal": 2, "title": "سباحة نظيفة", "desc": "كل 8 سمكات بدون ضرر"},
	"s3_survive_clean": {"stage": 3, "shape": "clock", "type": "clean_time", "target": 25, "reward": 400, "medal": 0, "title": "أعصاب حديد", "desc": "اصمد 25 ثانية بدون ضرر"},
	"s3_oyster_master": {"stage": 3, "shape": "diamond", "type": "oyster_pearl", "target": 2, "reward": 400, "medal": 1, "title": "سارق اللآلئ", "desc": "اجمع لؤلؤتين من المحار"},
	"s3_boss_hunter": {"stage": 3, "shape": "crown", "type": "boss_defeat", "target": 1, "reward": 600, "medal": 3, "title": "عرش المحيط", "desc": "اهزم القرش الزعيم"}
}

var active_ids: Array[String] = []
var progress_map := {}
var eat_times: Array[float] = []
var run_time := 0.0
var clean_timer := 0.0
var clean_streak := 0
var was_frenzy := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	EventBus.run_started.connect(setup_stage)
	EventBus.species_eaten.connect(_on_species_eaten)
	EventBus.item_collected.connect(_on_item_collected)
	EventBus.oyster_pearl_collected.connect(_on_oyster_collected)
	EventBus.combo_updated.connect(_on_combo)
	EventBus.player_damaged.connect(func(_l): _on_bad_event())
	EventBus.player_shocked.connect(_on_bad_event)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	setup_stage(GameManager.current_stage)

func setup_stage(stage_id: int) -> void:
	var st := clampi(stage_id, 1, 3)
	active_ids.clear()
	progress_map.clear()
	eat_times.clear()
	run_time = 0.0
	clean_timer = 0.0
	clean_streak = 0
	was_frenzy = false
	for mid in MISSIONS.keys():
		var m: Dictionary = MISSIONS[mid]
		if int(m["stage"]) == st:
			var sid := String(mid)
			active_ids.append(sid)
			progress_map[sid] = int(m["target"]) if is_completed(sid) else 0

func is_completed(mid: String) -> bool:
	var done: Dictionary = SaveManager.data.get("completed_missions", {})
	return bool(done.get(mid, false))

func get_active_missions() -> Array:
	var out := []
	for mid in active_ids:
		var m: Dictionary = MISSIONS[mid]
		out.append({
			"id": mid,
			"title": String(m["title"]),
			"desc": String(m["desc"]),
			"shape": String(m["shape"]),
			"medal": int(m["medal"]),
			"reward": int(m["reward"]),
			"progress": int(progress_map.get(mid, 0)),
			"target": int(m["target"]),
			"done": is_completed(mid)
		})
	return out

func _process(delta: float) -> void:
	run_time += delta
	clean_timer += delta
	for mid in active_ids:
		if is_completed(mid):
			continue
		var m: Dictionary = MISSIONS[mid]
		var t := String(m["type"])
		if t == "timed_eat":
			var w := float(m.get("window", 18.0))
			while not eat_times.is_empty() and (run_time - eat_times[0]) > w:
				eat_times.pop_front()
			_set_prog(mid, eat_times.size())
		elif t == "clean_time":
			_set_prog(mid, int(clean_timer))

func _set_prog(mid: String, val: int) -> void:
	if is_completed(mid):
		return
	var tgt := int(MISSIONS[mid]["target"])
	var nv := clampi(val, 0, tgt)
	if nv == int(progress_map.get(mid, 0)):
		return
	progress_map[mid] = nv
	EventBus.mission_updated.emit(mid, nv, tgt)
	if nv >= tgt:
		_complete(mid)

func _add_prog(mid: String, amt: int = 1) -> void:
	_set_prog(mid, int(progress_map.get(mid, 0)) + amt)

func _complete(mid: String) -> void:
	var done: Dictionary = SaveManager.data.get("completed_missions", {})
	done[mid] = true
	SaveManager.data["completed_missions"] = done
	SaveManager.data["total_medals"] = int(SaveManager.data.get("total_medals", 0)) + 1
	var m: Dictionary = MISSIONS[mid]
	var reward := int(m["reward"])
	GameManager.score += reward
	SaveManager.record_score(GameManager.score)
	SaveManager.save_game()
	EventBus.mission_completed.emit(mid, String(m["title"]), reward)

func _on_species_eaten(species_id: int, was_dashing: bool, _pos: Vector2) -> void:
	clean_streak += 1
	eat_times.append(run_time)
	for mid in active_ids:
		if is_completed(mid):
			continue
		var m: Dictionary = MISSIONS[mid]
		var t := String(m["type"])
		if t == "dash_eat" and was_dashing:
			_add_prog(mid, 1)
		elif t == "species_eat" and int(m.get("species", -1)) == species_id:
			_add_prog(mid, 1)
		elif t == "no_hit_streak":
			_set_prog(mid, clean_streak)
		elif t == "timed_eat":
			var w := float(m.get("window", 18.0))
			while not eat_times.is_empty() and (run_time - eat_times[0]) > w:
				eat_times.pop_front()
			_set_prog(mid, eat_times.size())

func _on_item_collected(_item_type: int, _pos: Vector2) -> void:
	for mid in active_ids:
		if not is_completed(mid) and String(MISSIONS[mid]["type"]) == "collect_any":
			_add_prog(mid, 1)

func _on_oyster_collected(_pos: Vector2) -> void:
	for mid in active_ids:
		if not is_completed(mid) and String(MISSIONS[mid]["type"]) in ["collect_any", "oyster_pearl"]:
			_add_prog(mid, 1)

func _on_combo(_c: int, is_frenzy: bool) -> void:
	if is_frenzy and not was_frenzy:
		for mid in active_ids:
			if not is_completed(mid) and String(MISSIONS[mid]["type"]) == "frenzy_trigger":
				_add_prog(mid, 1)
	was_frenzy = is_frenzy

func _on_bad_event() -> void:
	clean_streak = 0
	clean_timer = 0.0
	for mid in active_ids:
		if not is_completed(mid) and String(MISSIONS[mid]["type"]) in ["no_hit_streak", "clean_time"]:
			_set_prog(mid, 0)

func _on_boss_defeated(_bonus: int) -> void:
	for mid in active_ids:
		if not is_completed(mid) and String(MISSIONS[mid]["type"]) == "boss_defeat":
			_add_prog(mid, 1)
