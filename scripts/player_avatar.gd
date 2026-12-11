extends CharacterBody3D

var peer_id: int = 0
var display_name: String = "Citizen"
var job_title: String = "Resident"
var is_local_player: bool = false
var follow_camera: Camera3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 1.8
	body.mesh = body_mesh
	body.position.y = 0.9
	body.material_override = _material(Color(0.18, 0.42, 0.72))
	add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head.mesh = head_mesh
	head.position.y = 1.95
	head.material_override = _material(Color(0.83, 0.66, 0.51))
	add_child(head)

	var name_tag := Label3D.new()
	name_tag.name = "NameTag"
	name_tag.text = display_name + "  ·  " + job_title
	name_tag.position.y = 2.45
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.font_size = 32
	name_tag.outline_size = 8
	add_child(name_tag)

	if is_local_player:
		follow_camera = Camera3D.new()
		follow_camera.position = Vector3(0, 4.5, 7.5)
		follow_camera.rotation_degrees.x = -25
		follow_camera.current = true
		add_child(follow_camera)


func _process(delta: float) -> void:
	if follow_camera:
		var camera_position := Vector3(0, 1.8, 4.5) if global_position.y < -1.0 else Vector3(0, 4.5, 7.5)
		var camera_angle := -12.0 if global_position.y < -1.0 else -25.0
		follow_camera.position = follow_camera.position.lerp(camera_position, delta * 5.0)
		follow_camera.rotation_degrees.x = lerpf(follow_camera.rotation_degrees.x, camera_angle, delta * 5.0)


func set_display_name(value: String) -> void:
	display_name = value
	_refresh_name_tag()


func set_job(value: String) -> void:
	job_title = value
	_refresh_name_tag()


func _refresh_name_tag() -> void:
	var name_tag := get_node_or_null("NameTag") as Label3D
	if name_tag:
		name_tag.text = display_name + "  ·  " + job_title


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
