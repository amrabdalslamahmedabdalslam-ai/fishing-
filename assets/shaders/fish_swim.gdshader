shader_type canvas_item;

uniform float swim_speed : hint_range(1.0, 30.0) = 9.0;
uniform float swim_amp : hint_range(0.0, 0.12) = 0.045;
uniform float wave_freq : hint_range(1.0, 12.0) = 5.5;
uniform float phase = 0.0;
uniform float shimmer_strength : hint_range(0.0, 0.5) = 0.14;
uniform float outline_width : hint_range(0.0, 4.0) = 1.6;
uniform vec4 outline_color : source_color = vec4(0.02, 0.12, 0.22, 0.65);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec4 v_mod;

void vertex() {
v_mod = COLOR;
}

float sample_alpha(sampler2D tex, vec2 p) {
if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
return 0.0;
}
return texture(tex, p).a;
}

void fragment() {
float tail_factor = pow(max(0.0001, 1.0 - UV.x), 1.65);
float t = TIME * swim_speed + phase;
float wave = sin(t - UV.x * wave_freq) * swim_amp * tail_factor;
vec2 wuv = vec2(UV.x, UV.y + wave);

vec4 col = vec4(0.0);
if (wuv.x >= 0.0 && wuv.x <= 1.0 && wuv.y >= 0.0 && wuv.y <= 1.0) {
col = texture(TEXTURE, wuv);
}

float a = col.a;
if (a > 0.01) {
float top_rim = pow(max(0.0001, 1.0 - UV.y), 2.4);
float caustic = 0.5 + 0.5 * sin(UV.x * 16.0 + UV.y * 10.0 + TIME * 3.2 + phase);
float wet = top_rim * (0.55 + 0.45 * caustic) * shimmer_strength;
col.rgb += vec3(0.65, 0.94, 1.0) * wet * a;
col.rgb = mix(col.rgb, flash_color.rgb, flash_amount);
col *= v_mod;
} else if (outline_width > 0.01) {
vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
float na = max(
max(sample_alpha(TEXTURE, wuv + vec2(px.x, 0.0)), sample_alpha(TEXTURE, wuv - vec2(px.x, 0.0))),
max(sample_alpha(TEXTURE, wuv + vec2(0.0, px.y)), sample_alpha(TEXTURE, wuv - vec2(0.0, px.y)))
);
if (na > 0.25) {
col = vec4(outline_color.rgb, outline_color.a * na * v_mod.a);
}
}

COLOR = col;
}
