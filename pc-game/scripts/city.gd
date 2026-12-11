extends Node3D

const BLOCK_SIZE := 64.0
const GRID_RADIUS := 4
const CITY_EDGE := 288.0
const INTERIOR_SITES := [
	Vector3(20.0, 0.0, 20.0),
	Vector3(148.0, 0.0, 20.0),
	Vector3(-148.0, 0.0, 20.0)
]

var rng := RandomNumberGenerator.new()
var building_colors := [
	Color("#b77c65"), Color("#c5a178"), Color("#7d8992"),
	Color("#b7ad9b"), Color("#687d80"), Color("#d0b786")
]
var glass_material: StandardMaterial3D
var road_material: StandardMaterial3D
var sidewalk_material: StandardMaterial3D
var interior_floor_material: StandardMaterial3D
var interior_zones: Array[Dictionary] = []

func _ready() -> void:
	rng.seed = 73421
	_make_materials()
	_make_environment()
	_make_ground_and_roads()
	_make_buildings()
	_make_interiors()
	_make_street_lights()

func _make_materials() -> void:
	glass_material = _material(Color("#91c8d0"), 0.32)
	glass_material.metallic = 0.12
	var asphalt := load("res://assets/textures/asphalt_base_color.png") as Texture2D
	if asphalt == null:
		push_error("Missing asphalt base-color texture.")
		return
	road_material = _textured_material(Color.WHITE, 0.94, asphalt)
	sidewalk_material = _textured_material(Color("#aaa69b"), 0.96, asphalt)
	interior_floor_material = _textured_material(Color("#c0b9a9"), 0.92, asphalt)

func _make_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#477795")
	sky_material.sky_horizon_color = Color("#d7b68d")
	sky_material.ground_bottom_color = Color("#333b3d")
	sky_material.ground_horizon_color = Color("#a18770")
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b7c8d2")
	environment.ambient_light_energy = 0.58
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color("#b8aca0")
	environment.fog_density = 0.0016
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	sun.light_color = Color("#ffe4bb")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _make_ground_and_roads() -> void:
	_static_box(Vector3(0.0, -0.5, 0.0), Vector3(CITY_EDGE * 2.0, 1.0, CITY_EDGE * 2.0), Color("#a39b87"), true)
	for lane in range(-GRID_RADIUS, GRID_RADIUS + 1):
		var offset := float(lane) * BLOCK_SIZE
		_visual_box(Vector3(0.0, 0.025, offset), Vector3(CITY_EDGE * 2.0, 0.05, 14.0), road_material)
		_visual_box(Vector3(offset, 0.026, 0.0), Vector3(14.0, 0.05, CITY_EDGE * 2.0), road_material)
		for side in [-1.0, 1.0]:
			_visual_box(Vector3(0.0, 0.055, offset + side * 9.0), Vector3(CITY_EDGE * 2.0, 0.1, 3.0), sidewalk_material)
			_visual_box(Vector3(offset + side * 9.0, 0.055, 0.0), Vector3(3.0, 0.1, CITY_EDGE * 2.0), sidewalk_material)

func _make_buildings() -> void:
	for block_x in range(-GRID_RADIUS, GRID_RADIUS):
		for block_z in range(-GRID_RADIUS, GRID_RADIUS):
			var center := Vector3((float(block_x) + 0.5) * BLOCK_SIZE, 0.0, (float(block_z) + 0.5) * BLOCK_SIZE)
			for offset_x in [-12.0, 12.0]:
				for offset_z in [-12.0, 12.0]:
					var position := Vector3(center.x + offset_x, 0.0, center.z + offset_z)
					if _is_interior_site(position):
						continue
					var width := rng.randf_range(16.0, 20.0)
					var depth := rng.randf_range(16.0, 20.0)
					var height := rng.randf_range(11.0, 31.0)
					if rng.randf() > 0.82:
						height += rng.randf_range(8.0, 18.0)
					var color: Color = building_colors[rng.randi_range(0, building_colors.size() - 1)]
					_building(position, Vector3(width, height, depth), color)

func _is_interior_site(position: Vector3) -> bool:
	for site in INTERIOR_SITES:
		if position.distance_to(site) < 0.1:
			return true
	return false

func _make_interiors() -> void:
	_make_interior(INTERIOR_SITES[0], "res://assets/environments/lena_garage.hdr", Color("#8b6348"), Color("#685647"))
	_make_interior(INTERIOR_SITES[1], "res://assets/environments/community_center.hdr", Color("#87908c"), Color("#6c6d63"))
	_make_interior(INTERIOR_SITES[2], "res://assets/environments/records_room.hdr", Color("#514b48"), Color("#49423d"))

