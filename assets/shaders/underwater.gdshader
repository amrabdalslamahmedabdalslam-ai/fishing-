shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.06, 0.58, 0.88, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.01, 0.13, 0.32, 1.0);
uniform float ray_intensity : hint_range(0.0, 0.5) = 0.22;
uniform float speed = 0.65;

void fragment() {
vec2 uv = UV;
float t = TIME * speed;
float depth = clamp((uv.y - 0.05) / 0.65, 0.0, 1.0);
vec3 col = mix(top_color.rgb, bottom_color.rgb, pow(max(0.0001, depth), 0.78));

float surf = exp(-depth * 7.5);
float ripple = sin(uv.x * 42.0 + t * 2.1) * cos(uv.x * 23.0 - t * 1.4);
col += vec3(0.45, 0.88, 1.0) * surf * (0.20 + 0.06 * ripple);

vec2 p = uv - vec2(0.45, -0.22);
float ang = atan(p.x, p.y);
float r1 = pow(max(0.0001, sin(ang * 24.0 + t * 0.45) * 0.5 + 0.5), 3.2);
float r2 = pow(max(0.0001, sin(ang * 42.0 - t * 0.32 + 1.7) * 0.5 + 0.5), 4.0);
float rays = (r1 * 0.65 + r2 * 0.45) * pow(max(0.0001, 1.0 - depth), 1.3);
col += vec3(0.70, 0.96, 1.0) * rays * ray_intensity * 1.45;

vec2 c_uv = uv * vec2(26.0, 16.0);
float c1 = sin(c_uv.x + sin(c_uv.y * 0.9 + t * 1.5) * 1.4 + t * 0.7);
float c2 = cos(c_uv.y * 1.15 - sin(c_uv.x * 0.8 - t * 1.2) * 1.4 - t * 0.5);
float caust = pow(max(0.0001, 0.5 + 0.5 * c1 * c2), 4.0);
col += vec3(0.55, 0.95, 1.0) * caust * (1.0 - depth * 0.75) * 0.11;

float vig = 1.0 - smoothstep(0.14, 0.62, distance(uv, vec2(0.40, 0.36)));
col *= mix(0.76, 1.04, vig);

COLOR = vec4(col, 1.0);
}
