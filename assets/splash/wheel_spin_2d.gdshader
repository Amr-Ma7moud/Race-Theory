shader_type canvas_item;

uniform float spin_phase = 0.0;
uniform float spin_intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (spin_intensity <= 0.001 || tex.a <= 0.05) {
		COLOR = tex * COLOR;
	} else {
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		vec2 p = (UV - vec2(0.52, 0.50)) * vec2(1.0, 0.62);
		float r = length(p);
		// Animate subtle elliptical spokes on the cream hub without rotating the perspective silhouette
		float mask = smoothstep(0.66, 0.78, luma) * smoothstep(0.28, 0.16, r);
		float ang = atan(p.y, p.x);
		float spoke = 0.5 + 0.5 * sin(ang * 4.0 + spin_phase);
		vec3 rgb = mix(tex.rgb, tex.rgb * mix(0.76, 1.08, spoke), mask * spin_intensity);
		COLOR = vec4(rgb * COLOR.rgb, tex.a * COLOR.a);
	}
}
