extends Node2D

var score := 0
var growth := 0.0
var stage := 1
var combo := 0
var combo_timer := 0.0
var frenzy := false
var time_acc := 0.0
var fish_list := []
var bubbles := []
var popups := []
var player_pos := Vector2(640, 360)
var player_vel := Vector2.ZERO
var facing := 1.0
var eat_squash := 0.0
var shake := 0.0

func _ready() -> void:
randomize()
for i in 35:
bubbles.append({
"p": Vector2(randf_range(0, 1280), randf_range(0, 720)),
"r": randf_range(2.0, 7.0),
"s": randf_range(35.0, 95.0)
})
for i in 16:
spawn_fish(true)

func spawn_fish(anywhere := false) -> void:
var tier := 1
var roll := randf()
if roll > 0.78 and stage >= 1:
tier = 3
elif roll > 0.45:
tier = 2
var dir := 1.0 if randf() > 0.5 else -1.0
var x := randf_range(80, 1200) if anywhere else (-80.0 if dir > 0 else 1360.0)
var cols := [Color(1.0, 0.78, 0.15), Color(0.2, 0.9, 0.65), Color(0.95, 0.3, 0.35)]
fish_list.append({
"p": Vector2(x, randf_range(95, 670)),
"v": Vector2(dir * randf_range(90.0, 185.0), 0.0),
"tier": tier,
"size": 14.0 + tier * 11.0,
"col": cols[tier - 1],
"phase": randf() * TAU
})

func _process(delta: float) -> void:
time_acc += delta
shake = max(0.0, shake - delta * 28.0)
eat_squash = max(0.0, eat_squash - delta * 4.5)
if combo_timer > 0.0:
combo_timer -= delta
if combo_timer <= 0.0:
combo = 0
frenzy = false

var target := get_global_mouse_position()
var dash := 1.65 if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("ui_accept") else 1.0
var diff := target - player_pos
var desired := diff.limit_length(520.0 * dash)
if diff.length() < 8.0:
desired = Vector2.ZERO
player_vel = player_vel.lerp(desired, 1.0 - exp(-11.0 * delta))
player_pos += player_vel * delta
player_pos.x = clamp(player_pos.x, 40.0, 1240.0)
player_pos.y = clamp(player_pos.y, 85.0, 685.0)
if abs(player_vel.x) > 12.0:
facing = sign(player_vel.x)

for b in bubbles:
b["p"].y -= b["s"] * delta
b["p"].x += sin(time_acc * 2.5 + b["r"]) * 14.0 * delta
if b["p"].y < -10.0:
b["p"] = Vector2(randf_range(0, 1280), 730.0)

var p_radius := 18.0 + stage * 9.0
for i in range(fish_list.size() - 1, -1, -1):
var f = fish_list[i]
var to_p: Vector2 = player_pos - f["p"]
var spd: float = abs(f["v"].x)
if f["tier"] <= stage and to_p.length() < 150.0:
f["v"] = f["v"].lerp(-to_p.normalized() * spd * 1.45, 4.0 * delta)
elif f["tier"] > stage and to_p.length() < 210.0:
f["v"] = f["v"].lerp(to_p.normalized() * spd * 1.35, 3.0 * delta)
f["p"] += f["v"] * delta
f["p"].y += sin(time_acc * 4.0 + f["phase"]) * 22.0 * delta

if f["p"].distance_to(player_pos) < (p_radius + f["size"] * 0.7):
if f["tier"] <= stage:
combo += 1
combo_timer = 2.4
frenzy = combo >= 5
var pts: int = f["tier"] * 15 * (2 if frenzy else 1)
score += pts
growth = min(100.0, growth + f["tier"] * 6.5)
if growth >= 100.0 and stage < 3:
stage += 1
growth = 0.0
shake = 9.0
popups.append({"p": player_pos, "t": "كبرت يا بطل!", "a": 1.4, "c": Color.GOLD})
else:
shake = 3.5
popups.append({"p": f["p"], "t": "+" + str(pts), "a": 0.9, "c": Color.WHITE})
eat_squash = 1.0
fish_list.remove_at(i)
spawn_fish(false)
continue
else:
shake = 14.0
score = max(0, score - 30)
player_pos = Vector2(640, 360)
player_vel = Vector2.ZERO
combo = 0
frenzy = false
popups.append({"p": player_pos, "t": "حاسب يا كبير!", "a": 1.3, "c": Color(1, 0.35, 0.35)})

if f["p"].x < -140.0 or f["p"].x > 1420.0:
fish_list.remove_at(i)
spawn_fish(false)

for i in range(popups.size() - 1, -1, -1):
popups[i]["p"].y -= 48.0 * delta
popups[i]["a"] -= delta
if popups[i]["a"] <= 0.0:
popups.remove_at(i)

