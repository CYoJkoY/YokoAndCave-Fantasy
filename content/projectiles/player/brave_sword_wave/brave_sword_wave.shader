shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float radius = 154.0;
uniform float thickness = 5.0;
uniform float half_angle = 1.57079633;
uniform float progress = 0.0;
uniform vec2 trail_offset_0 = vec2(0.0);
uniform vec2 trail_shape_0 = vec2(154.0, 1.57079633);
uniform vec2 trail_params_0 = vec2(0.0);
uniform vec2 trail_offset_1 = vec2(0.0);
uniform vec2 trail_shape_1 = vec2(154.0, 1.57079633);
uniform vec2 trail_params_1 = vec2(0.0);
uniform vec2 trail_offset_2 = vec2(0.0);
uniform vec2 trail_shape_2 = vec2(154.0, 1.57079633);
uniform vec2 trail_params_2 = vec2(0.0);

float soft_band(float distance, float spread) {
    float x = distance / spread;
    return exp(-x * x);
}

float trail_light(vec2 point, vec2 offset, vec2 shape, vec2 params) {
    vec2 local_point = point + offset;
    float along = clamp(abs(atan(local_point.y, local_point.x)) / shape.y, 0.0, 1.0);
    float taper = pow(max(0.0, cos(along * 1.57079633)), 1.2);
    return soft_band(length(local_point) - shape.x + params.x * 0.3, 8.0 + params.x * 0.4)
        * taper * params.y * 0.09;
}

void fragment() {
    vec2 point = (UV - vec2(0.5)) * 832.0;
    float radial_distance = length(point);
    float angle = abs(atan(point.y, point.x));
    float along = clamp(angle / half_angle, 0.0, 1.0);
    float taper = pow(max(0.0, cos(along * 1.57079633)), 0.65);
    float width = 0.6 + thickness * taper;
    float burst = soft_band(progress - 0.23, 0.075);
    float release = smoothstep(0.68, 1.0, progress);
    float edge_flow = 2.5 * sin(along * 8.0 - progress * 20.0) * taper * smoothstep(0.08, 0.24, progress);
    float depth = radius + edge_flow - radial_distance;
    float arc_mask = (1.0 - smoothstep(half_angle - 0.16, half_angle + 0.04, angle)) * taper;
    float halo = soft_band(depth - width * 0.20, 10.0 + thickness * 0.38 + release * 16.0)
        * (0.23 + burst * 0.15) * (1.0 - smoothstep(0.70, 1.0, progress));
    float plasma = soft_band(depth - width * 0.46, 3.0 + width * 0.70)
        * (0.44 + burst * 0.22) * (1.0 - smoothstep(0.58, 0.90, progress));
    float core = soft_band(depth - 2.0, 1.6 + width * 0.05)
        * (0.90 + burst * 0.30) * (1.0 - smoothstep(0.82, 1.0, progress));

    float flow = sin(along * 6.0 - progress * 16.0);
    float ribbon = soft_band(depth - width * (0.60 + flow * 0.14), 2.0 + width * 0.06)
        * 0.14 * smoothstep(0.06, 0.23, progress) * (1.0 - smoothstep(0.56, 0.84, progress));
    float pulse_position = mix(-0.15, 1.15, smoothstep(0.10, 0.52, progress));
    float pulse = soft_band(along - pulse_position, 0.18) * (1.0 - smoothstep(0.52, 0.68, progress));
    plasma *= 1.0 + pulse * 0.35;
    core *= 1.0 + pulse * 0.25;
    float body_alpha = (halo + plasma + core + ribbon) * arc_mask;
    vec3 body_light = (vec3(1.0, 0.65, 0.18) * halo
        + vec3(1.0, 0.84, 0.48) * plasma
        + vec3(1.0, 0.98, 0.88) * core
        + vec3(1.0, 0.93, 0.68) * ribbon) * arc_mask;

    float trail = trail_light(point, trail_offset_0, trail_shape_0, trail_params_0)
        + trail_light(point, trail_offset_1, trail_shape_1, trail_params_1)
        + trail_light(point, trail_offset_2, trail_shape_2, trail_params_2);
    float energy = body_alpha + trail;
    vec3 color = (body_light + vec3(1.0, 0.78, 0.40) * trail) / max(energy, 0.001);
    float canvas_fade = 1.0 - smoothstep(380.0, 416.0, max(abs(point.x), abs(point.y)));
    COLOR = vec4(color, clamp(energy, 0.0, 1.0) * canvas_fade);
}
