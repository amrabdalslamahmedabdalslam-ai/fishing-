extends Node2D

var env: OceanEnvironment
var player: PlayerFish
var spawner: FishSpawner
var boss: BossShark = null
var item_timer := 4.5
var shake := 0.0

func _ready() -> void:
	var st := int(Engine.get_meta("selected_stage", 1))
	GameManager.reset_run(st)
	env = OceanEnvironment.new()
	add_child(env)
	env.set_stage_theme(st)
	ObjectPool.register_pool("floating_text", preload("res://src/ui/FloatingText.tscn"), 14, self)
	ObjectPool.register_pool("power_item", preload("res://src/entities/items/PowerItem.tscn"), 8, self)
	player = preload("res://src/entities/player/PlayerFish.tscn").instantiate()
	player.global_position = Vector2(640, 360)
	add_child(player)
	player.area_entered.connect(_on_player_area_entered)
	spawner = FishSpawner.new()
	add_child(spawner)
	spawner.setup(player, self)
	var oyster := preload("res://src/entities/items/PearlOyster.tscn").instantiate()
	oyster.setup(Vector2(640, 688))
	add_child(oyster)
	for j in mini(3, st):
		var jl := preload("res://src/entities/fish/Jellyfish.tscn").instantiate()
		jl.setup(Vector2(320.0 + j * 320.0, randf_range(220.0, 520.0)))
		add_child(jl)
	EventBus.fish_eaten.connect(_on_fish_eaten)
	EventBus.player_grew.connect(_on_player_grew)
	EventBus.player_damaged.connect(_on_player_damaged)
	var hud := GameHUD.new()
	var ctrl := Control.new()
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(hud._draw_ui.bind(ctrl))
	hud.add_child(ctrl)
	hud.start_game_requested.connect(func(s_id):
		Engine.set_meta("selected_stage", s_id)
		GameManager.reset_run(s_id)
		env.set_stage_theme(s_id)
	)
	hud.restart_game_requested.connect(func(s_id):
		Engine.set_meta("selected_stage", s_id)
		get_tree().reload_current_scene()
	)
	add_child(hud)


func _process(delta: float) -> void:
	shake = max(0.0, shake - delta * 28.0)
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	item_timer -= delta
	if item_timer <= 0.0:
		item_timer = randf_range(6.0, 9.5)
		var it := ObjectPool.acquire("power_item", self) as PowerItem
		if it:
			it.setup(randi_range(1, 3), Vector2(randf_range(120, 1160), 690))
	if player.magnet_timer > 0.0:
		for child in get_children():
			if (child is EnemyFish and child.visible and child.get_effective_tier() <= GameManager.player_tier) or (child is PowerItem and child.visible):
				var d: Vector2 = player.global_position - child.global_position
				if d.length() < 320.0:
					child.global_position += d.normalized() * 360.0 * delta

func _on_player_area_entered(area: Area2D) -> void:
	if area is PowerItem and area.visible:
		var it := area as PowerItem
		var msg := "لؤلؤة +150!" if it.item_type == 1 else ("مغناطيس!" if it.item_type == 2 else "درع الحماية!")
		if it.item_type == 1:
			GameManager.score += 150
		elif it.item_type == 2:
			player.magnet_timer = 7.0
		else:
			player.has_shield = true
		_spawn_text(it.global_position, msg, Color.CYAN)
		ObjectPool.release(it)
	elif area is EnemyFish and area.visible:
		var fish := area as EnemyFish
		if fish.get_effective_tier() <= GameManager.player_tier:
			player.trigger_eat_feedback()
			shake = 4.0
			GameManager.register_eat(fish.tier, fish.points, fish.global_position)
			ObjectPool.release(fish)
		elif player.invulnerable_timer <= 0.0:
			_handle_player_hit()
	elif area is PearlOyster:
		var oy := area as PearlOyster
		if oy.collect_pearl():
			player.trigger_eat_feedback()
			GameManager.score += 250
			AudioManager.play_tone(580.0, 1050.0, 0.2)
			_spawn_text(oy.global_position + Vector2(0, -35), "لؤلؤة المحار +250!", Color.GOLD)
	elif area is Jellyfish:
		if player.shock_timer <= 0.0 and player.invulnerable_timer <= 0.0:
			if player.has_shield:
				player.has_shield = false
				player.invulnerable_timer = 1.0
				_spawn_text(player.global_position + Vector2(0, -40), "الدرع منع الكهربا!", Color.CYAN)
			else:
				player.shock_timer = 2.5
				shake = 7.0
				AudioManager.play_tone(180.0, 90.0, 0.3)
				_spawn_text(player.global_position + Vector2(0, -40), "اتكهربت! حاسب من القنديل!", Color(0.85, 0.5, 1.0))
	elif area is BossShark:
		var b := area as BossShark
		if b.can_be_damaged(player.global_position):
			player.trigger_eat_feedback()
			shake = 10.0
			_spawn_text(b.global_position, "ضربة معلم!", Color.GOLD)
			b.take_hit()
		elif player.invulnerable_timer <= 0.0:
			_handle_player_hit()

func _handle_player_hit() -> void:
	if player.has_shield:
		player.has_shield = false
		player.invulnerable_timer = 1.2
		_spawn_text(player.global_position + Vector2(0, -40), "الدرع أنقذك!", Color.CYAN)
		return
	shake = 13.0
	player.trigger_damage_invulnerability()
	GameManager.register_damage()

func _spawn_text(pos: Vector2, msg: String, col: Color) -> void:
	var ft := ObjectPool.acquire("floating_text", self) as FloatingText
	if ft:
		ft.setup(pos, msg, col)

func _on_fish_eaten(_tier: int, points: int, pos: Vector2) -> void:
	_spawn_text(pos, "+" + str(points), Color.GOLD if GameManager.is_frenzy else Color.WHITE)

func _on_player_grew(new_stage: int, growth: float) -> void:
	if growth == 0.0:
		shake = 8.0
		_spawn_text(player.global_position + Vector2(0, -45), "كبرت يا بطل!", Color.GOLD)
		env.set_stage_theme(new_stage)
		if new_stage == 3 and boss == null:
			boss = preload("res://src/entities/bosses/BossShark.tscn").instantiate()
			boss.setup(player)
			boss.boss_defeated.connect(_on_boss_defeated)
			add_child(boss)
			_spawn_text(Vector2(640, 200), "احذر! القرش الزعيم وصل!", Color(1, 0.25, 0.25))

func _on_boss_defeated(bonus: int) -> void:
	GameManager.score += bonus
	SaveManager.record_score(GameManager.score)
	_spawn_text(Vector2(640, 320), "عاش يا بطل! هزمت الزعيم +1000", Color.GOLD)
	EventBus.stage_completed.emit(GameManager.current_stage, GameManager.score)

func _on_player_damaged(_lives: int) -> void:
	_spawn_text(player.global_position + Vector2(0, -45), "حاسب يا كبير!", Color(1, 0.35, 0.35))
