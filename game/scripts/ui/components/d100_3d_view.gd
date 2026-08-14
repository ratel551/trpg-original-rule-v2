class_name D100ThreeDView
extends SubViewportContainer

## A visual-only D100. The authoritative roll is supplied by DiceService;
## this component never generates or changes gameplay results.

const SEGMENTS := 10
const BANDS := 10
const RADIUS := 0.92
const FLOOR_Y := -0.94

var _subviewport: SubViewport
var _die_root: Node3D
var _result_number: Label3D
var _face_numbers: Node3D
var _shadow: MeshInstance3D
var _rolling := false
var _elapsed := 0.0
var _duration := 1.2
var _angular_velocity := Vector3.ZERO
var _final_roll := 1


func _init() -> void:
	custom_minimum_size = Vector2(360, 190)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true


func _ready() -> void:
	_ensure_scene()


func _process(delta: float) -> void:
	if not _rolling or not is_instance_valid(_die_root):
		return
	_elapsed += delta
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	var remaining := 1.0 - progress
	var travel := 1.0 - pow(remaining, 2.6)
	var bounce := absf(sin(progress * PI * 5.0)) * 0.66 * pow(remaining, 1.25)
	var drift := sin(progress * PI * 2.0) * 0.22 * remaining
	_die_root.position = Vector3(lerpf(-1.75, 0.0, travel), bounce, drift)
	_die_root.rotation += _angular_velocity * delta * (0.2 + remaining * 0.8)
	_update_shadow(bounce, _die_root.position.x, drift)
	if progress >= 1.0:
		settle(_final_roll)


func start_roll(final_roll: int, duration: float) -> void:
	_ensure_scene()
	_final_roll = clampi(final_roll, 1, 100)
	_duration = maxf(duration, 0.1)
	_elapsed = 0.0
	_rolling = true
	_result_number.visible = false
	_face_numbers.visible = true
	_die_root.position = Vector3(-1.75, 0.15, 0.0)
	_die_root.rotation = Vector3(0.3, -0.7, 0.2)
	var seed_value := _final_roll * 0.071
	_angular_velocity = Vector3(
		9.6 + fmod(seed_value, 1.8),
		13.2 + fmod(seed_value * 1.7, 2.2),
		7.8 + fmod(seed_value * 2.3, 1.6)
	)
	_update_shadow(0.15, -1.75, 0.0)


func settle(final_roll: int) -> void:
	_ensure_scene()
	_final_roll = clampi(final_roll, 1, 100)
	_rolling = false
	_die_root.position = Vector3.ZERO
	_die_root.rotation = Vector3.ZERO
	_result_number.text = "100" if _final_roll == 100 else "%02d" % _final_roll
	_result_number.visible = true
	_face_numbers.visible = false
	_update_shadow(0.0, 0.0, 0.0)


func is_rolling() -> bool:
	return _rolling


func displayed_result() -> int:
	return _final_roll


func _ensure_scene() -> void:
	if is_instance_valid(_subviewport):
		return
	_subviewport = SubViewport.new()
	_subviewport.name = "D100Viewport"
	_subviewport.size = Vector2i(640, 320)
	_subviewport.transparent_bg = true
	_subviewport.own_world_3d = true
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_subviewport.msaa_3d = Viewport.MSAA_2X
	add_child(_subviewport)

	var world := Node3D.new()
	world.name = "D100World"
	_subviewport.add_child(world)
	_add_environment(world)
	_add_lights(world)
	_add_camera(world)
	_add_tray(world)
	_add_die(world)
	settle(_final_roll)


