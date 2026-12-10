shader_type canvas_item;

// 终幕（Act 4）腐化之心背景脉动着色器
uniform float pulse_speed : hint_range(0.2, 3.0) = 0.92;
uniform float pulse_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float beat_boost : hint_range(0.0, 1.5) = 0.0;
uniform vec2 heart_center = vec2(0.5, 0.44);
uniform vec4 core_color : source_color = vec4(0.86, 0.14, 0.24, 1.0);
uniform vec4 vein_color : source_color = vec4(0.58, 0.08, 0.22, 1.0);
uniform vec4 bg_color : source_color = vec4(0.05, 0.01, 0.02, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

// 脊状噪声，用于绘制血管与肌纤维脉络
float ridge_fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		float n = 1.0 - abs(noise2(p) * 2.0 - 1.0);
		v += amp * (n * n);
		p = rot * p * 2.12 + vec2(3.7, 9.1);
		amp *= 0.48;
	}
	return v;
}

// 真实双搏动心跳曲线（lub-dub）
float heartbeat(float phase) {
	float beat1 = exp(-pow((phase - 0.14) / 0.055, 2.0));
	float beat2 = 0.68 * exp(-pow((phase - 0.31) / 0.048, 2.0));
	return beat1 + beat2;
}

void fragment() {
	float cycle = fract(TIME * pulse_speed);
	float beat = heartbeat(cycle) * pulse_intensity + beat_boost;

	vec2 aspect_uv = (UV - heart_center) * vec2(1.55, 1.0);
	float dist = length(aspect_uv);
	float angle = atan(aspect_uv.y, aspect_uv.x);

	// 随心跳向外轻微膨胀的畸变
	float swell = 1.0 - beat * 0.045 * exp(-dist * 2.1);
	vec2 warped = aspect_uv * swell;

	// 放射状 + 扭曲血管网络
	vec2 vein_uv = vec2(angle * 2.4 + sin(dist * 7.0 - TIME * 0.45) * 0.45, dist * 5.2 - TIME * 0.18);
	float veins_radial = ridge_fbm(vein_uv);
	float veins_organic = ridge_fbm(warped * 4.4 + vec2(TIME * 0.07, -TIME * 0.09));
	float veins = pow(clamp(veins_radial * 0.58 + veins_organic * 0.42, 0.0, 1.0), 3.0);

	// 脉动血光冲击波环
	float wave_r = cycle * 1.15;
	float shockwave = exp(-pow((dist - wave_r) / 0.085, 2.0)) * (1.0 - cycle) * 0.45 * pulse_intensity;

	// 中央腐化之心暗红晕光与深暗轮廓
	float core_halo = exp(-dist * (2.6 - beat * 0.35)) * (0.42 + beat * 0.48);
	float vein_pulse = veins * (0.35 + shockwave * 2.1 + beat * 0.42) * smoothstep(1.35, 0.12, dist);

	vec3 col = bg_color.rgb;
	col += vein_color.rgb * vein_pulse * 1.15;
	col += core_color.rgb * (core_halo + shockwave * 0.32);

	// 暗紫边缘血丝高光
	vec3 rim_blood = vec3(0.95, 0.24, 0.38);
	col += rim_blood * pow(veins, 2.4) * shockwave * 0.9;

	// 边缘压暗
	float vig = smoothstep(0.45, 1.35, dist);
	col *= mix(1.0, 0.32, vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), COLOR.a);
}
