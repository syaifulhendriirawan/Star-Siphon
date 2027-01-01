shader_type canvas_item;

// 2D pseudo-sphere Earth shader for GL Compatibility (WebGL2).
// Driven strictly by GDScript-wrapped uniforms (alpha-feathered limb).

uniform float spin_phase = 0.0;
uniform float restoration : hint_range(0.0, 1.0) = 0.0;
uniform float strike_wave_progress : hint_range(0.0, 1.5) = 0.0;
uniform vec2 strike_origin_uv = vec2(0.5, 0.36);
uniform float strike_flash : hint_range(0.0, 1.0) = 0.0;
uniform float crystal_forest_active : hint_range(0.0, 1.0) = 0.0;
uniform float ion_aurora_active : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D earth_mask_tex : hint_default_white, repeat_enable, filter_linear;
uniform float use_earth_mask : hint_range(0.0, 1.0) = 0.0;

uniform vec4 rock_dark_color : source_color = vec4(0.09, 0.11, 0.15, 1.0);
uniform vec4 rock_light_color : source_color = vec4(0.24, 0.27, 0.33, 1.0);
uniform vec4 bio_primary_color : source_color = vec4(0.18, 0.92, 0.72, 1.0);
uniform vec4 bio_secondary_color : source_color = vec4(0.32, 0.76, 1.0, 1.0);
uniform vec4 atmo_color : source_color = vec4(0.28, 0.84, 1.0, 1.0);
uniform vec4 forest_primary_color : source_color = vec4(0.10, 0.94, 0.56, 1.0);
uniform vec4 forest_secondary_color : source_color = vec4(0.24, 1.0, 0.80, 1.0);
uniform vec4 aurora_primary_color : source_color = vec4(0.20, 0.95, 1.0, 1.0);
uniform vec4 aurora_secondary_color : source_color = vec4(0.90, 0.28, 0.96, 1.0);
uniform vec4 aurora_rim_color : source_color = vec4(0.86, 0.32, 0.96, 1.0);

