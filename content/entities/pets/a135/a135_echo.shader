shader_type canvas_item;
render_mode unshaded;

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

void fragment() {
    vec4 body = texture(TEXTURE, cloth_uv(UV));
    vec2 step_uv = TEXTURE_PIXEL_SIZE * 0.85;
    float soft_alpha = body.a * 0.5;
    soft_alpha += texture(TEXTURE, cloth_uv(UV + vec2(step_uv.x, 0.0))).a * 0.125;
    soft_alpha += texture(TEXTURE, cloth_uv(UV - vec2(step_uv.x, 0.0))).a * 0.125;
    soft_alpha += texture(TEXTURE, cloth_uv(UV + vec2(0.0, step_uv.y))).a * 0.125;
    soft_alpha += texture(TEXTURE, cloth_uv(UV - vec2(0.0, step_uv.y))).a * 0.125;
    float eye = step(0.32, body.r - max(body.g, body.b)) * (1.0 - step(0.52, UV.y));
    body.rgb = mix(body.rgb, vec3(0.055, 0.04, 0.07), eye * blink);
    body.rgb += vec3(0.4, 0.11, 0.10) * eye * charge;
    vec3 tint = mix(body.rgb, vec3(0.55, 0.53, 0.67), 0.35);
    COLOR = vec4(tint, soft_alpha * 0.68);
}
