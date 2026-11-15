shader_type canvas_item;
render_mode unshaded;

uniform float width = 3.0;
uniform float alpha = 1.0;
uniform float desaturation = 0.0;
uniform vec2 texture_size = vec2(96.0, 112.0);
uniform vec4 outline_color_0 : hint_color = vec4(0.0);
uniform vec4 outline_color_1 : hint_color = vec4(0.0);
uniform vec4 outline_color_2 : hint_color = vec4(0.0);
uniform vec4 outline_color_3 : hint_color = vec4(0.0);
uniform float cloak_motion = 1.0;
uniform float phase = 0.0;
uniform float hover_phase = 0.0;
uniform float hover_strength = 1.0;
uniform float drift = 0.0;
uniform float charge = 0.0;
uniform float blink = 0.0;

vec2 cloth_uv(vec2 uv) {
    float hem = smoothstep(0.40, 0.94, uv.y);
    float ripple = sin(hover_phase - uv.y * 2.0) * 0.022 * hover_strength;
    ripple += sin(phase * 4.2 - uv.y * 10.0) * abs(drift) * 0.012;
    uv.x += cloak_motion * hem * (ripple + drift * 0.034);
    uv.y += cloak_motion * hem * cos(hover_phase - 0.6 + uv.x * 0.9) * 0.018 * hover_strength;
    return uv;
}

void outline(sampler2D art, float layer, vec4 tint, vec2 uv, inout vec4 color) {
    vec2 step_uv = width * layer / texture_size;
    float edge = texture(art, cloth_uv(uv + vec2(step_uv.x, 0.0))).a;
    edge = max(edge, texture(art, cloth_uv(uv - vec2(step_uv.x, 0.0))).a);
    edge = max(edge, texture(art, cloth_uv(uv + vec2(0.0, step_uv.y))).a);
    edge = max(edge, texture(art, cloth_uv(uv - vec2(0.0, step_uv.y))).a);
    color.rgb = mix(tint.rgb, color.rgb, color.a);
    color.a = max(color.a, edge);
}

void fragment() {
    vec4 color = texture(TEXTURE, cloth_uv(UV));
    float eye = step(0.32, color.r - max(color.g, color.b)) * (1.0 - step(0.52, UV.y));
    color.rgb = mix(color.rgb, vec3(0.055, 0.04, 0.07), eye * blink * cloak_motion);
    color.rgb += vec3(0.4, 0.11, 0.10) * eye * charge * cloak_motion;
    if (outline_color_0.a > 0.0) { outline(TEXTURE, 1.0, outline_color_0, UV, color); }
    if (outline_color_1.a > 0.0) { outline(TEXTURE, 2.0, outline_color_1, UV, color); }
    if (outline_color_2.a > 0.0) { outline(TEXTURE, 3.0, outline_color_2, UV, color); }
    if (outline_color_3.a > 0.0) { outline(TEXTURE, 4.0, outline_color_3, UV, color); }
    float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
    color.rgb = mix(color.rgb, vec3(gray), desaturation);
    COLOR = vec4(color.rgb, color.a * alpha);
}
