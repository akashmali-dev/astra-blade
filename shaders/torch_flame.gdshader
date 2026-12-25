shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 core_color : source_color = vec3(1.0, 0.95, 0.65);
uniform vec3 mid_color : source_color = vec3(1.0, 0.56, 0.14);
uniform vec3 tip_color : source_color = vec3(0.86, 0.20, 0.06);

void vertex() {
	// UV.x stores per-flame phase offset; UV.y is 0 at base, 1 at tip
	float h = UV.y;
	float phase = UV.x * 12.73;
	float t = TIME * 7.5 + phase;
	float sway_x = sin(t) * 0.09 + sin(t * 2.3 + 1.1) * 0.04;
	float sway_z = cos(t * 0.87 + 0.5) * 0.07;
	float stretch = sin(t * 1.9 + 0.3) * 0.16 + sin(t * 3.7) * 0.07;
	VERTEX.x += sway_x * h * h;
	VERTEX.z += sway_z * h * h;
	VERTEX.y += stretch * h;
}

void fragment() {
	float h = clamp(UV.y, 0.0, 1.0);
	float pulse = 0.92 + 0.10 * sin(TIME * 11.0 + UV.x * 15.0);
	vec3 col = mix(core_color, mid_color, smoothstep(0.05, 0.52, h));
	col = mix(col, tip_color, smoothstep(0.55, 1.0, h));
	ALBEDO = col * 1.55 * pulse;
}
