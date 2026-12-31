extends Node2D

var env: OceanEnvironment
var player: PlayerFish
var spawner: FishSpawner
var boss: BossShark = null
var item_timer := 4.5
var shake := 0.0
var hitstop_active := false
var hitstop_end_ms := 0
var burst_pool := []
var burst_idx := 0
var rings := []
var fx_layer: Node2D
var fx_dirty := false
var flash_rect: ColorRect
var flash_alpha := 0.0
var flash_col := Color.WHITE

func _ready() -> void:
	Engine.time_scale = 1.0
	var st := int(Engine.get_meta("selected_stage", 1))
	GameManager.reset_run(st)
	env = OceanEnvironment.new()
	add_child(env)
	env.set_stage_theme(st)
	ObjectPool.register_pool("floating_text", preload("res://src/ui/FloatingText.tscn"), 28, self, 40)
	ObjectPool.register_pool("power_item", preload("res://src/entities/items/PowerItem.tscn"), 16, self, 24)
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
	_init_fx()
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
		Engine.time_scale = 1.0
		Engine.set_meta("selected_stage", s_id)
		Engine.set_meta("auto_start_run", true)
		get_tree().reload_current_scene()
	)
	hud.restart_game_requested.connect(func(s_id):
		Engine.time_scale = 1.0
		Engine.set_meta("selected_stage", s_id)
		Engine.set_meta("auto_start_run", true)
		get_tree().reload_current_scene()
	)
	add_child(hud)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _trigger_hitstop(dur_ms: int, scale: float = 0.08) -> void:
	var target_end := Time.get_ticks_msec() + dur_ms
	if not hitstop_active or target_end > hitstop_end_ms:
		hitstop_active = true
		hitstop_end_ms = target_end
		Engine.time_scale = scale

func _flash(col: Color, alpha: float) -> void:
	flash_col = col
	flash_alpha = maxf(flash_alpha, alpha)

func _init_fx() -> void:
	fx_layer = Node2D.new()
	fx_layer.z_index = 20
	fx_layer.draw.connect(_draw_fx)
	add_child(fx_layer)
	var gt := GradientTexture2D.new()
	gt.width = 24
	gt.height = 24
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
	g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	g.add_point(0.6, Color(1.0, 1.0, 1.0, 0.65))
	gt.gradient = g
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	for i in 6:
		var p := CPUParticles2D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 14
		p.lifetime = 0.48
		p.explosiveness = 0.92
		p.spread = 180.0
		p.direction = Vector2.UP
		p.gravity = Vector2(0, -140)
		p.initial_velocity_min = 65.0
		p.initial_velocity_max = 185.0
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.62
		p.damping_min = 60.0
		p.damping_max = 120.0
		p.texture = gt
		p.color_ramp = ramp
		fx_layer.add_child(p)
		burst_pool.append(p)
	flash_rect = ColorRect.new()
	flash_rect.size = Vector2(2600, 1400)
	flash_rect.position = Vector2(-300, -200)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	fx_layer.add_child(flash_rect)

func _spawn_burst(pos: Vector2, col: Color, spd: float = 185.0, sc: float = 0.62) -> void:
	if burst_pool.is_empty():
		return
	var p: CPUParticles2D = burst_pool[burst_idx]
	burst_idx = (burst_idx + 1) % burst_pool.size()
	p.position = fx_layer.to_local(pos)
	p.color = col
	p.initial_velocity_min = spd * 0.35
	p.initial_velocity_max = spd
	p.scale_amount_min = sc * 0.4
	p.scale_amount_max = sc
	p.restart()
	p.emitting = true

func _spawn_ring(pos: Vector2, col: Color, max_r: float = 68.0, dur: float = 0.32, w: float = 4.0) -> void:
	if rings.size() >= 24:
		rings.pop_front()
	rings.append({"p": fx_layer.to_local(pos), "r": 10.0, "max_r": max_r, "t": 0.0, "dur": dur, "col": col, "w": w})
	fx_dirty = true

func _draw_fx() -> void:
	for r in rings:
		var k: float = clampf(r["t"] / r["dur"], 0.0, 1.0)
		var c: Color = r["col"]
		c.a *= (1.0 - k)
		fx_layer.draw_arc(r["p"], r["r"], 0.0, TAU, 28, c, r["w"] * (1.0 - k * 0.5))

