shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float progress = 0.0;
uniform float side = 1.0;
uniform float fade = 1.0;
uniform float age = 0.0;
uniform float half_angle;
uniform float blade_radius;

void fragment() {
    vec4 tint = COLOR;
    vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, side);
    float angle = atan(p.y, p.x);
    float along = (angle + half_angle) / (2.0 * half_angle);
    float radius = length(p);
    float sector = smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(0.94, 1.0, along));
    float head_distance = progress - along;
    float head = smoothstep(0.0, 0.035, head_distance);
    float tail = smoothstep(progress - 0.70, progress - 0.05, along);
    float start_taper = smoothstep(0.0, 0.14, along);
    float end_taper = smoothstep(0.0, 0.14, 1.0 - along);
    float head_taper = smoothstep(0.0, 0.12, head_distance);
    float tail_taper = smoothstep(progress - 0.70, progress - 0.18, along);
    float width = max(0.025, sqrt(start_taper * end_taper * head_taper * tail_taper));
    float crest_distance = (along - progress + 0.025) / 0.042;
    float crest = exp(-crest_distance * crest_distance);
    float art_radius = max(0.0, blade_radius + (radius - blade_radius) / width);
    vec2 art_uv = vec2(0.5) + p / max(radius, 0.0001) * art_radius * 0.5;
    vec4 art = texture(TEXTURE, art_uv);
    float flow = sin(angle * 23.0 + radius * 73.0 - age * 17.0) * 0.5 + 0.5;
    float threshold = (1.0 - fade) * 1.15;
    float breakup = smoothstep(threshold - 0.42, threshold + 0.42, flow);
    float soft_breakup = mix(0.18 * fade, 1.0, breakup);
    float dissolve = mix(soft_breakup, 1.0, smoothstep(0.70, 1.0, fade));
    vec3 light = mix(art.rgb, vec3(1.0, 0.98, 0.87), crest * 0.65);
    float energy = 0.78 + crest * 0.45 + flow * 0.15;
    COLOR = vec4(light, art.a * sector * head * tail * energy * dissolve) * tint;
}
