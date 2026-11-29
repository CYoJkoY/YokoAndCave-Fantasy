shader_type canvas_item;

uniform float phase = 0.0;
uniform float sway_amount = 0.022;
uniform float pulse_amount = 0.07;

void fragment() {
	float height_factor = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * 4.6 + phase + UV.y * 5.5) * sway_amount * pow(height_factor, 1.35);
	vec2 uv = clamp(UV + vec2(sway, 0.0), vec2(0.0), vec2(1.0));
	vec4 tex = texture(TEXTURE, uv);
	float breath = 0.5 + 0.5 * sin(TIME * 3.1 + phase);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 glow_tint = vec3(0.72, 0.96, 1.0);
	tex.rgb = mix(tex.rgb, tex.rgb + glow_tint * (pulse_amount * breath * luma), tex.a);
	COLOR = tex * COLOR;
}
