shader_type canvas_item;
render_mode unshaded;
// Drifting mist, thicker towards the bottom of the screen.
uniform vec4 color : source_color = vec4(0.4, 0.7, 0.75, 1.0);
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 camera = vec2(0.0);
uniform float amount = 0.35;

void fragment() {
	vec2 at = UV * vec2(1.6, 0.7) + camera;
	float mist = texture(noise, at + vec2(TIME * 0.012, 0.0)).r * texture(noise, at * 1.7 - vec2(TIME * 0.019, 0.1)).r;
	COLOR = vec4(color.rgb, smoothstep(0.12, 0.6, mist) * amount * smoothstep(0.05, 1.0, UV.y));
}
