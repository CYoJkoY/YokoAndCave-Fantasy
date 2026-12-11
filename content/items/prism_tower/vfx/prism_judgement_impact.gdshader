shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float progress = 0.0;
uniform float seed = 0.0;

vec3 spectrum(float t) {
    return 0.56 + 0.44 * cos(6.283185 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float angle = atan(p.y, p.x);
    float around = angle / 6.283185;

    float t = clamp(progress, 0.0, 1.0);
    float open = 1.0 - pow(1.0 - t, 3.0);
    float fade = pow(1.0 - t, 1.45);
    float flash = exp(-t * 10.0);

    float front = 0.12 + open * 0.74;
    float split = 0.024 + open * 0.036;
    float wave_r = exp(-pow((r - (front + split)) / 0.028, 2.0));
    float wave_g = exp(-pow((r - front) / 0.024, 2.0));
    float wave_b = exp(-pow((r - (front - split)) / 0.028, 2.0));
    float halo = exp(-pow((r - front) / 0.10, 2.0)) * 0.36;
    vec3 chroma_wave = vec3(wave_r * 1.15, wave_g * 1.02, wave_b * 1.22);

    float echo_r = front * 0.62;
    float echo = exp(-pow((r - echo_r) / 0.030, 2.0)) * 0.48;

    vec2 q = vec2(p.x * 0.707106 - p.y * 0.707106, p.x * 0.707106 + p.y * 0.707106);
    float cross_rays = exp(-p.x * p.x * 580.0 - p.y * p.y * 3.8) + exp(-p.y * p.y * 580.0 - p.x * p.x * 3.8);
    float diag_rays = (exp(-q.x * q.x * 680.0 - q.y * q.y * 7.0) + exp(-q.y * q.y * 680.0 - q.x * q.x * 7.0)) * 0.62;
    float rays = (cross_rays + diag_rays) * (1.0 - smoothstep(0.06, 0.85, t));

    vec3 spec = spectrum(around - t * 0.55 + seed);
    vec3 color = chroma_wave * fade * 1.15;
    color += spec * (halo + echo) * fade;
    color += mix(spec, vec3(1.0, 0.99, 0.94), 0.68) * rays * 1.2;
    color += vec3(1.0, 0.99, 0.92) * exp(-r * r * 16.0) * flash * 1.65;

    float edge = 1.0 - smoothstep(0.84, 1.0, r);
    float alpha = clamp((max(wave_r, max(wave_g, wave_b)) + halo + echo + rays * 0.8 + exp(-r * r * 14.0) * flash) * fade * 1.2 + flash * 0.45, 0.0, 1.0) * edge;
    COLOR = vec4(color * edge, alpha) * COLOR;
}
