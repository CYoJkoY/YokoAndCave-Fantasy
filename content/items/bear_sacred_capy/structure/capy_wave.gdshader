shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 tint : hint_color = vec4(1.0, 0.75, 0.22, 1.0);
uniform float radius = 0.0;
uniform float extent = 570.0;
uniform float band_width = 40.0;
uniform float progress = 0.0;
uniform float dissolve = 0.0;
uniform float opacity = 1.0;

void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0 * extent;
    float distance_to_center = length(p);
    vec2 direction = p / max(distance_to_center, 0.001);
    float width = band_width * mix(0.72, 1.16, progress);
    float edge = (distance_to_center - radius) / width;
    float sample_radius = clamp(0.70 + edge * 0.17, 0.0, 0.99);
    vec4 brush = texture(TEXTURE, vec2(0.5) + direction * sample_radius * 0.5);
    float crest = smoothstep(0.66, 0.98, brush.r);
    vec3 color = mix(tint.rgb * (0.82 + brush.r * 0.18), vec3(1.0, 0.96, 0.78), crest * 0.30);
    float breakup = smoothstep(dissolve * 0.65, dissolve * 0.65 + 0.32, brush.a);
    float support = smoothstep(-1.35, -1.0, edge) * (1.0 - smoothstep(0.42, 0.72, edge));
    float emergence = smoothstep(0.0, width * 0.6, radius);
    COLOR = vec4(color, brush.a * breakup * support * emergence * opacity * tint.a * 0.82);
}
