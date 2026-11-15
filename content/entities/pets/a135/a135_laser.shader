shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age = 0.0;
uniform float beam_length = 1600.0;

void fragment() {
    float y = abs(UV.y * 2.0 - 1.0);
    float start = smoothstep(0.0, 0.007, UV.x);
    float end = 1.0 - smoothstep(0.92, 1.0, UV.x);
    float envelope = smoothstep(0.0, 0.025, age) * (1.0 - smoothstep(0.11, 0.30, age));
    float pulse = 0.90 + sin(UV.x * beam_length * 0.055 - age * 85.0) * 0.10;
    float core = exp(-y * y * 180.0);
    float sheath = exp(-y * y * 16.0) * pulse;
    float halo = exp(-y * y * 4.0) * 0.24;
    float filament = pow(max(0.0, 1.0 - abs(y - 0.32 - sin(UV.x * 40.0 - age * 28.0) * 0.08) * 32.0), 2.0) * 0.35;
    vec3 color = vec3(0.12, 0.72, 1.0) * (sheath + halo + filament);
    color += vec3(0.92, 1.0, 1.0) * core;
    COLOR = vec4(color, clamp(core + sheath + halo + filament, 0.0, 1.0) * start * end * envelope);
}
