// Used by the HitFlash component: blends everything a node draws toward one color.
shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Faint, see-through parts (like a shadow on the water) don't flash.
	float solid = smoothstep(0.3, 0.7, COLOR.a);
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_amount * solid);
}
