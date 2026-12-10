shader_type canvas_item;
render_mode unshaded;
uniform vec4 stage_region = vec4(0.0, 0.0, 1.0, 1.0);
void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float luminance = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec2 stage_uv = stage_region.xy + UV * stage_region.zw;
	float edge = smoothstep(0.22, 0.75, length(stage_uv - vec2(0.50, 0.42)));
	COLOR = vec4(mix(vec3(luminance), source.rgb, 0.70) * 0.45 * (1.0 - edge * 0.50), source.a);
}
