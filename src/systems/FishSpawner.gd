extends Node
class_name FishSpawner

const MAX_FISH: Array[int] = [24, 30, 36]
const INIT_FISH: Array[int] = [16, 20, 24]
const SPAWN_CD: Array[float] = [0.65, 0.50, 0.38]

var spawn_timer := 0.0
var player_ref: PlayerFish = null
var container_ref: Node = null

func _vw() -> float:
	var vp := get_viewport()
	return maxf(1280.0, vp.get_visible_rect().size.x if vp else 1280.0)

func setup(p_node: PlayerFish, container: Node) -> void:
	player_ref = p_node
	container_ref = container
	spawn_timer = 0.25
	var tex_cache := {}
	for k in EnemyFish.SPECIES_DATA.keys():
		var path := String(EnemyFish.SPECIES_DATA[k]["path"])
		if ResourceLoader.exists(path):
			tex_cache[k] = load(path)
	container_ref.set_meta("_fish_tex_cache", tex_cache)
	var sh_path := "res://assets/shaders/fish_swim.gdshader"
	if ResourceLoader.exists(sh_path):
		container_ref.set_meta("_fish_sh_cache", load(sh_path))
	var f_scene := preload("res://src/entities/fish/EnemyFish.tscn")
	ObjectPool.register_pool("enemy_fish", f_scene, 36, container_ref, 56)
	var si := clampi(int(GameManager.current_stage) - 1, 0, INIT_FISH.size() - 1)
	var safety := 0
	while ObjectPool.get_active_count("enemy_fish") < INIT_FISH[si] and safety < 32:
		spawn_one(true)
		safety += 1

func _process(delta: float) -> void:
	if container_ref == null or not is_instance_valid(container_ref):
		return
	spawn_timer -= delta
	var si := clampi(int(GameManager.current_stage) - 1, 0, MAX_FISH.size() - 1)
	if spawn_timer <= 0.0 and ObjectPool.get_active_count("enemy_fish") < MAX_FISH[si]:
		spawn_one(false)
		spawn_timer = SPAWN_CD[si]

func _pick_species() -> int:
	var r := randf()
	var st := int(GameManager.current_stage)
	var pt := int(GameManager.player_tier)
	if pt == 1:
		if st <= 1:
			return 7 if r < 0.16 else (1 if r < 0.40 else (2 if r < 0.58 else (8 if r < 0.76 else (6 if r < 0.89 else 3))))
		return 7 if r < 0.14 else (1 if r < 0.30 else (2 if r < 0.46 else (8 if r < 0.60 else (6 if r < 0.73 else (9 if r < 0.85 else (3 if r < 0.95 else 5))))))
	elif pt == 2:
		if st <= 2:
			return 9 if r < 0.16 else (3 if r < 0.34 else (4 if r < 0.53 else (10 if r < 0.65 else (6 if r < 0.77 else (8 if r < 0.85 else (7 if r < 0.93 else 5))))))
		return 9 if r < 0.14 else (3 if r < 0.28 else (4 if r < 0.46 else (10 if r < 0.64 else (5 if r < 0.78 else (11 if r < 0.86 else (12 if r < 0.93 else 6))))))
	if st <= 2:
		return 3 if r < 0.15 else (9 if r < 0.27 else (4 if r < 0.45 else (10 if r < 0.61 else (5 if r < 0.77 else (11 if r < 0.88 else (6 if r < 0.95 else 12))))))
	return 4 if r < 0.16 else (10 if r < 0.32 else (5 if r < 0.52 else (11 if r < 0.70 else (12 if r < 0.88 else (9 if r < 0.94 else 6)))))

func spawn_one(inside_screen: bool = false) -> void:
	var sp_id := _pick_species()
	var vw := _vw()
	var dir := 1.0 if randf() > 0.5 else -1.0
	var by := randf_range(108.0, 642.0)
	var bx := randf_range(110.0, vw - 110.0) if inside_screen else (-130.0 if dir > 0 else vw + 130.0)
	if sp_id == 7:
		var si := clampi(int(GameManager.current_stage) - 1, 0, MAX_FISH.size() - 1)
		var room := maxi(1, MAX_FISH[si] - ObjectPool.get_active_count("enemy_fish"))
		var cnt := mini(randi_range(3, 5), room)
		for k in cnt:
			var f := ObjectPool.acquire("enemy_fish", container_ref) as EnemyFish
			if not f:
				break
			var ox := -dir * float(k) * 34.0 + randf_range(-10.0, 10.0)
			var oy := clampf(by + float((k % 2) * 2 - 1) * float(k) * 14.0 + randf_range(-10.0, 10.0), 96.0, 654.0)
			f.setup(7, Vector2(bx + ox, oy), dir, player_ref)
		return
	var fish := ObjectPool.acquire("enemy_fish", container_ref) as EnemyFish
	if not fish:
		return
	fish.setup(sp_id, Vector2(bx, by), dir, player_ref)
