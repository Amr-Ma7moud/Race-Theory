shader_type canvas_item;

uniform float track_reveal : hint_range(0.0, 1.0) = 1.0;
uniform float markings_reveal : hint_range(0.0, 1.0) = 1.0;

const vec3 ASPHALT_RGB = vec3(0.212, 0.231, 0.275);
const vec3 REVEAL_GLOW = vec3(1.0, 0.56, 0.14);

bool is_asphalt_px(vec4 c) {
	return c.a > 0.8 && c.r > 0.12 && c.r < 0.36 && c.g > 0.12 && c.g < 0.38 && c.b > 0.14 && c.b < 0.42;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (track_reveal <= 0.001 || tex.a <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float wipe = smoothstep(track_reveal + 0.025, track_reveal - 0.035, UV.x);
		if (track_reveal >= 0.999) {
			wipe = 1.0;
		}

		vec3 rgb = tex.rgb;
		// Independently reveal thin interior dashed road markings when markings_reveal < 1.0
		if (markings_reveal < 0.999) {
			float is_cream = step(0.75, tex.r) * step(0.72, tex.g) * step(0.60, tex.b);
			if (is_cream > 0.5) {
				bool up_asp = is_asphalt_px(texture(TEXTURE, UV + vec2(0.0, -0.055)));
				bool dn_asp = is_asphalt_px(texture(TEXTURE, UV + vec2(0.0, 0.055)));
				bool lf_asp = is_asphalt_px(texture(TEXTURE, UV + vec2(-0.022, 0.0)));
				bool rt_asp = is_asphalt_px(texture(TEXTURE, UV + vec2(0.022, 0.0)));
				if ((up_asp && dn_asp) || (lf_asp && rt_asp)) {
					float m_wipe = smoothstep(markings_reveal + 0.03, markings_reveal - 0.03, UV.x);
					m_wipe *= step(0.005, markings_reveal);
					rgb = mix(ASPHALT_RGB, tex.rgb, m_wipe);
				}
			}
		}

		// Subtle leading-edge accent during progressive track reveal
		float edge = smoothstep(0.05, 0.0, abs(UV.x - track_reveal)) * step(track_reveal, 0.995) * wipe;
		rgb += REVEAL_GLOW * edge * 0.25;

		COLOR = vec4(rgb * COLOR.rgb, tex.a * wipe * COLOR.a);
	}
}
