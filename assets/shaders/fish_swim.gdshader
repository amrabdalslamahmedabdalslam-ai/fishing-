shader_type canvas_item;

uniform float swim_speed : hint_range(0.0, 30.0) = 0.0;
uniform float swim_amp : hint_range(0.0, 0.12) = 0.024;
uniform float wave_freq : hint_range(1.0, 12.0) = 5.5;
uniform float phase = 0.0;
uniform float shimmer_strength : hint_range(0.0, 0.5) = 0.14;
uniform float outline_width : hint_range(0.0, 4.0) = 1.4;
uniform vec4 outline_color : source_color = vec4(0.02, 0.12, 0.22, 0.65);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hframes = 1.0;
uniform float vframes = 1.0;
uniform float frame_idx = 0.0;

varying vec4 v_mod;

void vertex() {
v_mod = COLOR;
}

float sample_cell(sampler2D tex, vec2 p, vec2 lo, vec2 hi) {
if (p.x < lo.x || p.x > hi.x || p.y < lo.y || p.y > hi.y) { return 0.0; }
return texture(tex, p).a;
}

void fragment() {
vec2 grid = vec2(max(1.0, hframes), max(1.0, vframes));
float fi = floor(frame_idx + 0.5);
vec2 cell = vec2(mod(fi, grid.x), floor(fi / grid.x));
vec2 lo = cell / grid;
vec2 hi = (cell + vec2(1.0)) / grid;
vec2 hp = TEXTURE_PIXEL_SIZE * 0.5;
vec2 luv = clamp((UV - lo) * grid, 0.0, 1.0);
float tail = pow(max(0.0001, 1.0 - luv.x), 1.65);
float wave = sin(TIME * swim_speed + phase - luv.x * wave_freq) * swim_amp * tail;
vec2 lwuv = vec2(luv.x, luv.y + wave);
vec2 wuv = lo + lwuv / grid;
vec4 col = (lwuv.y >= 0.0 && lwuv.y <= 1.0) ? texture(TEXTURE, wuv) : vec4(0.0);
float a = col.a;
if (a > 0.01) {
float rim = pow(max(0.0001, 1.0 - luv.y), 2.4);
float c = 0.5 + 0.5 * sin(luv.x * 16.0 + luv.y * 10.0 + TIME * 3.2 + phase);
col.rgb += vec3(0.65, 0.94, 1.0) * rim * (0.55 + 0.45 * c) * shimmer_strength * a;
col.rgb = mix(col.rgb, flash_color.rgb, flash_amount);
col *= v_mod;
} else if (outline_width > 0.01) {
vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
vec2 plo = lo + hp;
vec2 phi = hi - hp;
float na = max(
max(sample_cell(TEXTURE, wuv + vec2(px.x, 0.0), plo, phi), sample_cell(TEXTURE, wuv - vec2(px.x, 0.0), plo, phi)),
max(sample_cell(TEXTURE, wuv + vec2(0.0, px.y), plo, phi), sample_cell(TEXTURE, wuv - vec2(0.0, px.y), plo, phi))
);
if (na > 0.25) { col = vec4(outline_color.rgb, outline_color.a * na * v_mod.a); }
}
COLOR = col;
}
