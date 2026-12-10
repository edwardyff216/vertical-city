shader_type canvas_item;

// 可打出卡牌柔和流光描边 / 金色升级微光着色器
// 可直接挂在卡牌外框 ColorRect（overlay_mode = true）或卡牌主体节点上（overlay_mode = false）
uniform vec4 glow_color : source_color = vec4(0.32, 0.88, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 2.5) = 0.85;
uniform float time_speed : hint_range(0.0, 6.0) = 1.8;
uniform float border_width : hint_range(0.005, 0.16) = 0.048;
uniform float corner_radius : hint_range(0.0, 0.35) = 0.075;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.22;
uniform bool overlay_mode = true;

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

void fragment() {
	vec4 base_col = COLOR;
	if (intensity <= 0.001) {
		COLOR = overlay_mode ? vec4(0.0) : base_col;
	} else {
		// 归一化到 [-0.5, 0.5] 的圆角矩形 SDF
		vec2 p = UV - vec2(0.5);
		vec2 half_ext = vec2(0.5 - border_width * 0.55);
		float dist = sd_rounded_box(p, half_ext, corner_radius);

		// 沿轮廓环绕的双波流光
		float angle = atan(p.y, p.x);
		float t = TIME * time_speed;
		float flow_a = 0.5 + 0.5 * sin(angle * 2.0 - t * 2.1);
		float flow_b = 0.5 + 0.5 * sin(angle * 3.0 + t * 1.45 + 1.2);
		float wave = 0.68 + 0.32 * (flow_a * 0.65 + flow_b * 0.35);

		// 柔和呼吸脉动
		float pulse = 0.86 + 0.14 * sin(t * 2.6);

		// 描边外发光与锐利亮芯
		float outer_glow = exp(-abs(dist) / max(border_width * 0.72, 0.002));
		float inner_core = smoothstep(border_width * 0.42, 0.0, abs(dist));
		// 在矩形外部快速收束，避免裁切硬边
		float outside_fade = 1.0 - smoothstep(0.0, border_width * 1.15, max(dist, 0.0));

		float rim = (outer_glow * 0.68 + inner_core * 0.62) * outside_fade * wave * pulse;

		// 斜向金色/升级流光扫掠（仅限卡牌内部）
		float inside_mask = 1.0 - smoothstep(-0.015, 0.005, dist);
		float sweep_pos = fract(t * 0.24) * 2.8 - 0.9;
		float diag = (UV.x * 0.72 + UV.y * 0.48) - sweep_pos;
		float sheen = exp(-diag * diag * 42.0) * inside_mask * sheen_strength;

		vec3 bright_core = mix(glow_color.rgb, vec3(1.0, 0.99, 0.94), inner_core * 0.48);
		vec3 glow_rgb = bright_core * (rim + sheen) * intensity;

		if (overlay_mode) {
			float alpha = clamp((rim * 0.92 + sheen * 0.55) * glow_color.a * min(intensity, 1.4), 0.0, 1.0);
			COLOR = vec4(glow_rgb, alpha);
		} else {
			vec3 final_rgb = base_col.rgb + glow_rgb * 0.75;
			float final_a = clamp(base_col.a + rim * glow_color.a * 0.45 * min(intensity, 1.0), 0.0, 1.0);
			COLOR = vec4(final_rgb, final_a);
		}
	}
}
