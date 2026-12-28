shader_type canvas_item;

// A whirlpool, seen from above: rings of darker and darker water with arms of foam that wind
// into the middle. There is no picture behind it: every pixel asks "how far am I from the
// middle, and in which direction?", and those two numbers decide its color.
// Default colors match the whirlpool colors in scripts/palette.gd.

/** Size of the whirlpool, from the middle to where nothing is left to see, in pixels. */
uniform float radius = 800.0;
uniform vec4 rim_color : source_color = vec4(0.110, 0.455, 0.690, 1.0);
uniform vec4 deep_color : source_color = vec4(0.031, 0.118, 0.259, 1.0);
uniform vec4 foam_color : source_color = vec4(0.769, 0.945, 1.0, 0.8);
/** How many arms of foam there are. Whole numbers only, or there is a crack on the left side. */
uniform int arms : hint_range(1, 12) = 5;
/** How tightly the arms are wound up. 0 = straight, like the spokes of a wheel. */
uniform float twist = 7.0;
/** Turns per second. */
uniform float turn_speed = 0.09;
/** 0 = asleep. 1 = something is awake down there: the water gets darker. */
uniform float stir : hint_range(0.0, 1.0) = 0.0;

varying vec2 from_middle;

void vertex() {
	from_middle = VERTEX;  // the node stands in the middle, so this is already the way from there
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// The same smooth random hills as in the ocean's shader.
float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float top = mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x);
	float bottom = mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), u.x);
	return mix(top, bottom, u.y);
}

void fragment() {
	float soft = fwidth(from_middle.x);  // world size of one screen pixel

	// 1) Polar coordinates: a distance and a direction, instead of x and y.
	float far = length(from_middle);
	float angle = atan(from_middle.y, from_middle.x);  // -PI to PI, clockwise on the screen
	float depth = 1.0 - far / radius;  // 0 at the rim, 1 in the middle

	// 2) Bend them into a spiral. Without the logarithm, this counts the arms around the circle, like
	// the spokes of a wheel. Taking away more and more the farther out a pixel is winds the spokes up,
	// and taking away the time turns the wheel.
	float spiral = float(arms) * (angle - TIME * turn_speed * TAU) / TAU - twist * log(far + 40.0) / TAU * 2.0;
	float across = abs(fract(spiral) - 0.5) * 2.0;  // 0 in the middle of an arm, 1 halfway to the next

	// 3) Rings of flat color. The arms push their edges in and out, so they aren't plain circles.
	float bent_depth = depth + 0.035 * (1.0 - across) + 0.03 * stir;
	float edge = soft / radius * 1.5;
	float ring_1 = smoothstep(0.10 - edge, 0.10 + edge, bent_depth);
	float ring_2 = smoothstep(0.32 - edge, 0.32 + edge, bent_depth);
	float ring_3 = smoothstep(0.55 - edge, 0.55 + edge, bent_depth);
	float ring_4 = smoothstep(0.77 - edge, 0.77 + edge, bent_depth);
	float darkness = (ring_2 + ring_3 + ring_4) / 3.0;
	vec3 color = mix(rim_color.rgb, deep_color.rgb, darkness * mix(0.8, 1.0, stir));
	float alpha = 0.45 * ring_1 + 0.25 * ring_2 + 0.2 * ring_3 + 0.1 * ring_4;

	// 4) Foam along the arms: thinner toward the rim and the middle, and torn into pieces by noise
	// that turns along with it.
	float turned = TIME * turn_speed * TAU;
	vec2 with_the_arms = mat2(vec2(cos(turned), -sin(turned)), vec2(sin(turned), cos(turned))) * from_middle;
	float torn = value_noise(with_the_arms / 60.0);
	float width = 0.16 * smoothstep(0.02, 0.3, depth) * smoothstep(0.93, 0.7, depth) * smoothstep(0.35, 0.65, torn);
	float line_edge = fwidth(far) * float(arms) / max(far, 60.0);
	float foam = (1.0 - smoothstep(width - line_edge, width + line_edge, across)) * step(0.01, width);
	color = mix(color, foam_color.rgb, foam * foam_color.a);
	alpha = max(alpha, foam * foam_color.a);

	COLOR = vec4(color, alpha);
}
