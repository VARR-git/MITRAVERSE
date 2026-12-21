shader_type sky;

// Procedural cloud sky. Colours are driven by TimeOfDayController.
uniform vec3 sky_top_color : source_color = vec3(0.24, 0.56, 0.88);
uniform vec3 sky_horizon_color : source_color = vec3(0.78, 0.87, 0.94);
uniform vec3 ground_horizon_color : source_color = vec3(0.70, 0.76, 0.82);
uniform vec3 ground_bottom_color : source_color = vec3(0.18, 0.20, 0.24);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 cloud_shadow_color : source_color = vec3(0.70, 0.77, 0.88);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.46;
uniform float cloud_scale = 2.8;
uniform float cloud_speed = 0.012;
uniform float cloud_opacity : hint_range(0.0, 1.0) = 0.94;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * value_noise(p);
		p = rot * p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 col;
	if (dir.y >= 0.0) {
		float up = clamp(dir.y, 0.0, 1.0);
		col = mix(sky_horizon_color, sky_top_color, pow(up, 0.55));

		if (LIGHT0_ENABLED) {
			float sun_dot = max(dot(dir, LIGHT0_DIRECTION), 0.0);
			col += LIGHT0_COLOR * LIGHT0_ENERGY * (pow(sun_dot, 900.0) * 3.0 + pow(sun_dot, 24.0) * 0.12);
		}

		// Project onto a flat cloud layer so the clouds recede toward the horizon.
		vec2 uv = dir.xz / (dir.y + 0.12) * cloud_scale;
		uv += TIME * cloud_speed * vec2(1.0, 0.35);
		float base = fbm(uv);
		float detail = fbm(uv * 2.4 + vec2(31.7, 12.9));
		float density = base + (detail - 0.5) * 0.20;
		float threshold = 1.0 - cloud_coverage;
		float cloud = smoothstep(threshold - 0.02, threshold + 0.22, density);
		float lit = smoothstep(threshold + 0.02, threshold + 0.36, density + (detail - 0.5) * 0.15);
		vec3 cloud_tone = mix(cloud_shadow_color, cloud_color, lit);
		cloud_tone = mix(cloud_tone, cloud_color, smoothstep(0.35, 0.95, up));
		float horizon_fade = smoothstep(0.0, 0.10, dir.y);
		col = mix(col, cloud_tone, cloud * horizon_fade * cloud_opacity);
	} else {
		col = mix(ground_horizon_color, ground_bottom_color, clamp(-dir.y * 2.2, 0.0, 1.0));
	}
	COLOR = col;
}
