shader_type canvas_item;
render_mode unshaded;

uniform float width : hint_range(0.0, 16.0) = 3.0;
uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform float desaturation : hint_range(0.0, 1.0) = 0.0;
uniform bool highlight = false;

uniform vec4 outline_color_0 : hint_color = vec4(0.0);
uniform vec4 outline_color_1 : hint_color = vec4(0.0);
uniform vec4 outline_color_2 : hint_color = vec4(0.0);
uniform vec4 outline_color_3 : hint_color = vec4(0.0);

uniform vec4 color_A : hint_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform vec4 color_B : hint_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform float time_phase = 0.0;
uniform float scroll_speed = 0.0;
uniform float tile_repeat_x = 1.0;
uniform float pulse_amp = 0.0;
uniform float flash_boost = 0.0;

vec2 compute_uv(vec2 base_uv) {
	if (tile_repeat_x > 1.001 || abs(scroll_speed) > 0.0001) {
		return vec2(fract(base_uv.x * max(1.0, tile_repeat_x) - time_phase * scroll_speed), base_uv.y);
	}
	return base_uv;
}

float get_neighboring_alpha(sampler2D tex, vec2 uv, vec2 size) {
	float a = texture(tex, uv).a;
	a += texture(tex, uv + vec2(0.0, size.y)).a;
	a += texture(tex, uv + vec2(size.x, 0.0)).a;
	a += texture(tex, uv + vec2(0.0, -size.y)).a;
	a += texture(tex, uv + vec2(-size.x, size.y)).a;
	a += texture(tex, uv + vec2(-size.x, size.y * 0.5)).a;
	a += texture(tex, uv + vec2(-size.x * 0.5, size.y)).a;
	a += texture(tex, uv + vec2(size.x * 0.5, size.y)).a;
	a += texture(tex, uv + vec2(-size.x, -size.y)).a;
	a += texture(tex, uv + vec2(-size.x, -size.y * 0.5)).a;
	a += texture(tex, uv + vec2(-size.x * 0.5, -size.y)).a;
	a += texture(tex, uv + vec2(size.x, -size.y)).a;
	a += texture(tex, uv + vec2(size.x, -size.y * 0.5)).a;
	a += texture(tex, uv + vec2(size.x * 0.5, -size.y)).a;
	return clamp(a, 0.0, 1.0);
}

void draw_outline(int outline_number, vec4 outline_color, sampler2D tex, vec2 uv, vec2 pixel_size, inout vec4 col) {
	vec2 size = vec2(width * float(outline_number)) * pixel_size;
	float a = get_neighboring_alpha(tex, uv, size);
	vec3 mixed_color = mix(outline_color.rgb, col.rgb, col.a);
	col = vec4(mixed_color, a);
}

void fragment() {
	float mod_alpha = COLOR.a;
	vec2 uv = compute_uv(UV);

	vec4 tex_read = texture(TEXTURE, uv);
	float v = tex_read.r;
	float alpha_text = tex_read.a;

	if (pulse_amp > 0.0001) {
		float wave = sin(UV.x * max(1.0, tile_repeat_x) * 6.283185 - time_phase * 28.0) * 0.5 + 0.5;
		v = clamp(v + wave * pulse_amp * smoothstep(0.08, 0.65, v), 0.0, 1.0);
	}

	if (flash_boost > 0.0001) {
		v = clamp(mix(v, 1.0, flash_boost * smoothstep(0.05, 0.45, alpha_text)), 0.0, 1.0);
	}

	vec3 color_text = vec3(v);
	vec3 mapped = color_A.rgb * (vec3(1.0) - color_text) + color_B.rgb * color_text;
	vec4 out_col = vec4(mapped, alpha_text);

	if (highlight) {
		if (outline_color_0.a > 0.0) {
			draw_outline(1, outline_color_0, TEXTURE, uv, TEXTURE_PIXEL_SIZE, out_col);
		}
		if (outline_color_1.a > 0.0) {
			draw_outline(2, outline_color_1, TEXTURE, uv, TEXTURE_PIXEL_SIZE, out_col);
		}
		if (outline_color_2.a > 0.0) {
			draw_outline(3, outline_color_2, TEXTURE, uv, TEXTURE_PIXEL_SIZE, out_col);
		}
		if (outline_color_3.a > 0.0) {
			draw_outline(4, outline_color_3, TEXTURE, uv, TEXTURE_PIXEL_SIZE, out_col);
		}
	}

	float grayscale = dot(out_col.rgb, vec3(0.299, 0.587, 0.114));
	out_col.rgb = mix(out_col.rgb, vec3(grayscale), desaturation);

	float channel_alpha = color_A.a * (1.0 - v) + color_B.a * v;
	out_col.a *= alpha * mod_alpha * channel_alpha;
	COLOR = out_col;
}
