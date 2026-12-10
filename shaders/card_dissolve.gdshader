shader_type canvas_item;

// 消耗（Exhaust）卡牌灰烬/紫色火焰噪声溶解着色器
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(0.72, 0.24, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.78, 1.0, 1.0);
uniform vec4 ash_color : source_color = vec4(0.14, 0.12, 0.16, 1.0);
uniform float edge_width : hint_range(0.01, 0.28) = 0.11;
uniform float noise_scale : hint_range(2.0, 24.0) = 9.0;
uniform float directional_bias : hint_range(0.0, 1.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p = rot * p * 2.03 + vec2(11.3, 7.7);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec4 base_col = COLOR;
	if (progress <= 0.0001) {
		COLOR = base_col;
	} else if (progress >= 0.9999 || base_col.a <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// 向上轻微翻卷的火焰扰动
		vec2 flow_uv = UV * noise_scale + vec2(0.0, TIME * 1.15);
		float n = fbm(flow_uv);
		float fine = value_noise(UV * noise_scale * 3.1 + vec2(TIME * 0.4, TIME * 2.4));

		// 从底部和边缘优先燃尽，模拟卡牌化灰飘散
		vec2 edge_dist = abs(UV - vec2(0.5)) * 2.0;
		float radial = max(edge_dist.x, edge_dist.y);
		float upward = 1.0 - UV.y;
		float mask_bias = mix(upward, 1.0 - radial * 0.5, 0.35);

		float dissolve_val = mix(n, mask_bias, directional_bias) * 0.85 + fine * 0.15;
		float threshold = progress * (1.0 + edge_width * 2.2) - edge_width * 0.4;

		float diff = dissolve_val - threshold;
		if (diff < 0.0) {
			// 残留极少量飞散的微弱火星灰烬
			float ember_band = smoothstep(-edge_width * 1.1, 0.0, diff);
			float spark = step(0.82, fine) * ember_band * (1.0 - progress * 0.6);
			vec3 spark_col = mix(ash_color.rgb, edge_color.rgb * 1.5, step(0.9, fine));
			COLOR = vec4(spark_col, base_col.a * spark * 0.75);
		} else {
			// 灰烬焦化过渡带
			float char_zone = 1.0 - smoothstep(0.0, edge_width * 1.9, diff);
			// 紫色火焰外焰与亮白紫内焰
			float flame_zone = 1.0 - smoothstep(0.0, edge_width * 0.95, diff);
			float hot_core = 1.0 - smoothstep(0.0, edge_width * 0.32, diff);

			float luma = dot(base_col.rgb, vec3(0.299, 0.587, 0.114));
			vec3 charred = mix(base_col.rgb, ash_color.rgb * (0.65 + luma * 0.7), char_zone * 0.88);
			vec3 lit = mix(charred, edge_color.rgb * (1.35 + fine * 0.55), flame_zone);
			lit = mix(lit, core_color.rgb * 1.6, hot_core * (0.75 + 0.25 * sin(TIME * 14.0 + n * 8.0)));

			float edge_alpha = smoothstep(0.0, edge_width * 0.12, diff);
			COLOR = vec4(lit, base_col.a * mix(0.9, 1.0, edge_alpha));
		}
	}
}
