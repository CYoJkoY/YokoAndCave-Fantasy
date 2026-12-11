shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float phase = 0.0;
uniform float progress = 0.0;
uniform float beam_length = 260.0;
uniform float tint_shift = 0.0;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float y = (UV.y - 0.5) * 2.0;

    float ends = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.90, 1.0, UV.x));
    float sway = sin(UV.x * 9.4247 - phase * 16.3636 + tint_shift * 6.2831) * 0.08 * ends;
    float cy = y + sway;

    float core = exp(-cy * cy * 175.0);
    float sheath = exp(-cy * cy * 29.0);
    float halo = exp(-cy * cy * 7.0) * 0.28;

    float surge_a = exp(-pow(fract(UV.x * 1.4 - phase * 3.4545 + tint_shift) - 0.5, 2.0) * 42.0);
    float surge_b = exp(-pow((UV.x - clamp(progress * 1.25, 0.0, 1.0)) / 0.14, 2.0));

    vec3 spectrum = 0.58 + 0.42 * cos(6.283185 * (UV.x * 0.55 - phase * 0.4545 + tint_shift + vec3(0.0, 0.33, 0.67)));
    vec3 gold = vec3(1.0, 0.92, 0.58);
    vec3 body = mix(gold, spectrum, 0.62);

    float env = smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.72, 1.0, progress));
    vec3 color = body * (halo + sheath * (0.65 + surge_a * 0.55));
    color += mix(body, vec3(1.0), 0.72) * (core * (0.75 + surge_a * 0.6 + surge_b * 0.85));

    float alpha = (halo + sheath * 0.75 + core + surge_b * sheath * 0.65) * tex.a * ends * env;
    COLOR = vec4(color, clamp(alpha, 0.0, 1.0)) * COLOR;
}