float hash21(vec2 p) {
	vec2 q = fract(p * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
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

float fbm3(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	v += value_noise(p) * amp;
	p = p * 2.03 + vec2(17.1, 31.7);
	amp *= 0.5;
	v += value_noise(p) * amp;
	p = p * 2.07 + vec2(9.2, 13.4);
	amp *= 0.5;
	v += value_noise(p) * amp;
	return v;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.18;
	float r = length(p);
	// Soft outer atmospheric halo around the limb.
	float outer_halo = (1.0 - smoothstep(0.99, 1.09, r)) * smoothstep(0.90, 1.0, r);
	vec3 rim_rgb = mix(atmo_color.rgb, aurora_rim_color.rgb, ion_aurora_active * 0.42);
	vec3 halo_rgb = rim_rgb * mix(0.28, 0.85, restoration);
	float halo_alpha = outer_halo * mix(0.22, 0.60, restoration);

	if (r > 1.02) {
		COLOR = vec4(clamp(halo_rgb, 0.0, 1.0), clamp(halo_alpha, 0.0, 1.0));
	} else {
		float body_mask = 1.0 - smoothstep(0.985, 1.0, r);
		float z = sqrt(max(0.0, 1.0 - min(r * r, 1.0)));
		vec3 n = vec3(p, z);

		// Pseudo-spherical longitude/latitude wrapped without seams via cos/sin.
		float lon = atan(n.x, max(0.001, n.z)) + spin_phase;
		float lat = asin(clamp(n.y, -1.0, 1.0));
		vec2 surf = vec2(cos(lon) * 1.9 + sin(lon) * 0.85, lat * 2.1);

		float continents = fbm3(surf * 1.35 + vec2(2.4, -1.2));
		float craters = fbm3(surf * 4.2 + vec2(-3.1, 4.7));
		float micro_relief = fbm3(surf * 8.5 + vec2(1.7, -5.3));
		float veins = smoothstep(0.56, 0.78, fbm3(surf * 3.1 + vec2(6.5, 2.2)));
		if (use_earth_mask > 0.5) {
			vec2 eq_uv = vec2(lon / 6.2831853 + 0.5, lat / 3.1415926 + 0.5);
			float mask_val = texture(earth_mask_tex, eq_uv).r;
			float eroded_mask = mask_val + (craters - 0.5) * 0.24 + (micro_relief - 0.5) * 0.14;
			float land_shape = smoothstep(0.26, 0.62, eroded_mask);
			continents = mix(continents, land_shape * (0.58 + 0.42 * craters), 0.78 * use_earth_mask);
			veins = max(veins * 0.55, smoothstep(0.72, 0.92, mask_val) * use_earth_mask);
		}

		vec3 light_dir = normalize(vec3(-0.45, -0.35, 0.82));
		float ndl = clamp(dot(n, light_dir), 0.0, 1.0);
		float terminator = smoothstep(0.0, 0.55, ndl);
		float shade = mix(0.18, 1.0, terminator);

		float crater_tint = smoothstep(0.24, 0.78, continents * 0.62 + craters * 0.26 + micro_relief * 0.12);
		vec3 rock_rgb = mix(rock_dark_color.rgb, rock_light_color.rgb, crater_tint) * shade;
		// Faint dying volcanic/ash fissure glow on un-restored Earth for dramatic mood.
		float ember_fade = 1.0 - clamp(restoration * 2.2, 0.0, 1.0);
		rock_rgb += vec3(0.52, 0.16, 0.08) * smoothstep(0.68, 0.90, veins) * ember_fade * (0.35 + 0.65 * shade) * 0.55;

		// Visual curve ensures Strike 1 paints an unmistakable glowing sector on Earth.
		// Clamp pow() bases above 0.0 to avoid WebGL2/ANGLE NaN artifacts on mobile GPUs.
		float clamped_rest = clamp(restoration, 0.0, 1.0);
		float visual_rest = clamped_rest <= 0.0 ? 0.0 : pow(max(clamped_rest, 0.0001), 0.72);
		float dist_hit = length(UV - strike_origin_uv);
		float spread_radius = visual_rest * 0.92;
		float sector_mask = 1.0 - smoothstep(max(0.0, spread_radius - 0.14), spread_radius + 0.05, dist_hit);
		float bio_mask = clamp(sector_mask * (0.45 + 0.55 * veins) * step(0.001, clamped_rest), 0.0, 1.0);
		float global_vein = smoothstep(0.68, 0.92, veins) * visual_rest * 0.7;
		float glow_mask = clamp(max(bio_mask, global_vein), 0.0, 1.0);

		vec3 bio_rgb = mix(bio_primary_color.rgb, bio_secondary_color.rgb, craters * 0.35);
		vec3 forest_rgb = mix(forest_primary_color.rgb, forest_secondary_color.rgb, veins);
		bio_rgb = mix(bio_rgb, forest_rgb, crystal_forest_active * 0.72);
		vec3 surface_rgb = mix(rock_rgb, bio_rgb * (0.65 + 0.35 * shade), glow_mask);
		surface_rgb += forest_rgb * crystal_forest_active * veins * visual_rest * 0.24;

		float polar_band = smoothstep(0.30, 0.72, abs(n.y)) * (0.55 + 0.45 * sin(lon * 3.0 + n.y * 4.2));
		vec3 aurora_rgb = mix(aurora_primary_color.rgb, aurora_secondary_color.rgb, clamp(abs(n.y) * 1.15, 0.0, 1.0));
		surface_rgb += aurora_rgb * polar_band * ion_aurora_active * mix(0.25, 0.62, visual_rest);

		// Expanding mutation ring wave triggered during Beat 3.
		float wave_edge = strike_wave_progress * 0.88;
		float wave_active = step(0.005, strike_wave_progress) * (1.0 - smoothstep(1.0, 1.38, strike_wave_progress));
		float ring_band = 1.0 - smoothstep(0.015, 0.085, abs(dist_hit - wave_edge));
		surface_rgb += bio_secondary_color.rgb * ring_band * wave_active * 0.85;

		// Subtle WCAG-safe surface impact glow during Beat 3.
		float hit_spot = 1.0 - smoothstep(0.02, 0.28, dist_hit);
		surface_rgb = mix(surface_rgb, vec3(0.86, 0.98, 1.0), hit_spot * strike_flash * 0.55);

		// Fresnel atmospheric rim.
		float fresnel = pow(max(1.0 - clamp(n.z, 0.0, 1.0), 0.0001), 2.4);
		surface_rgb += rim_rgb * fresnel * mix(0.24, 0.72, visual_rest);

		vec3 final_rgb = clamp(mix(halo_rgb, surface_rgb, body_mask), 0.0, 1.0);
		float final_alpha = clamp(max(body_mask, halo_alpha), 0.0, 1.0);
		COLOR = vec4(final_rgb, final_alpha);
	}
}
