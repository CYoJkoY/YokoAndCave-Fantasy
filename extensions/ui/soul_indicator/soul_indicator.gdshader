shader_type canvas_item;

uniform float remaining : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec4 icon = texture(TEXTURE, UV);
    float gray = dot(icon.rgb, vec3(0.299, 0.587, 0.114));
    float expired = step(UV.y, 1.0 - remaining);
    COLOR = vec4(mix(icon.rgb, vec3(gray), expired), icon.a) * COLOR;
}
