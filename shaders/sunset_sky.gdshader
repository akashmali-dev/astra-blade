shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.11, 0.10, 0.27);
uniform vec3 mid_sky_color : source_color = vec3(0.56, 0.24, 0.36);
uniform vec3 horizon_color : source_color = vec3(0.98, 0.56, 0.27);
uniform vec3 ground_color : source_color = vec3(0.18, 0.11, 0.16);
uniform vec3 sun_color : source_color = vec3(1.0, 0.87, 0.55);
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.48, 0.20);
uniform vec3 sun_direction = vec3(-0.32, 0.18, -0.93);
uniform float sun_size : hint_range(0.01, 0.12) = 0.045;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = clamp(dir.y, -1.0, 1.0);

	vec3 col;
	if (y >= 0.0) {
		float t_low = smoothstep(0.0, 0.26, y);
		float t_high = smoothstep(0.20, 0.82, y);
		col = mix(horizon_color, mid_sky_color, t_low);
		col = mix(col, zenith_color, t_high);

		// Subtle stylized dusk bands (cheap trig, zero texture fetch)
		float band = sin(dir.y * 28.0 + dir.x * 4.5 + dir.z * 3.0) * 0.5 + 0.5;
		float band_mask = smoothstep(0.06, 0.18, y) * (1.0 - smoothstep(0.32, 0.55, y));
		col += vec3(0.14, 0.07, 0.03) * smoothstep(0.62, 0.92, band) * band_mask * 0.45;
	} else {
		float t_ground = smoothstep(0.0, -0.35, y);
		col = mix(horizon_color * 0.72, ground_color, t_ground);
	}

	// Warm sunset sun disc and halo
	vec3 sdir = normalize(sun_direction);
	float cos_angle = max(dot(dir, sdir), 0.0);
	float halo = pow(cos_angle, 7.0) * 0.42;
	float corona = pow(cos_angle, 48.0) * 0.75;
	float disc = smoothstep(cos(sun_size * 1.15), cos(sun_size * 0.72), cos_angle);

	col += sun_glow_color * (halo + corona);
	col = mix(col, sun_color * 1.25, disc * step(-0.04, y));

	// Extra warm horizon scatter band
	float hglow = exp(-abs(y) * 9.0) * 0.20;
	col += vec3(1.0, 0.52, 0.22) * hglow;

	COLOR = col;
}