func _on_player_area_entered(area: Area2D) -> void:
	if area is PowerItem and area.visible:
		var it := area as PowerItem
		var ipos := it.global_position
		var msg := "لؤلؤة +150!" if it.item_type == 1 else ("مغناطيس!" if it.item_type == 2 else "درع الحماية!")
		var bcol := Color(1.0, 0.92, 0.45) if it.item_type == 1 else (Color(0.85, 0.55, 1.0) if it.item_type == 2 else Color(0.25, 0.95, 1.0))
		if it.item_type == 1:
			GameManager.score += 150
		elif it.item_type == 2:
			player.magnet_timer = 7.0
		else:
			player.has_shield = true
		_spawn_burst(ipos, bcol, 210.0, 0.65)
		_spawn_ring(ipos, bcol, 62.0, 0.32, 3.5)
		_spawn_text(ipos, msg, Color.CYAN)
		EventBus.item_collected.emit(it.item_type, ipos)
		ObjectPool.release(it)
	elif area is EnemyFish and area.visible:
		var fish := area as EnemyFish
		if fish.get_effective_tier() <= GameManager.player_tier:
			var fpos := fish.global_position
			var ftier := fish.tier
			var fpts := fish.points
			var fsp := fish.species_id
			player.trigger_eat_feedback()
			shake = maxf(shake, 4.5 if not GameManager.is_frenzy else 6.0)
			var ecol := Color(1.0, 0.92, 0.45) if GameManager.is_frenzy else Color(0.75, 0.96, 1.0)
			_spawn_burst(fpos, ecol, 180.0, 0.58)
			_spawn_ring(fpos, ecol, 46.0 + ftier * 10.0, 0.28, 3.2)
			if ftier >= 2 or GameManager.is_frenzy:
				_trigger_hitstop(32, 0.14)
			var be := preload("res://src/effects/BiteEffect.gd").new()
			add_child(be)
			be.setup(fpos, player.facing, 0.72 + float(ftier) * 0.16)
			EventBus.species_eaten.emit(fsp, player.is_dashing, fpos)
			GameManager.register_eat(ftier, fpts, fpos)
			ObjectPool.release(fish)
		elif player.invulnerable_timer <= 0.0:
			_handle_player_hit()
	elif area is PearlOyster:
		var oy := area as PearlOyster
		if oy.collect_pearl():
			player.trigger_eat_feedback()
			GameManager.score += 250
			_spawn_burst(oy.global_position, Color(1.0, 0.95, 0.65), 240.0, 0.72)
			_spawn_ring(oy.global_position, Color.GOLD, 84.0, 0.40, 4.5)
			EventBus.oyster_pearl_collected.emit(oy.global_position)
			_spawn_text(oy.global_position + Vector2(0, -35), "لؤلؤة المحار +250!", Color.GOLD)
	elif area is Jellyfish:
		if player.shock_timer <= 0.0 and player.invulnerable_timer <= 0.0:
			if player.has_shield:
				player.has_shield = false
				player.invulnerable_timer = 1.0
				_spawn_ring(player.global_position, Color(0.25, 0.95, 1.0), 86.0, 0.34, 4.5)
				_spawn_text(player.global_position + Vector2(0, -40), "الدرع منع الكهربا!", Color.CYAN)
			else:
				player.shock_timer = 2.5
				shake = maxf(shake, 7.5)
				_trigger_hitstop(65, 0.10)
				_flash(Color(0.75, 0.45, 1.0), 0.24)
				_spawn_burst(player.global_position, Color(0.8, 0.5, 1.0), 220.0, 0.65)
				EventBus.player_shocked.emit()
				_spawn_text(player.global_position + Vector2(0, -40), "اتكهربت! حاسب من القنديل!", Color(0.85, 0.5, 1.0))
	elif area is BossShark:
		var b := area as BossShark
		if b.can_be_damaged(player.global_position):
			var bpos := b.global_position
			player.trigger_eat_feedback()
			shake = maxf(shake, 11.0)
			_trigger_hitstop(70, 0.07)
			_flash(Color(1.0, 0.95, 0.72), 0.22)
			_spawn_burst(bpos, Color(1.0, 0.86, 0.32), 290.0, 0.82)
			_spawn_ring(bpos, Color.GOLD, 115.0, 0.38, 5.5)
			_spawn_text(bpos, "ضربة معلم!", Color.GOLD)
			var old_hp := b.hp
			b.take_hit()
			if b.hp < old_hp:
				EventBus.boss_hit.emit(maxi(0, b.hp))
		elif player.invulnerable_timer <= 0.0:
			_handle_player_hit()

