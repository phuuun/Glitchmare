shader_type canvas_item;
render_mode unshaded;
// Final look: colour grade, vignette, and a glitch that flares up when the player is hurt.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float glitch = 0.0;
uniform vec3 shadows : source_color = vec3(0.05, 0.08, 0.16);
uniform vec3 highlights : source_color = vec3(1.0, 0.95, 0.85);

float random(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 40.0);
	float tick = floor(TIME * 24.0);
	uv.x += (random(vec2(band, tick)) - 0.5) * step(0.7, random(vec2(tick, band))) * glitch * 0.09;
	vec2 split = (uv - 0.5) * 0.0025 + vec2(glitch * 0.012, 0.0);
	vec3 c = vec3(texture(screen, uv + split).r, texture(screen, uv).g, texture(screen, uv - split).b);

	float light = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(light), c, 1.22);
	c = c * mix(vec3(1.0), highlights, light) + shadows * (1.0 - light) * 0.22;
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.3);

	vec2 edge = SCREEN_UV - 0.5;
	c *= 1.0 - smoothstep(0.18, 0.62, dot(edge, edge) * 1.35) * 0.8;
	COLOR = vec4(c, 1.0);
}
