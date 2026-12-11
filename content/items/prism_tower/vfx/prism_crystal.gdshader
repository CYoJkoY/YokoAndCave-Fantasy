shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float phase = 0.0;
uniform float energy = 0.0;
uniform float cast_phase = 1.4;
uniform float resonance = 0.0;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    float mask = smoothstep(0.15, 0.75, base.a);
    float diag = UV.x * 0.72 + UV.y * 0.48;
    float band_a = pow(max(0.0, sin(diag * 15.0 - phase * 1.6)), 14.0);
    float band_b = pow(max(0.0, sin((UV.x * 0.45 - UV.y * 0.65) * 12.0 + phase * 1.1)), 16.0);
    vec3 spectrum = 0.62 + 0.38 * cos(6.283185 * (UV.x * 0.55 + UV.y * 0.45 - phase * 0.14 + vec3(0.0, 0.33, 0.67)));
    float sweep = exp(-pow((diag - cast_phase) / 0.11, 2.0));
    vec2 centered = (UV - vec2(0.5, 0.38)) * vec2(1.8, 1.3);
    float core_glow = exp(-dot(centered, centered) * 6.5);

    vec3 light = spectrum * (band_a * 0.32 + band_b * 0.22) * (0.45 + energy * 0.75 + resonance * 0.55);
    light += mix(spectrum, vec3(1.0, 0.97, 0.88), 0.62) * sweep * (0.65 + energy * 0.9);
    light += mix(vec3(0.62, 0.92, 1.0), vec3(1.0, 0.94, 0.68), resonance) * core_glow * (0.14 + energy * 0.42 + resonance * 0.32);

    COLOR = vec4(light, mask * COLOR.a) * vec4(COLOR.rgb, 1.0);
}
