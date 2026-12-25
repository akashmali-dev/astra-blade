shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float arena_radius = 11.5;
uniform vec3 sandstone_light : source_color = vec3(0.60, 0.44, 0.31);
uniform vec3 sandstone_dark : source_color = vec3(0.41, 0.28, 0.20);
uniform vec3 rangoli_saffron : source_color = vec3(0.85, 0.42, 0.10);
uniform vec3 rangoli_vermilion : source_color = vec3(0.68, 0.15, 0.13);
uniform vec3 rangoli_ivory : source_color = vec3(0.84, 0.76, 0.61);
uniform vec3 rangoli_teal : source_color = vec3(0.08, 0.45, 0.45);
uniform vec3 rangoli_gold : source_color = vec3(0.84, 0.62, 0.16);

varying vec3 local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos.xz;
	float r_norm = length(p) / arena_radius;
	float angle = atan(p.y, p.x);

	// Base carved sandstone with radial + concentric flagstone seams
	float ring_idx = floor(r_norm * 7.0);
	float seg_count = mix(8.0, 24.0, smoothstep(0.15, 0.95, r_norm));
	float seg_idx = floor(((angle + PI) / TAU) * seg_count);
	float tile_var = hash21(vec2(ring_idx, seg_idx)) - 0.5;

	float radial_seam = abs(fract(r_norm * 7.0) - 0.5);
	float angular_seam = abs(fract(((angle + PI) / TAU) * seg_count + 0.5 * mod(ring_idx, 2.0)) - 0.5);
	float seam_r = smoothstep(0.47, 0.495, radial_seam);
	float seam_a = smoothstep(0.475, 0.497, angular_seam) * step(0.14, r_norm);
	float seam = max(seam_r, seam_a);

	// Subtle grain variation for low-poly painted stone richness
	float grain = (hash21(floor(p * 6.0)) - 0.5) * 0.05;
	vec3 stone = mix(sandstone_dark, sandstone_light, clamp(0.58 + tile_var * 0.35 + grain - r_norm * 0.14, 0.0, 1.0));
	stone = mix(stone, sandstone_dark * 0.58, seam * 0.65);

	vec3 col = stone;
	float paint_rough = 0.86;

	// Center sacred lotus medallion (r: 0.0 - 0.25)
	float center_dot = 1.0 - smoothstep(0.055, 0.068, r_norm);
	float inner_ring_a = smoothstep(0.068, 0.075, r_norm) * (1.0 - smoothstep(0.092, 0.10, r_norm));
	col = mix(col, rangoli_ivory, inner_ring_a * 0.92);
	col = mix(col, rangoli_vermilion, center_dot * 0.92);
	col = mix(col, rangoli_gold, (1.0 - smoothstep(0.022, 0.032, r_norm)));

	// 8-petal inner lotus
	float petal8 = 0.10 + 0.11 * pow(abs(cos(angle * 4.0)), 0.72);
	float inner_lotus = smoothstep(0.095, 0.105, r_norm) * (1.0 - smoothstep(petal8 - 0.012, petal8, r_norm));
	float inner_lotus_edge = smoothstep(petal8 - 0.022, petal8 - 0.010, r_norm) * (1.0 - smoothstep(petal8 - 0.004, petal8 + 0.006, r_norm));
	col = mix(col, rangoli_saffron, inner_lotus * 0.88);
	col = mix(col, rangoli_ivory, inner_lotus_edge * 0.95);

	// Teal geometric star ring (r: 0.27 - 0.43)
	float teal_band = smoothstep(0.255, 0.268, r_norm) * (1.0 - smoothstep(0.325, 0.338, r_norm));
	float star_outer = 0.35 + 0.068 * abs(cos(angle * 6.0));
	float star_fill = smoothstep(0.325, 0.335, r_norm) * (1.0 - smoothstep(star_outer - 0.010, star_outer, r_norm));
	float star_edge = smoothstep(star_outer - 0.022, star_outer - 0.010, r_norm) * (1.0 - smoothstep(star_outer - 0.002, star_outer + 0.008, r_norm));
	col = mix(col, rangoli_teal, teal_band * 0.92);
	col = mix(col, rangoli_vermilion, star_fill * 0.85);
	col = mix(col, rangoli_gold, star_edge * 0.94);

	// White dot beads around r = 0.295
	float dot_angle = fract(((angle + PI) / TAU) * 24.0) - 0.5;
	float dot_dist = length(vec2((r_norm - 0.295) * 18.0, dot_angle * 1.4));
	float bead = 1.0 - smoothstep(0.24, 0.34, dot_dist);
	col = mix(col, rangoli_ivory, bead * 0.9);

	// Mid 16-petal rangoli mandala ring (r: 0.54 - 0.72)
	float ring_mid_in = smoothstep(0.515, 0.525, r_norm) * (1.0 - smoothstep(0.542, 0.552, r_norm));
	float petal16 = 0.55 + 0.145 * pow(abs(sin(angle * 8.0)), 0.65);
	float mid_petals = smoothstep(0.545, 0.555, r_norm) * (1.0 - smoothstep(petal16 - 0.012, petal16, r_norm));
	float mid_edge = smoothstep(petal16 - 0.022, petal16 - 0.010, r_norm) * (1.0 - smoothstep(petal16 - 0.002, petal16 + 0.008, r_norm));
	float alt_petal = step(0.0, sin(angle * 8.0));
	vec3 mid_col = mix(rangoli_teal, rangoli_saffron, alt_petal);
	col = mix(col, rangoli_ivory, ring_mid_in * 0.86);
	col = mix(col, mid_col, mid_petals * 0.86);
	col = mix(col, rangoli_ivory, mid_edge * 0.92);

	// Outer ceremonial border band (r: 0.80 - 0.94)
	float outer_teal = smoothstep(0.80, 0.812, r_norm) * (1.0 - smoothstep(0.905, 0.916, r_norm));
	float diamond_wave = 0.858 + 0.032 * (abs(fract(((angle + PI) / TAU) * 32.0) - 0.5) * 2.0 - 0.5);
	float chevron = 1.0 - smoothstep(0.009, 0.018, abs(r_norm - diamond_wave));
	float gold_rim_in = smoothstep(0.785, 0.794, r_norm) * (1.0 - smoothstep(0.804, 0.812, r_norm));
	float gold_rim_out = smoothstep(0.908, 0.917, r_norm) * (1.0 - smoothstep(0.930, 0.940, r_norm));
	float rim_dark = smoothstep(0.940, 0.955, r_norm);

	col = mix(col, rangoli_teal, outer_teal * 0.9);
	col = mix(col, rangoli_gold, chevron * outer_teal * 0.92);
	col = mix(col, rangoli_saffron, gold_rim_in * 0.92);
	col = mix(col, rangoli_ivory, gold_rim_out * 0.90);
	col = mix(col, sandstone_dark * 0.78, rim_dark * 0.78);

	// Soft stone groove wear across painted areas so pigment looks inlaid in stone
	col = mix(col, stone * 0.72, seam * 0.28);

	ALBEDO = col;
	ROUGHNESS = paint_rough;
	METALLIC = 0.0;
}
