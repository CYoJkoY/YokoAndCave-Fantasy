shader_type canvas_item;
render_mode unshaded;

uniform vec4 center_tint : hint_color = vec4(0.16, 0.13, 0.24, 0.78);
uniform vec4 edge_tint : hint_color = vec4(0.02, 0.018, 0.032, 0.92);
uniform vec4 halo_tint : hint_color = vec4(0.45, 0.36, 0.62, 0.14);

void fragment() {
    vec2 centered = (UV - vec2(0.5, 0.46)) * vec2(1.18, 1.0);
    float dist = length(centered);
    float vignette = smoothstep(0.18, 0.95, dist);
    vec4 base = mix(center_tint, edge_tint, vignette);

    float pulse = 0.88 + 0.12 * sin(TIME * 1.15);
    float halo = 1.0 - smoothstep(0.0, 0.68, length((UV - vec2(0.5, 0.36)) * vec2(0.9, 1.25)));
    vec3 rgb = base.rgb + halo_tint.rgb * (halo * halo_tint.a * pulse);

    COLOR = vec4(rgb, base.a);
}
