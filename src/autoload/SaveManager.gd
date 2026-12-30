extends Node

const SAVE_PATH := "user://fishing_frenzy_save.json"
var data := {
	"high_score": 0,
	"unlocked_stage": 1,
	"total_fish_eaten": 0,
	"total_medals": 0,
	"coins": 0,
	"owned_skins": ["classic"],
	"active_skin": "classic",
	"sound_enabled": true,
	"achievements": {},
	"completed_missions": {}
}

func _ready() -> void:
	load_game()

func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			data.merge(parsed, true)

func record_score(score: int) -> void:
	if score > int(data["high_score"]):
		data["high_score"] = score
		save_game()
