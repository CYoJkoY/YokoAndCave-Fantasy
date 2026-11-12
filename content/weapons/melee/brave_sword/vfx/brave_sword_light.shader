shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float charge = 0.0;
uniform float age = 0.0;

void fragment() {
    vec4 tint = COLOR;
    vec4 blade = texture(TEXTURE, UV);
    float metal = smoothstep(0.35, 0.82, max(blade.r, max(blade.g, blade.b)));
    float scan_distance = (UV.x - fract(age * 1.5)) / 0.10;
    float scan = exp(-scan_distance * scan_distance);
    vec3 light = mix(vec3(1.0, 0.64, 0.15), vec3(1.0, 0.98, 0.86), metal);
    COLOR = vec4(light, blade.a * metal * charge * (0.24 + scan * 0.50)) * tint;
}