func _make_interior(center: Vector3, panorama_path: String, wall_color: Color, floor_color: Color) -> void:
	var panorama := load(panorama_path) as Texture2D
	if panorama == null:
		push_error("Missing interior environment panorama: %s" % panorama_path)
		return

	var location := Node3D.new()
	location.position = center
	add_child(location)

	var wall_material := _material(wall_color, 0.9)
	wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var floor := _textured_material(floor_color, 0.95, load("res://assets/textures/asphalt_base_color.png") as Texture2D)
	_room_box(location, Vector3(0.0, -0.18, 0.0), Vector3(17.5, 0.36, 17.5), floor)
	_room_box(location, Vector3(0.0, 4.0, 8.5), Vector3(17.5, 8.0, 0.5), wall_material)
	_room_box(location, Vector3(-8.5, 4.0, 0.0), Vector3(0.5, 8.0, 17.5), wall_material)
	_room_box(location, Vector3(8.5, 4.0, 0.0), Vector3(0.5, 8.0, 17.5), wall_material)
	_room_box(location, Vector3(-5.75, 4.0, -8.5), Vector3(6.0, 8.0, 0.5), wall_material)
	_room_box(location, Vector3(5.75, 4.0, -8.5), Vector3(6.0, 8.0, 0.5), wall_material)
	_room_box(location, Vector3(0.0, 7.7, -8.5), Vector3(6.0, 0.6, 0.5), wall_material)
	_room_box(location, Vector3(0.0, 8.2, 0.0), Vector3(17.5, 0.4, 17.5), wall_material)

	var trim := _material(Color("#493d32"), 0.75)
	_room_box(location, Vector3(0.0, 0.2, -8.12), Vector3(6.1, 0.25, 0.12), trim)
	_room_box(location, Vector3(-8.12, 4.0, 0.0), Vector3(0.12, 8.0, 17.0), trim)
	_room_box(location, Vector3(8.12, 4.0, 0.0), Vector3(0.12, 8.0, 17.0), trim)

	for side in [-1.0, 1.0]:
		for depth in [-3.5, 3.5]:
			var window := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(0.08, 1.8, 2.4)
			pane.material = glass_material
			window.mesh = pane
			window.position = Vector3(side * 8.18, 4.7, depth)
			location.add_child(window)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 6.7, 0.0)
	light.light_color = Color("#ffd7a3")
	light.light_energy = 1.0
	light.omni_range = 19.0
	location.add_child(light)

	interior_zones.append({
		"center": center,
		"environment": _interior_environment(panorama)
	})

func _interior_environment(panorama: Texture2D) -> Environment:
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = panorama
	sky_material.energy_multiplier = 0.7
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = false
	return environment

func environment_at(position: Vector3) -> Environment:
	for zone in interior_zones:
		var center: Vector3 = zone.get("center", Vector3.ZERO)
		if absf(position.x - center.x) <= 8.25 and absf(position.z - center.z) <= 8.25 and position.y < 8.0:
			return zone.get("environment") as Environment
	return null

func _room_box(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = position
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	parent.add_child(body)

func _building(position: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = position
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position.y = size.y * 0.5
	body.add_child(shape)

	var facade := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color, 0.92)
	facade.mesh = mesh
	facade.position.y = size.y * 0.5
	body.add_child(facade)

	var floors := maxi(2, int(size.y / 3.5))
	for floor_index in range(floors):
		var windows := MeshInstance3D.new()
		var band := BoxMesh.new()
		band.size = Vector3(size.x * 0.68, 0.88, 0.13)
		band.material = glass_material
		windows.mesh = band
		windows.position = Vector3(0.0, 1.7 + float(floor_index) * 3.35, size.z * 0.5 + 0.04)
		body.add_child(windows)
	body.add_to_group("city_building")
	add_child(body)

func _make_street_lights() -> void:
	var pole_material := _material(Color("#34363a"), 0.72)
	var lamp_material := _material(Color("#ffe3a2"), 0.3)
	for x in range(-GRID_RADIUS, GRID_RADIUS + 1, 2):
		for z in range(-GRID_RADIUS, GRID_RADIUS + 1, 2):
			var point := Vector3(float(x) * BLOCK_SIZE + 5.5, 0.0, float(z) * BLOCK_SIZE + 5.5)
			_visual_box(point + Vector3(0, 3.0, 0), Vector3(0.18, 6.0, 0.18), pole_material)
			_visual_box(point + Vector3(0.65, 5.9, 0), Vector3(1.35, 0.16, 0.2), pole_material)
			_visual_box(point + Vector3(1.25, 5.75, 0), Vector3(0.5, 0.22, 0.4), lamp_material)

func _static_box(position: Vector3, size: Vector3, color: Color, collide: bool) -> void:
	var body := StaticBody3D.new()
	body.position = position
	if collide:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color, 0.95)
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	add_child(body)

func _visual_box(position: Vector3, size: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	add_child(mesh_instance)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	return result

func _textured_material(color: Color, roughness: float, texture: Texture2D) -> StandardMaterial3D:
	var result := _material(color, roughness)
	result.albedo_texture = texture
	result.uv1_triplanar = true
	result.uv1_scale = Vector3(0.22, 0.22, 0.22)
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result