queue_redraw()

func _draw() -> void:
var off := Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
draw_set_transform(off, 0.0, Vector2.ONE)

# 1. خلفية البحر المتدرجة (2004 Deep Ocean Gradient)
for y in range(0, 720, 12):
var t := float(y) / 720.0
var col := Color(0.06, 0.56, 0.86).lerp(Color(0.01, 0.14, 0.34), t)
draw_rect(Rect2(0, y, 1280, 13), col)

# 2. أشعة الشمس المتحركة (God Rays)
for r in 6:
var rx := 140.0 + r * 210.0 + sin(time_acc * 0.8 + r) * 45.0
var pts := PackedVector2Array([
Vector2(rx - 35, 0), Vector2(rx + 35, 0),
Vector2(rx + 145, 720), Vector2(rx - 145, 720)
])
draw_colored_polygon(pts, Color(0.75, 0.96, 1.0, 0.065))

# 3. فقاعات الهوا
for b in bubbles:
draw_circle(b["p"], b["r"], Color(0.85, 0.98, 1.0, 0.32))
draw_arc(b["p"], b["r"], 0, TAU, 16, Color(1, 1, 1, 0.55), 1.2)

# 4. رسم الأسماك الأخرى
for f in fish_list:
var dir: float = sign(f["v"].x) if f["v"].x != 0 else 1.0
draw_fish_sprite(f["p"], f["size"], dir, 0.0, f["col"], f["phase"], false)

# 5. رسم سمكة اللاعب
var p_rad := 18.0 + stage * 9.0
var tilt := clamp(player_vel.y / 650.0, -0.35, 0.35) * facing
var p_col := Color(1.0, 0.42, 0.08) if not frenzy else Color(1.0, 0.85, 0.1)
draw_fish_sprite(player_pos, p_rad, facing, tilt, p_col, time_acc * 2.2, true)

# 6. واجهة PopCap 2004 العلوية (HUD)
draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
draw_rect(Rect2(0, 0, 1280, 66), Color(0.02, 0.12, 0.28, 0.82))
draw_line(Vector2(0, 66), Vector2(1280, 66), Color(0.95, 0.78, 0.2), 3.0)

# شريط النمو الذهبي في المنتصف
draw_rect(Rect2(440, 18, 400, 30), Color(0.05, 0.08, 0.16), true)
draw_rect(Rect2(444, 22, 392 * (growth / 100.0), 22), Color(0.25, 0.92, 0.38), true)
draw_rect(Rect2(440, 18, 400, 30), Color(1.0, 0.84, 0.2), false, 2.5)

var font := ThemeDB.fallback_font
draw_string(font, Vector2(28, 42), "النقاط: " + str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
draw_string(font, Vector2(560, 40), "المرحلة " + str(stage) + " / 3", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
if frenzy:
draw_string(font, Vector2(960, 42), "هجوم كاسح! x2", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.GOLD)
else:
draw_string(font, Vector2(980, 42), "تتابع: " + str(combo), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.75, 0.92, 1.0))

for pop in popups:
var c: Color = pop["c"]
c.a = clamp(pop["a"], 0.0, 1.0)
draw_string(font, pop["p"], pop["t"], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, c)

func draw_fish_sprite(pos: Vector2, rad: float, dir: float, rot: float, col: Color, phase: float, is_player: bool) -> void:
var sx := dir * (1.0 + eat_squash * 0.22 if is_player else 1.0)
var sy := 1.0 - (eat_squash * 0.16 if is_player else 0.0)
draw_set_transform(pos, rot, Vector2(sx, sy))

var wag := sin(time_acc * 14.0 + phase) * rad * 0.25
var tail := PackedVector2Array([
Vector2(-rad * 0.9, 0),
Vector2(-rad * 1.65, -rad * 0.55 + wag),
Vector2(-rad * 1.65, rad * 0.55 + wag)
])
draw_colored_polygon(tail, col.darkened(0.22))

var fin := PackedVector2Array([
Vector2(-rad * 0.2, -rad * 0.6),
Vector2(rad * 0.15, -rad * 1.05),
Vector2(rad * 0.35, -rad * 0.55)
])
draw_colored_polygon(fin, col.lightened(0.15))

# جسم السمكة بتظليل ناعم
draw_set_transform(pos, rot, Vector2(sx * 1.25, sy * 0.78))
draw_circle(Vector2.ZERO, rad, col)
draw_circle(Vector2(0, -rad * 0.18), rad * 0.75, col.lightened(0.18))

# العين
draw_set_transform(pos, rot, Vector2(sx, sy))
draw_circle(Vector2(rad * 0.55, -rad * 0.18), rad * 0.24, Color.WHITE)
draw_circle(Vector2(rad * 0.62, -rad * 0.18), rad * 0.12, Color.BLACK)
