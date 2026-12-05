shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Znacznik na ziemi: koło z wypełnieniem (zapowiedź ataku) albo pierścień (fala uderzeniowa).
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.05, 0.7);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float band : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	if (r > 1.0) {
		discard;
	}
	float a;
	if (band > 0.0) {
		float inner = 1.0 - band;
		a = smoothstep(inner, inner + band * 0.6, r) * (1.0 - smoothstep(0.97, 1.0, r));
	} else {
		float edge = smoothstep(0.88, 0.95, r) * (1.0 - smoothstep(0.98, 1.0, r));
		float inner_fill = (1.0 - smoothstep(fill - 0.04, fill, r)) * 0.42;
		a = max(edge, inner_fill);
	}
	ALBEDO = color.rgb;
	ALPHA = a * color.a * fade;
}
