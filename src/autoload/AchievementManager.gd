extends Node

signal achievement_unlocked(ach_id: String, title: String)

const LIST := {
	"first_bite": {"title": "أول لقمة!", "desc": "أكلت أول سمكة في البحر"},
	"combo_king": {"title": "هجوم كاسح!", "desc": "حققت تتابع 5 سمكات ورا بعض"},
	"score_1000": {"title": "صياد محترف", "desc": "جمعت 1000 نقطة"},
	"max_size": {"title": "وحش الأعماق", "desc": "وصلت لأكبر حجم لسمكتك"},
	"boss_slayer": {"title": "قاهر القرش", "desc": "هزمت القرش الزعيم فعلياً"},
	"mission_hero": {"title": "بطل المهمات", "desc": "خلصت 3 مهمات متنوعة"},
	"mission_legend": {"title": "أسطورة البحر", "desc": "خلصت كل المهمات التسعة"}
}

func _ready() -> void:
	EventBus.fish_eaten.connect(_on_fish_eaten)
	EventBus.combo_updated.connect(_on_combo)
	EventBus.player_grew.connect(_on_grew)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.mission_completed.connect(_on_mission_done)

func unlock(ach_id: String) -> void:
	if not LIST.has(ach_id):
		return
	var saved: Dictionary = SaveManager.data.get("achievements", {})
	if saved.get(ach_id, false):
		return
	saved[ach_id] = true
	SaveManager.data["achievements"] = saved
	SaveManager.save_game()
	achievement_unlocked.emit(ach_id, String(LIST[ach_id]["title"]))

func _on_fish_eaten(_t: int, _p: int, _pos: Vector2) -> void:
	unlock("first_bite")
	if GameManager.score >= 1000:
		unlock("score_1000")

func _on_combo(_c: int, is_frenzy: bool) -> void:
	if is_frenzy:
		unlock("combo_king")

func _on_grew(stage: int, _g: float) -> void:
	if stage >= 3:
		unlock("max_size")

func _on_boss_defeated(_bonus: int) -> void:
	unlock("boss_slayer")

func _on_mission_done(_id: String, _title: String, _reward: int) -> void:
	var done: Dictionary = SaveManager.data.get("completed_missions", {})
	if done.size() >= 3:
		unlock("mission_hero")
	if done.size() >= 9:
		unlock("mission_legend")
