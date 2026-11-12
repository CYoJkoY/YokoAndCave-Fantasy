shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age = 0.0;

void fragment() {
    float across = abs(UV.y * 2.0 - 1.0);
    float halo = exp(-across * across * 5.0) * (1.0 - smoothstep(0.75, 1.0, across));
    float core = 1.0 - smoothstep(0.12, 0.34, across);
    float travel = pow(max(0.0, sin(UV.x * 110.0 - age * 65.0)), 14.0);
    float glint = travel * (1.0 - smoothstep(0.3, 0.75, across));
    float ends = smoothstep(0.0, 0.018, UV.x) * (1.0 - smoothstep(0.982, 1.0, UV.x));
    vec3 gold = vec3(1.0, 0.65, 0.15);
    vec3 light = mix(gold, vec3(1.0, 0.98, 0.85), core);
    COLOR = vec4(light + glint * 0.22, (halo * 0.34 + core * 0.65 + glint * 0.16) * ends);
}
