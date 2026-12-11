extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const CityScript = preload("res://scripts/city.gd")
const StoryScript = preload("res://scripts/story.gd")

var player
var story
var city
var mission_title: Label
var mission_objective: Label
var chapter_label: Label
var target_marker: Node3D
var pickup_nodes: Array[Node3D] = []
var message_label: Label
var message_timer := 0.0
var prompt_label: Label

func _ready() -> void:
	city = Node3D.new()
	city.set_script(CityScript)
	add_child(city)

	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0.0, 0.08, 0.0)
	player.interact_requested.connect(_on_interact)
	add_child(player)

	_make_hud()

	story = Node.new()
	story.set_script(StoryScript)
	story.mission_changed.connect(_on_mission_changed)
	story.message_changed.connect(_on_message_changed)
	add_child(story)

	_make_npc("LENA  •  GARAGE", Vector3(17.5, 0.0, 21.5), Color("#df8f61"))
	_make_npc("MARCUS  •  COMMUNITY CENTER", Vector3(145.5, 0.0, 21.5), Color("#72a88d"))
	_make_pickups("supply", StoryScript.SUPPLY_SITES, Color("#d3a15e"))
	_make_pickups("ledger", StoryScript.LEDGER_SITES, Color("#85b8c2"))
	_make_marker()

func _process(delta: float) -> void:
	var local_environment: Environment = city.environment_at(player.global_position)
	if player.camera.environment != local_environment:
		player.camera.environment = local_environment
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""
	var target: Vector3 = story.target_position()
	var active := int(story.stage) < 5
	target_marker.visible = active
	if active:
		target_marker.position = target + Vector3(0.0, 0.1 + sin(Time.get_ticks_msec() * 0.002) * 0.25, 0.0)
		target_marker.get_node("Ring").rotation.y += delta * 1.2
	_collect_nearby_items()
	_update_prompt()

func _make_marker() -> void:
	target_marker = Node3D.new()
	var beam := MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.13
	beam_mesh.bottom_radius = 0.55
	beam_mesh.height = 3.0
	var beam_material := StandardMaterial3D.new()
	beam_material.albedo_color = Color("#55e0c3")
	beam_material.emission_enabled = true
	beam_material.emission = Color("#26bda0")
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.albedo_color.a = 0.32
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.mesh = beam_mesh
	beam.material_override = beam_material
	beam.position.y = 1.5
	target_marker.add_child(beam)

	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 0.9
	ring_mesh.rings = 12
	ring_mesh.ring_segments = 24
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color("#8ffff0")
	ring_material.emission_enabled = true
	ring_material.emission = Color("#29d9bb")
	ring.mesh = ring_mesh
	ring.material_override = ring_material
	ring.position.y = 0.18
	target_marker.add_child(ring)
	add_child(target_marker)

func _make_npc(label_text: String, point: Vector3, color: Color) -> void:
	var npc := Node3D.new()
	npc.position = point
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.43
	capsule.height = 1.7
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = color
	body_material.roughness = 0.84
	capsule.material = body_material
	body.mesh = capsule
	body.position.y = 0.86
	npc.add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head_mesh.material = _simple_material(Color("#d4a681"))
	head.mesh = head_mesh
	head.position.y = 1.95
	npc.add_child(head)

	var nameplate := Label3D.new()
	nameplate.text = label_text
	nameplate.position.y = 2.65
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.font_size = 34
	nameplate.outline_size = 8
	nameplate.modulate = Color("#fff1d2")
	npc.add_child(nameplate)
	add_child(npc)

func _make_pickups(kind: String, points: Array, color: Color) -> void:
	for index in range(points.size()):
		var item := Node3D.new()
		item.position = points[index]
		item.set_meta("kind", kind)
		item.set_meta("collected", false)

		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.9, 0.9, 0.9) if kind == "supply" else Vector3(0.52, 0.78, 0.08)
		mesh.material = _simple_material(color)
		mesh_instance.mesh = mesh
		mesh_instance.position.y = 0.7
		item.add_child(mesh_instance)
		var label := Label3D.new()
		label.text = "SUPPLIES" if kind == "supply" else "RECORD"
		label.position.y = 1.45
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 24
		label.modulate = Color("#fff1d2")
		item.add_child(label)
		add_child(item)
		pickup_nodes.append(item)

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(26.0, 26.0)
	panel.custom_minimum_size = Vector2(370.0, 130.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.075, 0.88)
	style.border_color = Color("#53d7bd")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	panel.add_child(stack)
	chapter_label = Label.new()
	chapter_label.add_theme_color_override("font_color", Color("#69ddc6"))
	chapter_label.add_theme_font_size_override("font_size", 13)
	stack.add_child(chapter_label)
	mission_title = Label.new()
	mission_title.add_theme_color_override("font_color", Color("#fff1d2"))
	mission_title.add_theme_font_size_override("font_size", 24)
	stack.add_child(mission_title)
	mission_objective = Label.new()
	mission_objective.add_theme_color_override("font_color", Color("#d4dde1"))
	mission_objective.add_theme_font_size_override("font_size", 16)
	mission_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(mission_objective)

	var controls := Label.new()
	controls.text = "WASD  Move     SHIFT  Run     SPACE  Jump     E  Interact     ESC  Cursor"
	controls.position = Vector2(28.0, 680.0)
	controls.add_theme_color_override("font_color", Color("#e8e4d7"))
	controls.add_theme_font_size_override("font_size", 15)
	root.add_child(controls)

	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position.y = -82.0
	prompt_label.size = Vector2(600.0, 42.0)
	prompt_label.add_theme_color_override("font_color", Color("#fff1d2"))
	prompt_label.add_theme_font_size_override("font_size", 21)
	root.add_child(prompt_label)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message_label.position.y = 30.0
	message_label.size = Vector2(900.0, 62.0)
	message_label.add_theme_color_override("font_color", Color("#fff1d2"))
	message_label.add_theme_font_size_override("font_size", 19)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message_label)

func _collect_nearby_items() -> void:
	for item in pickup_nodes:
		if bool(item.get_meta("collected")):
			continue
		var kind: String = item.get_meta("kind")
		var allowed := (kind == "supply" and int(story.stage) == 1) or (kind == "ledger" and int(story.stage) == 3)
		item.visible = allowed
		if allowed and player.global_position.distance_to(item.global_position) < 2.4:
			item.set_meta("collected", true)
			item.visible = false
			story.collect(kind)

func _update_prompt() -> void:
	var active := int(story.stage) == 0 or int(story.stage) == 2 or int(story.stage) == 4
	if active:
		var target: Vector3 = story.target_position()
		var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(target.x, target.z))
		prompt_label.text = "[E]  Talk / deliver" if distance < 4.2 else "Waypoint: %s  •  %.0f m" % [story.target_label(), distance]
	elif int(story.stage) == 1 or int(story.stage) == 3:
		var target: Vector3 = story.target_position()
		var distance := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(target.x, target.z))
		prompt_label.text = "Waypoint: %s  •  %.0f m" % [story.target_label(), distance]
	else:
		prompt_label.text = "Free roam  •  Bayview is yours"

func _on_interact() -> void:
	story.interact(player.global_position)

func _on_mission_changed(title: String, objective: String, chapter: String) -> void:
	mission_title.text = title
	mission_objective.text = objective
	chapter_label.text = chapter

func _on_message_changed(message: String) -> void:
	message_label.text = message
	message_timer = 5.0

func _simple_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
