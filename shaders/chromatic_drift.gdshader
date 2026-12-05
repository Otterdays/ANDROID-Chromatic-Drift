shader_type canvas_item;

// Full-screen post-process Chromatic Drift shader for Godot 4.3.
// Keeps the player's active color channel locked in focus while the other two
// channels drift apart radially and horizontally.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float drift_strength : hint_range(0.0, 30.0) = 3.5;
uniform int active_channel : hint_range(0, 2) = 0;
uniform float scanline_alpha : hint_range(0.0, 0.4) = 0.06;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 center_dir = SCREEN_UV - vec2(0.5);
	float dist = length(center_dir);
	vec2 radial = dist > 0.001 ? normalize(center_dir) : vec2(1.0, 0.0);
	vec2 shift = (vec2(1.0, 0.25) + radial * dist * 2.0) * px * drift_strength;

	vec2 r_offset = active_channel == 0 ? vec2(0.0) : shift;
	vec2 g_offset = active_channel == 1 ? vec2(0.0) : -shift * 0.5;
	vec2 b_offset = active_channel == 2 ? vec2(0.0) : -shift;

	float r = texture(screen_texture, clamp(SCREEN_UV + r_offset, vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, clamp(SCREEN_UV + g_offset, vec2(0.0), vec2(1.0))).g;
	float b = texture(screen_texture, clamp(SCREEN_UV + b_offset, vec2(0.0), vec2(1.0))).b;

	vec3 col = vec3(r, g, b);

	// Subtle CRT/OLED scanlines
	float scan = sin(SCREEN_UV.y * 960.0 * 3.14159) * 0.5 + 0.5;
	col *= 1.0 - scanline_alpha * scan;

	// Brief flash on channel snap or damage
	col = mix(col, vec3(1.0), flash_amount * 0.35);

	COLOR = vec4(col, 1.0);
}
