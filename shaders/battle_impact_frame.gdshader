shader_type canvas_item;
render_mode unshaded;
uniform sampler2D stage : hint_screen_texture, repeat_disable, filter_nearest;
uniform bool inverted = false;
void fragment() {
	float luminance = dot(texture(stage, SCREEN_UV).rgb, vec3(0.2126,0.7152,0.0722));
	float mask = step(0.27, luminance);
	COLOR = vec4(vec3(inverted ? 1.0 - mask : mask), 1.0);
}
