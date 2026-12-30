shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.06, 0.58, 0.88, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.01, 0.13, 0.32, 1.0);
uniform float ray_intensity : hint_range(0.0, 0.5) = 0.14;
uniform float speed = 0.65;

void fragment() {
	vec2 uv = UV;
	vec4 base = mix(top_color, bottom_color, uv.y);
	float t = TIME * speed;
	float ray1 = sin((uv.x * 9.0 + uv.y * 2.2) + t) * 0.5 + 0.5;
	float ray2 = sin((uv.x * 15.0 - uv.y * 3.0) - t * 0.8) * 0.5 + 0.5;
	float rays = pow(ray1 * ray2, 2.2) * (1.0 - uv.y * 0.85);
	float caustics = sin(uv.x * 28.0 + sin(uv.y * 18.0 + t * 2.0)) * 0.025 * (1.0 - uv.y);
	COLOR = base + vec4(0.75, 0.96, 1.0, 0.0) * (rays * ray_intensity + max(0.0, caustics));
	COLOR.a = 1.0;
}
