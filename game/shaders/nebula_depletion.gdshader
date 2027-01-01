shader_type canvas_item;

// Nebula Depletion backdrop shader for GL Compatibility (WebGL2).
// Uses Interleaved Gradient Noise (IGN) dithering to prevent 8-bit gradient banding.

uniform float depletion : hint_range(0.0, 1.0) = 0.0;
uniform float drift_phase = 0.0;
uniform sampler2D nebula_tex : hint_default_white, repeat_enable, filter_linear;
uniform float use_nebula_tex : hint_range(0.0, 1.0) = 0.0;

uniform vec4 deep_color : source_color = vec4(0.02, 0.03, 0.07, 1.0);
uniform vec4 nebula_a_color : source_color = vec4(0.11, 0.24, 0.42, 1.0);
uniform vec4 nebula_b_color : source_color = vec4(0.24, 0.12, 0.36, 1.0);
uniform vec4 depleted_color : source_color = vec4(0.035, 0.04, 0.065, 1.0);

float hash21(vec2 p) {
	vec2 q = fract(p * vec2(127.1, 311.7));
	q += dot(q, q + 19.19);
	return fract(q.x * q.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 drift = vec2(cos(drift_phase) * 0.16, sin(drift_phase) * 0.10);
	vec2 uv_a = UV * 2.4 + drift;
	vec2 uv_b = UV * 3.7 - drift * 0.7 + vec2(3.4, 1.8);

	float cloud_a = value_noise(uv_a) * 0.65 + value_noise(uv_a * 2.05) * 0.35;
	float cloud_b = value_noise(uv_b) * 0.60 + value_noise(uv_b * 2.15) * 0.40;
	float lobe_a = smoothstep(0.32, 0.85, cloud_a);
	float lobe_b = smoothstep(0.38, 0.88, cloud_b);

	vec3 rich_rgb = deep_color.rgb;
	rich_rgb = mix(rich_rgb, nebula_a_color.rgb, lobe_a * 0.72);
	rich_rgb = mix(rich_rgb, nebula_b_color.rgb, lobe_b * 0.56);
	if (use_nebula_tex > 0.5) {
		vec2 tex_uv = UV + drift * 0.06;
		vec3 painted = texture(nebula_tex, tex_uv).rgb;
		rich_rgb = mix(rich_rgb, painted, 0.88 * use_nebula_tex);
	}

	float vig = 1.0 - smoothstep(0.28, 0.86, length(UV - vec2(0.5)));
	rich_rgb *= mix(0.62, 1.08, vig);

	// Deplete clouds smoothly toward cool ash-indigo for contrast against Earth.
	float d = clamp(depletion, 0.0, 1.0);
	float dim_factor = mix(1.0, 0.24, d);
	vec3 dimmed_rgb = mix(rich_rgb * dim_factor, depleted_color.rgb, d * 0.68);

	// Subtle procedural star glints only when painted nebula texture is disabled.
	if (use_nebula_tex <= 0.5) {
		vec2 star_cell = floor(UV * vec2(84.0, 48.0));
		float star_seed = hash21(star_cell);
		vec2 cell_uv = fract(UV * vec2(84.0, 48.0)) - vec2(0.5);
		float star_dot = (1.0 - smoothstep(0.06, 0.20, length(cell_uv))) * step(0.962, star_seed);
		dimmed_rgb += vec3(0.75, 0.86, 1.0) * star_dot * mix(0.55, 0.26, d);
	}

	// Interleaved Gradient Noise dithering prevents 8-bit WebGL2 dark banding.
	float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	dimmed_rgb = clamp(dimmed_rgb + vec3(ign / 255.0), 0.0, 1.0);
	COLOR = vec4(dimmed_rgb, 1.0);
}
