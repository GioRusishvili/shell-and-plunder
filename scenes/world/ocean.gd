class_name Ocean
extends Polygon2D
## The sea. Its shader does the drawing; this script only passes on what the shader can't know.


## Shows a current running back toward the middle, starting `radius` from the point (0, 0) and
## at its strongest `width` farther out.
func show_edge(radius: float, width: float) -> void:
	var shader_material: ShaderMaterial = material as ShaderMaterial
	shader_material.set_shader_parameter(&"edge_radius", radius)
	shader_material.set_shader_parameter(&"edge_width", width)
