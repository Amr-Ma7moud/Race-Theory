shader_type canvas_item;

uniform float unfold_progress : hint_range(0.0, 1.0) = 1.0;
uniform float wave_amplitude : hint_range(0.0, 0.08) = 0.022;
uniform float wave_speed : hint_range(0.0, 12.0) = 4.8;

varying vec2 v_uv;

const vec2 TEX_SIZE = vec2(403.0, 265.0);
const vec2 PAD_PX = vec2(18.0, 40.0);
const float POLE_U = 30.0 / 403.0;

void vertex() {
	vec2 dir = UV - vec2(0.5);
	VERTEX += dir * PAD_PX;
	vec2 scale_uv = (TEX_SIZE + PAD_PX) / TEX_SIZE;
	v_uv = vec2(0.5) + dir * scale_uv;
}

void fragment() {
	if (unfold_progress <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		// Unfold horizontally from the pole attachment seam (POLE_U)
		float sample_x = v_uv.x;
		if (v_uv.x > POLE_U && unfold_progress < 0.999) {
			sample_x = POLE_U + (v_uv.x - POLE_U) / max(unfold_progress, 0.001);
		}

		float pin = smoothstep(POLE_U, 1.0, sample_x);
		float wave = sin(sample_x * 9.5 - TIME * wave_speed + v_uv.y * 2.2)
				   + cos(sample_x * 16.0 - TIME * (wave_speed * 1.35)) * 0.28;

		// Slight upward droop while unfolding
		float droop = (1.0 - unfold_progress) * 0.08 * pin;
		vec2 uv_sample = vec2(
			sample_x - abs(wave) * wave_amplitude * 0.12 * pin,
			v_uv.y + wave * wave_amplitude * pin - droop
		);

		if (uv_sample.x < 0.0 || uv_sample.x > 1.0 || uv_sample.y < 0.0 || uv_sample.y > 1.0) {
			COLOR = vec4(0.0);
		} else {
			vec4 tex = texture(TEXTURE, uv_sample);
			float shade = 1.0 + wave * 0.065 * pin;
			COLOR = vec4(clamp(tex.rgb * shade, 0.0, 1.0) * COLOR.rgb, tex.a * COLOR.a);
		}
	}
}
