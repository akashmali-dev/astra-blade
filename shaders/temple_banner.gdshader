shader_type spatial;
render_mode cull_disabled, diffuse_burley;

void vertex() {
	// UV.y = 0 attached top edge, 1 hanging tip; UV.x = phase seed
	float hang = UV.y;
	float phase = UV.x * 9.31;
	float wave = sin(TIME * 2.4 + phase + hang * 2.2) * 0.14 + sin(TIME * 4.1 + phase * 1.7) * 0.05;
	VERTEX.z += wave * hang;
	VERTEX.x += cos(TIME * 1.8 + phase) * 0.05 * hang;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
}
