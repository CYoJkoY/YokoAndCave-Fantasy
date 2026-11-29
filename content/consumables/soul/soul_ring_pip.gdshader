shader_type canvas_item;

uniform float progress = 1.0;
uniform float is_draining = 1.0;
uniform float is_max = 0.0;
uniform float pop_amount = 0.0;
uniform float has_number = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float dist = length(p);
	float ring_r = 0.34;
	float half_w = 0.068;
	float border_w = half_w + 0.036;
	float aa = 0.018;

	float inner_disc = (1.0 - smoothstep(ring_r - half_w - aa, ring_r - half_w + aa, dist)) * (0.14 + 0.24 * has_number);

	float track_mask = (1.0 - smoothstep(border_w - aa, border_w + aa, abs(dist - ring_r)));
	float ring_mask = (1.0 - smoothstep(half_w - aa, half_w + aa, abs(dist - ring_r)));

	float ang = atan(-p.x, -p.y);
	float filled_val = (ang < 0.0 ? ang + 6.28318530718 : ang) / 6.28318530718;
	float prog = clamp(progress, 0.0, 1.0);
	float arc_mask = prog >= 0.999 ? 1.0 : (1.0 - smoothstep(prog - 0.02, prog + 0.02, filled_val));

	float aura_dist = (dist - ring_r) / 0.11;
	float aura = exp(-aura_dist * aura_dist) * arc_mask * (0.24 + 0.16 * is_max + 0.24 * pop_amount);

	vec3 rim_col = vec3(0.05, 0.08, 0.18);
	vec3 empty_track_col = vec3(0.14, 0.26, 0.42);
	vec3 cyan_col = mix(vec3(0.32, 0.86, 1.0), vec3(0.86, 0.99, 1.0), 0.35 + 0.35 * is_max + 0.30 * pop_amount);

	float tip_dist = abs(filled_val - prog);
	float tip_glow = (prog > 0.02 && prog < 0.98) ? exp(-pow(tip_dist / 0.04, 2.0)) : 0.0;
	cyan_col = mix(cyan_col, vec3(1.0, 1.0, 1.0), tip_glow * 0.78);

	float fill_alpha = ring_mask * arc_mask;
	float track_alpha = track_mask * 0.78;
	vec3 base_col = mix(rim_col, empty_track_col, ring_mask * 0.36);
	vec3 final_rgb = mix(base_col, cyan_col, clamp(fill_alpha + aura * 0.7, 0.0, 1.0));
	float final_alpha = clamp(max(max(track_alpha, fill_alpha), inner_disc) + aura, 0.0, 1.0);

	float low_pulse = (is_draining > 0.5 && prog < 0.25) ? (0.76 + 0.24 * sin(TIME * 14.0)) : 1.0;

	COLOR = vec4(final_rgb, final_alpha * low_pulse) * COLOR;
}
