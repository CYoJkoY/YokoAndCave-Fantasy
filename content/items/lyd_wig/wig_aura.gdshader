shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float phase = 0.0;
uniform float strength = 0.0;
uniform float release = 0.0;

void fragment() {
    vec4 tint = COLOR;
    vec2 uv = UV;
    float height = 1.0 - uv.y;
    // Broad coherent bends preserve the painted planes and cutouts.
    float wave = sin(height * 8.0 - phase * 18.0 + uv.x * 6.0);
    float gust = sin(height * 13.0 - phase * 25.0 + uv.x * 9.0);
    float motion = 1.0 - release * 0.4;
    uv.x += (wave * 0.038 + gust * 0.013) * height * motion;
    uv.y += sin(uv.x * 13.0 - phase * 15.0) * height * 0.045 * motion;
    vec4 flame = texture(TEXTURE, uv);
    // Light entire painted planes rather than adding narrow scrolling stripes.
    float surge = smoothstep(0.48, 0.85, sin(height * 4.0 - phase * 9.0));
    float gold_plane = step(0.6, flame.g) * (1.0 - step(0.6, flame.b));
    flame.rgb = mix(flame.rgb, vec3(1.0, 0.88, 0.39), surge * gold_plane * 0.28);
    float ignition = (1.0 - smoothstep(0.065, 0.18, phase)) * smoothstep(0.02, 0.055, phase);
    flame.rgb = mix(flame.rgb, vec3(1.0, 0.98, 0.77), ignition * 0.65);
    // Fade the intact painted planes over the whole release; tips linger slightly.
    // All pixels reach zero before the owner is freed, without clipping the silhouette.
    float remaining = 1.0 - smoothstep(0.05 + height * 0.10, 0.88 + height * 0.10, release);
    flame.a *= 0.97 * strength * remaining;
    COLOR = flame * tint;
}
