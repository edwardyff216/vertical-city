shader_type canvas_item;
render_mode unshaded;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float death_gray : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722))), death_gray);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), clamp(flash_amount, 0.0, 1.0));
}