func _add_environment(world: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = UIPalette.DICE_IVORY_DARK
	environment.ambient_light_energy = 1.15
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	world.add_child(world_environment)


func _add_lights(world: Node3D) -> void:
	var fill := DirectionalLight3D.new()
	fill.light_color = UIPalette.DICE_KEY_LIGHT
	fill.light_energy = 1.15
	fill.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	world.add_child(fill)

	var key := OmniLight3D.new()
	key.light_color = UIPalette.DICE_KEY_LIGHT
	key.light_energy = 5.2
	key.omni_range = 8.0
	key.position = Vector3(-2.2, 3.0, 3.2)
	key.shadow_enabled = true
	world.add_child(key)

	var rim := OmniLight3D.new()
	rim.light_color = UIPalette.DICE_RIM_LIGHT
	rim.light_energy = 2.8
	rim.omni_range = 7.0
	rim.position = Vector3(2.8, 1.3, -2.0)
	world.add_child(rim)


func _add_camera(world: Node3D) -> void:
	var camera := Camera3D.new()
	camera.fov = 34.0
	camera.look_at_from_position(
		Vector3(0.0, 0.9, 4.3),
		Vector3(0.0, -0.05, 0.0)
	)
	camera.current = true
	world.add_child(camera)


func _add_tray(world: Node3D) -> void:
	var tray := MeshInstance3D.new()
	var tray_mesh := CylinderMesh.new()
	tray_mesh.top_radius = 2.65
	tray_mesh.bottom_radius = 2.72
	tray_mesh.height = 0.08
	tray_mesh.radial_segments = 48
	tray.mesh = tray_mesh
	tray.position.y = FLOOR_Y - 0.07
	var tray_material := StandardMaterial3D.new()
	tray_material.albedo_color = UIPalette.DICE_TRAY
	tray_material.metallic = 0.55
	tray_material.roughness = 0.5
	tray.material_override = tray_material
	world.add_child(tray)

	_shadow = MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.78
	shadow_mesh.bottom_radius = 0.78
	shadow_mesh.height = 0.012
	shadow_mesh.radial_segments = 40
	_shadow.mesh = shadow_mesh
	_shadow.position.y = FLOOR_Y
	var shadow_material := StandardMaterial3D.new()
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.albedo_color = UIPalette.DICE_SHADOW
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow.material_override = shadow_material
	world.add_child(_shadow)


func _add_die(world: Node3D) -> void:
	_die_root = Node3D.new()
	_die_root.name = "D100"
	world.add_child(_die_root)

	var die := MeshInstance3D.new()
	die.name = "HundredFacetMesh"
	die.mesh = _create_faceted_mesh()
	die.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_die_root.add_child(die)

	var facet_lines := MeshInstance3D.new()
	facet_lines.name = "FacetLines"
	facet_lines.mesh = _create_facet_line_mesh()
	_die_root.add_child(facet_lines)

	_face_numbers = Node3D.new()
	_face_numbers.name = "RollingFaceNumbers"
	_die_root.add_child(_face_numbers)
	_add_rolling_face_numbers()

	_result_number = Label3D.new()
	_result_number.name = "ResultFace"
	_result_number.position = Vector3(0.0, 0.0, RADIUS + 0.08)
	_result_number.pixel_size = 0.005
	_result_number.font_size = 62
	_result_number.outline_size = 5
	_result_number.modulate = UIPalette.DICE_INK
	_result_number.outline_modulate = Color(UIPalette.DICE_IVORY, 0.45)
	_result_number.double_sided = true
	var numeric_font := load("res://ui/fonts/font_numeric.tres") as Font
	if numeric_font:
		_result_number.font = numeric_font
	_die_root.add_child(_result_number)


func _add_rolling_face_numbers() -> void:
	var numeric_font := load("res://ui/fonts/font_numeric.tres") as Font
	var lower_lat := -PI * 0.5 + 0.085
	var upper_lat := PI * 0.5 - 0.085
	for band in BANDS:
		var latitude := lerpf(
			lower_lat,
			upper_lat,
			(float(band) + 0.5) / BANDS
		)
		for segment in range(0, SEGMENTS, 2):
			var angle := TAU * (float(segment) + 0.5) / SEGMENTS
			var normal := _sphere_point_at_radius(latitude, angle, 1.0)
			var tangent_up := Vector3.UP.slide(normal).normalized()
			var number := Label3D.new()
			number.text = "%02d" % (band * SEGMENTS + segment + 1)
			number.position = normal * (RADIUS + 0.018)
			number.basis = Basis.looking_at(-normal, tangent_up)
			number.pixel_size = 0.00235
			number.font_size = 28
			number.outline_size = 2
			number.modulate = UIPalette.DICE_INK
			number.outline_modulate = Color(UIPalette.DICE_IVORY, 0.35)
			number.double_sided = false
			if numeric_font:
				number.font = numeric_font
			_face_numbers.add_child(number)


func _create_faceted_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.albedo_color = UIPalette.DICE_IVORY
	material.metallic = 0.42
	material.roughness = 0.32
	surface.set_material(material)

	var lower_lat := -PI * 0.5 + 0.085
	var upper_lat := PI * 0.5 - 0.085
	for band in BANDS:
		var latitude_a := lerpf(lower_lat, upper_lat, float(band) / BANDS)
		var latitude_b := lerpf(lower_lat, upper_lat, float(band + 1) / BANDS)
		for segment in SEGMENTS:
			var angle_a := TAU * float(segment) / SEGMENTS
			var angle_b := TAU * float(segment + 1) / SEGMENTS
			var a := _sphere_point(latitude_a, angle_a)
			var b := _sphere_point(latitude_a, angle_b)
			var c := _sphere_point(latitude_b, angle_b)
			var d := _sphere_point(latitude_b, angle_a)
			_add_facet(surface, a, b, c, d)

	var south := Vector3(0.0, -RADIUS, 0.0)
	var north := Vector3(0.0, RADIUS, 0.0)
	for segment in SEGMENTS:
		var angle_a := TAU * float(segment) / SEGMENTS
		var angle_b := TAU * float(segment + 1) / SEGMENTS
		_add_triangle(
			surface,
			south,
			_sphere_point(lower_lat, angle_b),
			_sphere_point(lower_lat, angle_a)
		)
		_add_triangle(
			surface,
			north,
			_sphere_point(upper_lat, angle_a),
			_sphere_point(upper_lat, angle_b)
		)
	return surface.commit()


func _create_facet_line_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(UIPalette.DICE_INK, 0.62)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.set_material(line_material)
	var lower_lat := -PI * 0.5 + 0.085
	var upper_lat := PI * 0.5 - 0.085
	var line_radius := RADIUS + 0.006
	for band in BANDS + 1:
		var latitude := lerpf(lower_lat, upper_lat, float(band) / BANDS)
		for segment in SEGMENTS:
			var angle_a := TAU * float(segment) / SEGMENTS
			var angle_b := TAU * float(segment + 1) / SEGMENTS
			surface.add_vertex(_sphere_point_at_radius(latitude, angle_a, line_radius))
			surface.add_vertex(_sphere_point_at_radius(latitude, angle_b, line_radius))
	for segment in SEGMENTS:
		var angle := TAU * float(segment) / SEGMENTS
		surface.add_vertex(Vector3(0.0, -line_radius, 0.0))
		surface.add_vertex(_sphere_point_at_radius(lower_lat, angle, line_radius))
		for band in BANDS:
			var latitude_a := lerpf(lower_lat, upper_lat, float(band) / BANDS)
			var latitude_b := lerpf(
				lower_lat,
				upper_lat,
				float(band + 1) / BANDS
			)
			surface.add_vertex(
				_sphere_point_at_radius(latitude_a, angle, line_radius)
			)
			surface.add_vertex(
				_sphere_point_at_radius(latitude_b, angle, line_radius)
			)
		surface.add_vertex(_sphere_point_at_radius(upper_lat, angle, line_radius))
		surface.add_vertex(Vector3(0.0, line_radius, 0.0))
	return surface.commit()


func _sphere_point(latitude: float, angle: float) -> Vector3:
	return _sphere_point_at_radius(latitude, angle, RADIUS)


func _sphere_point_at_radius(
	latitude: float,
	angle: float,
	radius: float
) -> Vector3:
	var ring_radius := cos(latitude) * radius
	return Vector3(
		sin(angle) * ring_radius,
		sin(latitude) * radius,
		cos(angle) * ring_radius
	)


func _add_facet(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3
) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, b, c, a, c, d]:
		surface.set_normal(normal)
		surface.add_vertex(point)


func _add_triangle(
	surface: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3
) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(point)


func _update_shadow(height: float, x_position: float, z_position: float) -> void:
	if not is_instance_valid(_shadow):
		return
	_shadow.position.x = x_position
	_shadow.position.z = z_position
	var shadow_scale := lerpf(1.0, 0.52, clampf(height / 0.66, 0.0, 1.0))
	_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale * 0.72)