func _process(delta: float) -> void:
	if hitstop_active and Time.get_ticks_msec() >= hitstop_end_ms:
		hitstop_active = false
		Engine.time_scale = 1.0
	shake = max(0.0, shake - delta * 28.0)
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	if flash_alpha > 0.005:
		flash_alpha = maxf(0.0, flash_alpha - delta * 2.2)
		flash_rect.color = Color(flash_col.r, flash_col.g, flash_col.b, flash_alpha)
	elif flash_rect.color.a > 0.0:
		flash_rect.color.a = 0.0
	for i in range(rings.size() - 1, -1, -1):
		var r: Dictionary = rings[i]
		r["t"] += delta
		var k: float = clampf(r["t"] / r["dur"], 0.0, 1.0)
		r["r"] = lerpf(10.0, r["max_r"], 1.0 - pow(1.0 - k, 2.0))
		fx_dirty = true
		if k >= 1.0:
			rings.remove_at(i)
	if fx_dirty:
		fx_layer.queue_redraw()
		fx_dirty = not rings.is_empty()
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

func _handle_player_hit() -> void:
	if player.has_shield:
		player.has_shield = false
		player.invulnerable_timer = 1.2
		_spawn_burst(player.global_position, Color(0.25, 0.95, 1.0), 220.0, 0.68)
		_spawn_ring(player.global_position, Color.CYAN, 88.0, 0.36, 4.5)
		_spawn_text(player.global_position + Vector2(0, -40), "الدرع أنقذك!", Color.CYAN)
		return
	shake = maxf(shake, 13.0)
	_trigger_hitstop(85, 0.06)
	_flash(Color(1.0, 0.18, 0.18), 0.28)
	_spawn_burst(player.global_position, Color(1.0, 0.35, 0.35), 250.0, 0.72)
	_spawn_ring(player.global_position, Color(1.0, 0.3, 0.3), 90.0, 0.36, 5.0)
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
		shake = maxf(shake, 8.5)
		_trigger_hitstop(55, 0.10)
		_flash(Color(1.0, 0.9, 0.45), 0.24)
		_spawn_burst(player.global_position, Color.GOLD, 270.0, 0.80)
		_spawn_ring(player.global_position, Color.GOLD, 125.0, 0.46, 5.5)
		_spawn_text(player.global_position + Vector2(0, -45), "كبرت يا بطل!", Color.GOLD)
		if GameManager.current_stage == 3 and new_stage == 3 and boss == null:
			boss = preload("res://src/entities/bosses/BossShark.tscn").instantiate()
			boss.setup(player)
			boss.boss_defeated.connect(_on_boss_defeated)
			add_child(boss)
			_spawn_text(Vector2(640, 200), "احذر! القرش الزعيم وصل!", Color(1, 0.25, 0.25))

func _on_boss_defeated(bonus: int) -> void:
	var bp := boss.global_position if is_instance_valid(boss) else Vector2(640, 360)
	shake = maxf(shake, 16.0)
	_trigger_hitstop(105, 0.05)
	_flash(Color(1.0, 0.94, 0.65), 0.36)
	_spawn_burst(bp, Color.GOLD, 340.0, 0.95)
	_spawn_ring(bp, Color.GOLD, 180.0, 0.55, 7.0)
	GameManager.score += bonus
	EventBus.boss_defeated.emit(bonus)
	SaveManager.record_score(GameManager.score)
	_spawn_text(Vector2(640, 320), "عاش يا بطل! هزمت الزعيم +1000", Color.GOLD)
	EventBus.stage_completed.emit(GameManager.current_stage, GameManager.score)

func _on_player_damaged(_lives: int) -> void:
	_spawn_text(player.global_position + Vector2(0, -45), "حاسب يا كبير!", Color(1, 0.35, 0.35))
