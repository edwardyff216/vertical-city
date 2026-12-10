shader_type canvas_item;

// 深色奇幻暗角 + 缓慢飘动层叠雾气着色器
// act_index: 1 = 塔底幽绿褐, 2 = 城市金灰蓝, 3 = 深处异界紫青, 4 = 终幕暗红
uniform int act_index : hint_range(1, 4) = 1;
uniform float fog_density : hint_range(0.0, 1.0) = 0.34;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.68;
uniform float vignette_softness : hint_range(0.15, 1.0) = 0.58;
uniform float time_scale : hint_range(0.0, 2.0) = 0.28;
uniform float use_custom_colors : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fog_color : source_color = vec4(0.18, 0.29, 0.23, 1.0);
uniform vec4 fog_accent : source_color = vec4(0.32, 0.24, 0.16, 1.0);
uniform vec4 vignette_color : source_color = vec4(0.02, 0.04, 0.03, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
	for (int i = 0; i < 4; i++) {
		v += amp * noise2(p);
		p = rot * p * 2.01 + vec2(5.2, 1.3);
		amp *= 0.5;
	}
	return v;
}

void get_act_palette(int act_id, out vec3 c_fog, out vec3 c_acc, out vec3 c_vig) {
	if (act_id == 1) {
		// 塔底：幽绿褐
		c_fog = vec3(0.16, 0.28, 0.22);
		c_acc = vec3(0.31, 0.23, 0.14);
		c_vig = vec3(0.02, 0.035, 0.025);
	} else if (act_id == 2) {
		// 城市：金灰蓝
		c_fog = vec3(0.22, 0.27, 0.34);
		c_acc = vec3(0.46, 0.38, 0.22);
		c_vig = vec3(0.03, 0.035, 0.055);
	} else if (act_id == 3) {
		// 深处：异界紫青
		c_fog = vec3(0.26, 0.16, 0.38);
		c_acc = vec3(0.14, 0.42, 0.46);
		c_vig = vec3(0.03, 0.015, 0.055);
	} else {
		// 终幕：暗红
		c_fog = vec3(0.32, 0.07, 0.10);
		c_acc = vec3(0.50, 0.12, 0.16);
		c_vig = vec3(0.045, 0.008, 0.012);
	}
}

void fragment() {
	vec3 preset_fog = vec3(0.0);
	vec3 preset_acc = vec3(0.0);
	vec3 preset_vig = vec3(0.0);
	get_act_palette(act_index, preset_fog, preset_acc, preset_vig);

	vec3 c_fog = mix(preset_fog, fog_color.rgb, use_custom_colors);
	vec3 c_acc = mix(preset_acc, fog_accent.rgb, use_custom_colors);
	vec3 c_vig = mix(preset_vig, vignette_color.rgb, use_custom_colors);

	float t = TIME * time_scale;
	// 双层视差漂移雾气（底部更浓郁，上方稀薄）
	vec2 uv_a = UV * vec2(3.2, 2.1) + vec2(t * 0.45, -t * 0.08);
	vec2 uv_b = UV * vec2(5.4, 3.3) + vec2(-t * 0.32, -t * 0.14);
	float layer_a = fbm(uv_a);
	float layer_b = fbm(uv_b + vec2(layer_a * 0.65));

	float ground_band = smoothstep(0.12, 1.0, UV.y);
	float top_wisp = smoothstep(0.45, 0.0, UV.y) * 0.28;
	float mist = clamp((layer_a * 0.55 + layer_b * 0.45) * (0.28 + ground_band * 0.92 + top_wisp), 0.0, 1.0);
	float mist_alpha = smoothstep(0.24, 0.88, mist) * fog_density;

	vec3 mist_rgb = mix(c_fog, c_acc, smoothstep(0.3, 0.78, layer_b));

	// 椭圆暗角（四角沉暗，中央保持高可读性）
	vec2 centered = (UV - vec2(0.5, 0.48)) * vec2(1.18, 1.06);
	float dist = length(centered) * 1.4142135;
	float vig = smoothstep(1.0 - vignette_softness, 1.18, dist) * vignette_strength;

	// 细微暗部颗粒感，减少色带
	float grain = (hash21(UV * 640.0 + fract(TIME)) - 0.5) * 0.018;

	// 叠加为覆盖层 alpha（供挂在全屏 ColorRect 上直接叠在场景之上）
	float out_alpha = clamp(mist_alpha + vig * (1.0 - mist_alpha * 0.45), 0.0, 0.94);
	vec3 out_rgb = mix(mist_rgb, c_vig, clamp(vig / max(out_alpha, 0.001), 0.0, 1.0));
	out_rgb = clamp(out_rgb + vec3(grain), 0.0, 1.0);

	COLOR = vec4(out_rgb, out_alpha * COLOR.a);
}
