shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 col_core : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform vec4 col_edge : source_color = vec4(0.9, 0.3, 0.05, 1.0);
uniform float speed = 3.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float along = UV.y;
	float n = noise(vec2(UV.x * 6.0, along * 4.0 + TIME * speed)) * 0.6
		+ noise(vec2(UV.x * 14.0, along * 9.0 + TIME * speed * 1.7)) * 0.4;
	float body = smoothstep(0.0, 0.25, along) * (1.0 - smoothstep(0.45, 1.0, along + n * 0.35));
	float fres = abs(dot(NORMAL, VIEW));
	float a = body * pow(fres, 1.5) * (0.55 + n * 0.7);
	ALBEDO = mix(col_edge.rgb, col_core.rgb, body * n);
	ALPHA = clamp(a, 0.0, 1.0);
}
