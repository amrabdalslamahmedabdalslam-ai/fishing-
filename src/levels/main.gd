extends Node2D

var player: PlayerFish
var time_acc := 0.0

func _ready() -> void:
	GameManager.reset_run(1)
	var p_scene := preload("res://src/entities/player/PlayerFish.tscn")
	player = p_scene.instantiate()
	player.global_position = Vector2(640, 360)
	add_child(player)

func _process(delta: float) -> void:
	time_acc += delta
	queue_redraw()

func _draw() -> void:
	for y in range(0, 720, 12):
		var t := float(y) / 720.0
		draw_rect(Rect2(0, y, 1280, 13), Color(0.06, 0.56, 0.86).lerp(Color(0.01, 0.14, 0.34), t))
