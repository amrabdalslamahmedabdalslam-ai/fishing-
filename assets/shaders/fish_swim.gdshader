shader_type canvas_item;
uniform float swim_speed : hint_range(0.0, 30.0) = 0.0;
uniform float swim_amp : hint_range(0.0, 0.12) = 0.022;
uniform float wave_freq : hint_range(1.0, 12.0) = 5.5;
uniform float phase = 0.0;
uniform float shimmer_strength : hint_range(0.0, 0.6) = 0.20;
uniform float countershade : hint_range(0.0, 0.6) = 0.20;
uniform float sat_boost : hint_range(0.5, 1.6) = 1.12;
uniform float contrast_boost : hint_range(0.8, 1.5) = 1.07;
uniform float body_flex : hint_range(0.0, 0.08) = 0.014;
uniform float caustic_scale : hint_range(1.0, 30.0) = 14.0;
uniform float outline_width : hint_range(0.0, 4.0) = 0.55;
uniform vec4 outline_color : source_color = vec4(0.01, 0.09, 0.18, 0.45);
uniform float threat_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 threat_color : source_color = vec4(1.0, 0.28, 0.16, 0.85);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hframes = 1.0;
uniform float vframes = 1.0;
uniform float frame_idx = 0.0;
varying vec4 v_mod;
void vertex() { v_mod = COLOR; }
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
	vec2 luv = clamp((UV - lo) * grid, vec2(0.0), vec2(1.0));
	float sf = 0.82;
	if (grid.x * grid.y < 1.5) { sf = 1.0; }
	float tail = pow(max(0.0001, 1.0 - luv.x), 1.55);
	float ang = TIME * swim_speed + phase - luv.x * wave_freq;
	vec2 lwuv = vec2(luv.x + sin(ang * 2.0) * body_flex * 0.14 * sf * tail, luv.y + sin(ang) * swim_amp * sf * tail);
	vec2 wuv = lo + lwuv / grid;
	vec4 col = vec4(0.0);
	if (lwuv.x >= 0.0 && lwuv.x <= 1.0 && lwuv.y >= 0.0 && lwuv.y <= 1.0) {
		col = texture(TEXTURE, wuv);
	}
	if (col.a > 0.01) {
		float dorsal = 1.0 - smoothstep(0.06, 0.62, luv.y);
		float belly = smoothstep(0.46, 0.94, luv.y);
		float c1 = 0.5 + 0.5 * sin(luv.x * caustic_scale + luv.y * 8.0 + TIME * 2.6 + phase);
		float c2 = 0.5 + 0.5 * cos(luv.x * (caustic_scale * 0.65) - luv.y * 12.0 + TIME * 1.9 - phase * 0.7);
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		col.rgb = mix(vec3(luma), col.rgb, sat_boost);
		col.rgb = clamp((col.rgb - vec3(0.5)) * contrast_boost + vec3(0.5), vec3(0.0), vec3(1.0));
		col.rgb *= mix(1.0, 0.88, dorsal * countershade);
		col.rgb += vec3(0.07, 0.20, 0.26) * belly * countershade * 0.65;
		col.rgb += vec3(0.58, 0.90, 1.0) * dorsal * (0.32 + 0.95 * c1 * c2) * shimmer_strength * col.a;
		col.rgb = mix(col.rgb, threat_color.rgb, threat_amount * 0.14);
		col.rgb = mix(col.rgb, flash_color.rgb, flash_amount);
		col *= v_mod;
	} else if (outline_width + threat_amount > 0.01) {
		vec2 px = TEXTURE_PIXEL_SIZE * (outline_width + threat_amount * 1.5);
		vec2 plo = lo + hp;
		vec2 phi = hi - hp;
		float na = max(max(sample_cell(TEXTURE, wuv + vec2(px.x, 0.0), plo, phi), sample_cell(TEXTURE, wuv - vec2(px.x, 0.0), plo, phi)), max(sample_cell(TEXTURE, wuv + vec2(0.0, px.y), plo, phi), sample_cell(TEXTURE, wuv - vec2(0.0, px.y), plo, phi)));
		if (na > 0.22) {
			col = vec4(mix(outline_color.rgb, threat_color.rgb, threat_amount), mix(outline_color.a, threat_color.a, threat_amount) * na * v_mod.a);
		}
	}
	COLOR = col;
}
