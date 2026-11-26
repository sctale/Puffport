shader_type canvas_item;
render_mode unshaded;

// 轻微暗角 + 底部渐变，帮助 HUD 在明亮背景上保持可读。原创参数。
void fragment() {
	vec2 centered = UV - vec2(0.5);
	float radial = length(centered * vec2(1.0, 0.92));
	float vignette = smoothstep(0.38, 0.82, radial);
	float bottom = smoothstep(0.56, 1.0, UV.y) * 0.10;
	float top = smoothstep(0.18, 0.0, UV.y) * 0.045;
	float alpha = clamp(vignette * 0.18 + bottom + top, 0.0, 0.28);
	COLOR = vec4(0.035, 0.105, 0.105, alpha);
}
