shader_type canvas_item;

// The open sea: soft light and dark patches that drift slowly, plus little "~" wave
// marks that bob and fade. Everything is computed from each pixel's position in the
// world, so the pattern stays put while the camera glides over it. That is what lets
// you see your own speed.
// Default colors match Palette.OCEAN, OCEAN_DEEP and FOAM in scripts/palette.gd.

uniform vec4 shallow_color : source_color = vec4(0.204, 0.706, 0.871, 1.0);
uniform vec4 deep_color : source_color = vec4(0.137, 0.573, 0.784, 1.0);
uniform vec4 wave_color : source_color = vec4(0.769, 0.945, 1.0, 0.85);
/** Size of the light and dark color patches, in pixels. */
uniform float patch_size = 900.0;
/** Distance between wave marks, in pixels. */
uniform float wave_spacing = 150.0;
/** Average length of one wave mark, in pixels. */
uniform float wave_length = 30.0;
/** How tall the bumps of a wave mark are, in pixels. */
uniform float wave_height = 3.5;
/** Line width of the wave marks, in pixels. */
uniform float wave_line_width = 3.6;
/** Share of the grid cells that get a wave mark. */
uniform float wave_density : hint_range(0.0, 1.0) = 0.55;

group_uniforms edge;
/** Distance from the world's middle at which the current begins, in pixels. 0 = no current. */
uniform float edge_radius = 0.0;
/** How much farther out the current is at its strongest, in pixels. */
uniform float edge_width = 800.0;
uniform vec4 edge_color : source_color = vec4(0.090, 0.369, 0.588, 1.0);
/** How fast the streaks run toward the middle, in pixels per second. */
uniform float streak_speed = 260.0;
group_uniforms;

// A "varying" is calculated per corner in vertex() and blended for every pixel in fragment().
varying vec2 world_position;

void vertex() {
	// MODEL_MATRIX turns this node's local coordinates into world coordinates.
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// A cheap pseudo-random number in [0, 1) for each 2D grid cell.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth random hills: blends the random values at the four surrounding grid corners.
float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// How strongly point p (relative to the mark's center) lies on a little "~" line.
// Returns 0 to 1. `soft` is about one screen pixel, for smooth edges.
float squiggle(vec2 p, float half_length, float soft) {
	float k = PI / half_length;  // one full up-and-down wave along the mark
	float curve_y = wave_height * sin(k * p.x);
	float slope = wave_height * k * cos(k * p.x);
	// Vertical distance to the curve, corrected for its slope to get the true distance.
	float dist = abs(p.y - curve_y) / sqrt(1.0 + slope * slope);
	float half_width = wave_line_width * 0.5;
	float line = 1.0 - smoothstep(half_width - soft, half_width + soft, dist);
	float rounded_ends = 1.0 - smoothstep(half_length - 3.0, half_length, abs(p.x));
	return line * rounded_ends;
}

// How strongly a point lies on a streak of foam running toward the world's middle.
// `from_middle` is its distance from the middle. Returns 0 to 1.
float streak(vec2 p, float from_middle, float soft) {
	// A grid bent into a circle: columns side by side around the edge, rows along the way in.
	// Adding time to the distance makes the whole pattern slide inward.
	float columns = floor(TAU * edge_radius / 70.0);
	vec2 grid = vec2((atan(p.y, p.x) / TAU + 0.5) * columns, 0.0);
	float column = floor(grid.x);
	grid.y = (from_middle + TIME * streak_speed) / 420.0 + hash(vec2(column, 7.0));
	float chance = hash(vec2(column, floor(grid.y)));
	float across = (fract(grid.x) - 0.5) * TAU * from_middle / columns;  // back to pixels
	float along = fract(grid.y);
	float half_width = 2.2 * smoothstep(0.1, 0.4, along) * smoothstep(0.75, 0.55, along);
	float line = 1.0 - smoothstep(half_width - soft, half_width + soft, abs(across));
	return line * step(chance, 0.5) * step(0.1, along) * step(along, 0.75);
}

void fragment() {
	// fwidth() compares this pixel with its neighbors, so it must run before any `if`:
	// inside an `if` that neighboring pixels disagree on, it returns garbage.
	float soft = fwidth(world_position.x);  // world size of one screen pixel

	// 1) Base color: two layers of noise drifting slowly in different directions.
	vec2 p = world_position / patch_size;
	float n = 0.65 * value_noise(p + TIME * vec2(0.020, 0.012))
			+ 0.35 * value_noise(p * 2.7 - TIME * vec2(0.015, 0.025));
	vec3 color = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.3, 0.7, n));

	// 2) Wave marks: the world is split into square cells, and some cells get a wave.
	vec2 cell = floor(world_position / wave_spacing);
	float r1 = hash(cell);
	float r2 = hash(cell + 31.7);
	if (r1 < wave_density) {
		// A random spot in the middle of the cell, so the mark is never cut off at the edge.
		vec2 center = (cell + 0.3 + 0.4 * vec2(r2, fract(r1 * 13.7))) * wave_spacing;
		center += vec2(sin(TIME * 0.7 + r1 * 20.0) * 4.0, sin(TIME * 1.6 + r2 * 6.283) * 2.5);  // bob and drift
		float fade = 0.55 + 0.45 * sin(TIME * 0.9 + r1 * 40.0);  // slowly fades in and out
		float half_length = 0.5 * wave_length * mix(0.8, 1.2, r2);
		vec2 d = world_position - center;
		float mark = squiggle(d, half_length, soft);
		// Half of the marks get a shorter second line below, making a "≈".
		if (r2 > 0.5) {
			mark = max(mark, squiggle(d - vec2(5.0, 10.0), half_length * 0.6, soft));
		}
		color = mix(color, wave_color.rgb, mark * fade * wave_color.a);
	}

	// 3) Past the edge of the map: darker water, with streaks showing which way it runs.
	float from_middle = length(world_position);
	if (edge_radius > 0.0 && from_middle > edge_radius) {
		float strength = clamp((from_middle - edge_radius) / edge_width, 0.0, 1.0);
		color = mix(color, edge_color.rgb, 0.75 * strength);
		float foam = streak(world_position, from_middle, soft);
		color = mix(color, wave_color.rgb, foam * wave_color.a * smoothstep(0.0, 0.25, strength));
	}

	COLOR = vec4(color, 1.0);
}
