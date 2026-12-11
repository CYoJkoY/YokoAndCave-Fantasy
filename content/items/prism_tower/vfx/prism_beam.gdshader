shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float phase = 0.0;
uniform float fade = 1.0;
uniform float beam_length = 320.0;
uniform float travel_time = 0.038;
uniform float prism_mix = 1.0;
uniform vec4 beam_tint : hint_color = vec4(1.0, 0.94, 0.68, 1.0);

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    float y = (UV.y - 0.5) * 2.0;
    float ay = abs(y);

    float head = phase / max(0.005, travel_time);
    float reach = 1.0 - smoothstep(head - 0.06, head + 0.02, UV.x);
    float head_delta = (UV.x - head) / 0.075;
    float leading_tip = exp(-head_delta * head_delta) * step(head, 1.15);

    float end_taper = smoothstep(0.0, 0.04, UV.x) * (1.0 - smoothstep(0.95, 1.0, UV.x));
    float width_mod = mix(0.75, 1.0, smoothstep(0.0, 0.12, UV.x)) * mix(1.0, 0.65, smoothstep(0.88, 1.0, UV.x));
    float cy = y / max(0.15, width_mod);

    float core = exp(-cy * cy * 225.0);
    float sheath = exp(-cy * cy * 36.0);
    float halo = exp(-cy * cy * 8.0) * 0.34;

    float flow = UV.x * beam_length * 0.032 - phase * 48.0;
    float shimmer = 0.84 + 0.16 * sin(flow + UV.y * 16.0);
    float wave_a = sin(UV.x * beam_length * 0.028 - phase * 36.0) * 0.15;
    float wave_b = sin(UV.x * beam_length * 0.022 - phase * 28.0 + 2.4) * 0.19;
    float thread_a = exp(-pow((cy - wave_a) * 27.0, 2.0)) * 0.36 * end_taper;
    float thread_b = exp(-pow((cy + wave_b) * 31.0, 2.0)) * 0.28 * end_taper;

    vec3 spectrum = 0.56 + 0.44 * cos(6.283185 * (y * 1.45 + UV.x * 0.22 - phase * 0.42 + vec3(0.0, 0.33, 0.67)));
    vec3 body_color = mix(beam_tint.rgb, spectrum, prism_mix * clamp(0.35 + ay * 1.1, 0.0, 1.0));

    vec3 color = body_color * (halo + sheath * shimmer * 0.88);
    color += mix(spectrum, vec3(1.0), 0.35) * (thread_a + thread_b) * (0.45 + prism_mix * 0.55);
    color = mix(color, vec3(1.0, 0.99, 0.95), clamp(core + leading_tip * 0.65, 0.0, 1.0));

    float alpha = (halo + sheath * 0.76 + core + (thread_a + thread_b) * 0.38 + leading_tip * 0.48 * sheath);
    alpha *= tex.a * reach * pow(clamp(fade, 0.0, 1.0), 1.15);
    COLOR = vec4(color * (0.95 + core * 0.4 + leading_tip * 0.5), clamp(alpha, 0.0, 1.0)) * COLOR;
}
