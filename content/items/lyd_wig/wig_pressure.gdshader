shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float phase = 0.0;
uniform bool ground_wave = false;
uniform float wave_radius = 220.0;
varying vec2 local_position;

void vertex() {
    local_position = VERTEX;
}

void fragment() {
    vec4 tint = COLOR;
    vec3 color = vec3(1.0, 0.97, 0.78);
    float alpha = 0.0;
    if (ground_wave) {
        // Filled cel-shaded gusts share the flame's palette and sharp silhouettes.
        vec2 floor_position = local_position / vec2(1.0, 0.52);
        float distance = length(floor_position);
        float angle = atan(floor_position.y, floor_position.x);
        for (int i = 0; i < 2; i++) {
            // Both gusts finish by 0.89 s, before GROUND_DURATION hides the mesh.
            float delay = float(i) * 0.17;
            float t = clamp((phase - delay) / 0.72, 0.0, 1.0);
            float spread = 1.0 - pow(1.0 - t, 2.6);
            float radius = mix(15.0, wave_radius * (1.0 - float(i) * 0.16), spread);
            // Fixed, asymmetric tapered lobes move outward without orbiting the wearer.
            float sweep = angle + float(i) * 1.6;
            float lobe = max(0.0, sin(sweep * 2.0 + sin(sweep * 3.0) * 0.40) + 0.30);
            float bend = sin(sweep * 2.0 - 0.7) * 8.0 * spread;
            float front = distance - radius - bend;
            float width = pow(lobe, 0.8) * 16.0 * mix(1.0, 0.65, t);
            float edge = abs(front) - width;
            float shape = (1.0 - smoothstep(-0.7, 0.7, edge)) * smoothstep(0.0, 0.025, lobe);
            float envelope = smoothstep(0.0, 0.045, t) * (1.0 - smoothstep(0.20, 1.0, t));
            // Broad painted planes, not a glowing contour or translucent radial trails.
            float light_plane = 1.0 - smoothstep(-0.7, 0.7, front - width * 0.15);
            float ivory_cut = (1.0 - smoothstep(-0.7, 0.7, front + width * 0.45))
                * smoothstep(0.65, 0.75, lobe);
            vec3 plane = mix(vec3(1.0, 0.74, 0.16), vec3(1.0, 0.89, 0.42), light_plane);
            plane = mix(plane, vec3(1.0, 0.97, 0.81), ivory_cut);
            float coverage = shape * envelope * 0.94;
            color = mix(color, plane, shape * step(alpha, coverage));
            alpha = max(alpha, coverage);
        }
    } else {
        vec2 blast = local_position - vec2(0.0, -28.0);
        float angle = atan(blast.y, blast.x);
        float wedge = abs(fract((angle + 0.18) / 6.283185 * 8.0) - 0.5) * 2.0;
        float lobes = pow(max(0.0, 1.0 - wedge * 3.0), 1.3);
        float t = max(0.0, phase - 0.025);
        float radius = (28.0 + lobes * (73.0 + 20.0 * sin(angle * 3.0))) * (0.55 + t * 8.0);
        alpha = 1.0 - smoothstep(radius - 1.0, radius + 1.0, length(blast));
        alpha *= smoothstep(0.0, 0.02, phase) * (1.0 - smoothstep(0.065, 0.15, phase)) * 0.96;
    }
    COLOR = vec4(color, alpha) * tint;
}
