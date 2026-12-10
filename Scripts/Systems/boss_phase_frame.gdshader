shader_type canvas_item;
render_mode unshaded;

uniform vec4 accent : source_color = vec4(0.65, 0.42, 0.25, 1.0);
uniform float matte_height = 0.1;

void fragment() {
	float strength = COLOR.a;
	vec2 p = UV * 2.0 - 1.0;
	float corners = smoothstep(0.40, 1.38, length(p * vec2(0.88, 1.0)));
	float edge = min(UV.y, 1.0 - UV.y);
	float boundary = matte_height * strength;
	float matte = 1.0 - smoothstep(boundary - 0.020, boundary + 0.010, edge);
	float rim = 1.0 - smoothstep(0.001, 0.009, abs(edge - boundary));
	vec3 ink = mix(vec3(0.018, 0.014, 0.024), accent.rgb, 0.065 + 0.19 * rim);
	COLOR = vec4(ink, strength * max(0.46 * corners, 0.88 * matte));
}
