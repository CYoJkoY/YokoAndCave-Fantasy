shader_type canvas_item;
render_mode unshaded;

uniform float blur_radius = 1.5;

float gaussian_weight(int offset) {
    if (offset == 0) { return 6.0; }
    if (abs(float(offset)) == 1.0) { return 4.0; }
    return 1.0;
}

void fragment() {
    float alpha = 0.0;
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            vec2 offset = vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE * blur_radius;
            alpha += texture(TEXTURE, UV + offset).a * gaussian_weight(x) * gaussian_weight(y);
        }
    }
    COLOR = vec4(0.0, 0.0, 0.0, alpha / 256.0);
}
