shader_type canvas_item;

uniform vec4 line_color : source_color = vec4(0.15, 1.0, 0.25, 1.0);
uniform float edge_threshold : hint_range(0.0, 1.0) = 0.18;
uniform float edge_softness : hint_range(0.01, 0.5) = 0.15;
uniform float sample_radius : hint_range(0.5, 3.0) = 1.0;
uniform float dark_threshold : hint_range(0.0, 1.0) = 0.25;
uniform float dark_ink_strength : hint_range(0.0, 1.0) = 0.85;

float sample_luma(sampler2D tex, vec2 uv) {
	vec4 c = texture(tex, uv);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	return mix(1.0, luma, c.a);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * sample_radius;

	// Detecção de contornos (Sobel 3x3)
	float tl = sample_luma(TEXTURE, UV + vec2(-px.x, -px.y));
	float t  = sample_luma(TEXTURE, UV + vec2( 0.0,  -px.y));
	float tr = sample_luma(TEXTURE, UV + vec2( px.x, -px.y));
	float l  = sample_luma(TEXTURE, UV + vec2(-px.x,  0.0 ));
	float r  = sample_luma(TEXTURE, UV + vec2( px.x,  0.0 ));
	float bl = sample_luma(TEXTURE, UV + vec2(-px.x,  px.y));
	float b  = sample_luma(TEXTURE, UV + vec2( 0.0,   px.y));
	float br = sample_luma(TEXTURE, UV + vec2( px.x,  px.y));

	float gx = -tl - 2.0 * l - bl + tr + 2.0 * r + br;
	float gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
	float edge = length(vec2(gx, gy));
	float edge_mask = smoothstep(edge_threshold, edge_threshold + edge_softness, edge);

	// Mantém sólidos os traços escuros originais (evita contorno "oco")
	vec4 center = texture(TEXTURE, UV);
	float center_luma = dot(center.rgb, vec3(0.299, 0.587, 0.114));
	float dark_mask = (1.0 - smoothstep(dark_threshold, dark_threshold + 0.15, center_luma)) * center.a;

	float final_alpha = clamp(max(edge_mask, dark_mask * dark_ink_strength), 0.0, 1.0);
	COLOR = vec4(line_color.rgb, final_alpha * line_color.a);
}
