shader_type canvas_item;

// Full-screen post-process Chromatic Drift shader for Godot 4.3.
// Keeps the player's active color channel locked in focus while the other two
// channels drift apart. Extra juice (zero extra texture taps): active-color
// tint wash on darks, vignette, low-HP danger edges, fever speed streaks,
// FEVER gold wash, damage glitch, and a tinted flash. Still exactly 3 taps.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float drift_strength : hint_range(0.0, 30.0) = 2.5;
uniform int active_channel : hint_range(0, 2) = 0;
uniform float scanline_alpha : hint_range(0.0, 0.4) = 0.02;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_tint : source_color = vec3(1.0);
uniform vec3 active_color : source_color = vec3(1.0, 0.18, 0.42);
uniform float tint_amount : hint_range(0.0, 0.5) = 0.045;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.24;
uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float fever_glow : hint_range(0.0, 1.0) = 0.0;
uniform float speed_lines : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 center_dir = SCREEN_UV - vec2(0.5);
	float dist = length(center_dir);
	vec2 radial = dist > 0.001 ? normalize(center_dir) : vec2(1.0, 0.0);
	float breathe = 0.9 + 0.1 * sin(TIME * 2.2);
	vec2 shift = (vec2(1.0, 0.25) + radial * dist * 2.0) * px * drift_strength * breathe;

	// Damage glitch: horizontal row jitter, scaled by flash.
	vec2 glitch = vec2(sin(SCREEN_UV.y * 220.0 + TIME * 80.0), 0.0) * px * glitch_amount * 9.0;

	vec2 r_offset = (active_channel == 0 ? vec2(0.0) : shift) + glitch;
	vec2 g_offset = (active_channel == 1 ? vec2(0.0) : -shift * 0.5) + glitch * 0.6;
	vec2 b_offset = (active_channel == 2 ? vec2(0.0) : -shift) - glitch;

	float r = texture(screen_texture, clamp(SCREEN_UV + r_offset, vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, clamp(SCREEN_UV + g_offset, vec2(0.0), vec2(1.0))).g;
	float b = texture(screen_texture, clamp(SCREEN_UV + b_offset, vec2(0.0), vec2(1.0))).b;

	vec3 col = vec3(r, g, b);

	// Active-channel tint wash, mostly on dark pixels so hazards keep hue.
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col += active_color * (1.0 - lum) * tint_amount;

	// Subtle CRT/OLED scanlines
	float scan = sin(SCREEN_UV.y * 960.0 * 3.14159) * 0.5 + 0.5;
	col *= 1.0 - scanline_alpha * scan;

	// Vignette + low-HP danger edge pulse.
	float vig = smoothstep(0.5, 1.05, dist * 1.35);
	col *= 1.0 - vig * vignette_strength;
	float danger_edge = vig * danger_pulse * (0.6 + 0.4 * sin(TIME * 6.0));
	col = mix(col, vec3(0.55, 0.02, 0.08), clamp(danger_edge, 0.0, 0.6));

	// Vertical speed streaks (stronger far from center).
	float lines = smoothstep(0.72, 1.0, sin(SCREEN_UV.x * 260.0) * 0.5 + 0.5);
	float flow = 0.5 + 0.5 * sin(dist * 40.0 - TIME * 14.0);
	col += active_color * lines * flow * smoothstep(0.3, 0.95, dist) * speed_lines * 0.22;

	// FEVER gold wash.
	col = mix(col, col * vec3(1.28, 1.08, 0.52) + vec3(0.07, 0.045, 0.0), fever_glow * 0.32);

	// Brief tinted flash on channel snap / damage.
	col = mix(col, flash_tint, flash_amount * 0.22);

	COLOR = vec4(col, 1.0);
}
