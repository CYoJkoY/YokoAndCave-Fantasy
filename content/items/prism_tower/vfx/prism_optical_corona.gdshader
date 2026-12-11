shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float phase = 0.0;
uniform float progress = 0.0;

vec3 spectrum(float t) {
    return 0.56 + 0.44 * cos(6.283185 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float angle = atan(p.y, p.x);
    float around = angle / 6.283185;

    float t = clamp(progress, 0.0, 1.0);
    float edge = 1.0 - smoothstep(0.80, 1.0, r);

    float lens_r = mix(0.76, 0.24, smoothstep(0.0, 0.86, t));
    float arc_mod = 0.45 + 0.55 * pow(0.5 + 0.5 * cos(angle * 2.0 - phase * 6.5), 1.8);
    float ring_r = exp(-pow((r - (lens_r + 0.032)) / 0.026, 2.0));
    float ring_g = exp(-pow((r - lens_r) / 0.022, 2.0));
    float ring_b = exp(-pow((r - (lens_r - 0.032)) / 0.026, 2.0));
    vec3 lens_caustic = vec3(ring_r * 1.1, ring_g * 1.0, ring_b * 1.15) * arc_mod;

    float h_flare = exp(-p.y * p.y * 420.0 - p.x * p.x * 2.6);
    vec2 q = vec2(p.x * 0.866 - p.y * 0.5, p.x * 0.5 + p.y * 0.866);
    float d_flare = (exp(-q.y * q.y * 520.0 - q.x * q.x * 5.2) + exp(-q.x * q.x * 520.0 - q.y * q.y * 5.2)) * 0.55;

    float peak = exp(-pow((t - 0.84) / 0.16, 2.0));
    float fan = pow(0.5 + 0.5 * cos(angle * 6.0 + phase * 3.0), 3.0) * exp(-r * 2.6);
    float core = exp(-r * r * 18.0);

    float env = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.84, 1.0, t));
    env = max(env, peak * 0.85);

    vec3 spec = spectrum(around - phase * 0.5 + r * 0.4);
    vec3 color = lens_caustic * (0.75 + peak * 0.65);
    color += mix(spec, vec3(1.0, 0.98, 0.92), 0.58) * (h_flare * (0.65 + peak * 0.9) + d_flare * (0.45 + peak * 0.7));
    color += spec * fan * (0.45 + peak * 0.85);
    color += vec3(1.0, 0.98, 0.90) * core * (0.45 + peak * 1.1);

    float alpha = (max(ring_r, max(ring_g, ring_b)) * arc_mod + h_flare + d_flare * 0.6 + fan * 0.6 + core) * env * edge;
    COLOR = vec4(color * edge, clamp(alpha, 0.0, 1.0)) * COLOR;
}
