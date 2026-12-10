shader_type canvas_item;

// 受击白闪 + 轻微红晕着色器（兼容纹理节点与程序化 _draw() 节点）
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.94, 1.0);
uniform vec4 blush_color : source_color = vec4(0.95, 0.16, 0.14, 1.0);
uniform float blush_strength : hint_range(0.0, 1.0) = 0.42;

void fragment() {
	vec4 base_col = COLOR;
	if (base_col.a <= 0.001) {
		discard;
	}

	float amt = clamp(flash_amount, 0.0, 1.0);
	// 强闪时偏刺眼白光，衰减阶段过渡为柔和红晕
	float white_curve = smoothstep(0.18, 1.0, amt);
	float blush_curve = sin(amt * 3.14159265) * blush_strength;

	// 边缘轻微加强红晕层次
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float edge_factor = clamp(length(centered) * 0.65, 0.0, 1.0);
	vec3 tinted = mix(base_col.rgb, blush_color.rgb, clamp(blush_curve * (0.65 + 0.55 * edge_factor), 0.0, 0.85));

	// 叠加受击主闪色并略微提亮高光
	vec3 flashed = mix(tinted, flash_color.rgb, white_curve * 0.92);
	flashed += flash_color.rgb * (white_curve * white_curve * 0.22);

	COLOR = vec4(flashed, base_col.a);
}
