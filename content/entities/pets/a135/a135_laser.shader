shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age = 0.0;
uniform float beam_length = 1600.0;

void fragment() {
    float x = UV.x * beam_length;
    float y = abs(UV.y * 2.0 - 1.0);
    float edge_fade = 1.0 - smoothstep(0.82, 1.0, y);

    float ignition = smoothstep(0.0, 0.022, age);
    float decay = 1.0 - smoothstep(0.10, 0.30, age);
    float envelope = ignition * decay;
    float flash_boost = exp(-age * 24.0);

    float start_cap = smoothstep(0.0, 14.0, x);
    float end_taper = 1.0 - smoothstep(0.88, 1.0, UV.x);
    float muzzle_flare = exp(-x * 0.016) * (0.60 + flash_boost * 0.85);

    float width_pinch = mix(1.18, 0.24, smoothstep(0.03, 0.30, age));
    float yn = y / width_pinch;

    float flow_a = 0.5 + 0.5 * sin(x * 0.022 - age * 108.0);
    float flow_b = 0.5 + 0.5 * sin(x * 0.041 - age * 76.0 + 1.4);
    float surge = 0.80 + 0.24 * (flow_a * flow_a) + 0.12 * flow_b;
    float micro_ripple = 1.0 + sin(x * 0.048 - age * 86.0) * 0.06;

    float core = exp(-yn * yn * 210.0 * micro_ripple) * (1.20 + flash_boost * 0.55);
    float inner_sheath = exp(-yn * yn * 28.0) * surge * 0.92;
    float mid_glow = exp(-yn * yn * 11.0) * (0.42 + 0.18 * flow_a);
    float outer_halo = exp(-y * y * 7.5) * (0.34 + muzzle_flare * 0.30);

    float muzzle_glow = exp(-y * y * 14.0) * muzzle_flare * 0.82;

    vec3 color = vec3(0.06, 0.56, 1.0) * (outer_halo + mid_glow * 0.65);
    color += vec3(0.24, 0.90, 1.0) * (inner_sheath + mid_glow * 0.45);
    color += vec3(0.96, 1.0, 1.0) * (core + muzzle_glow);

    float alpha = clamp(core + inner_sheath + mid_glow + outer_halo + muzzle_glow, 0.0, 1.0);
    COLOR = vec4(color, alpha * start_cap * end_taper * edge_fade * envelope);
}
