extends Node3D

const BLOCK_SIZE := 64.0
const GRID_RADIUS := 4
const CITY_EDGE := 288.0

var rng := RandomNumberGenerator.new()
var building_colors := [
	Color("#b77c65"), Color("#c5a178"), Color("#7d8992"),
	Color("#b7ad9b"), Color("#687d80"), Color("#d0b786")
]
var glass_material: StandardMaterial3D
var road_material: StandardMaterial3D
var sidewalk_material: StandardMaterial3D

func _ready() -> void:
	rng.seed = 73421
	_make_materials()
	_make_environment()
	_make_ground_and_roads()
	_make_buildings()
	_make_street_lights()

func _make_materials() -> void:
	glass_material = _material(Color("#91c8d0"), 0.32)
	road_material = _material(Color("#343a42"), 0.94)
	sidewalk_material = _material(Color("#85847e"), 0.95)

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
					var width := rng.randf_range(16.0, 20.0)
					var depth := rng.randf_range(16.0, 20.0)
					var height := rng.randf_range(11.0, 31.0)
					if rng.randf() > 0.82:
						height += rng.randf_range(8.0, 18.0)
					var color: Color = building_colors[rng.randi_range(0, building_colors.size() - 1)]
					_building(center + Vector3(offset_x, 0.0, offset_z), Vector3(width, height, depth), color)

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
