extends Node3D

const PORT: int = 2456
const MAX_PLAYERS: int = 32
const PLAYER_SPEED: float = 6.0
const AVATAR_SCRIPT: Script = preload("res://scripts/player_avatar.gd")

var players: Dictionary = {}
var input_by_peer: Dictionary = {}
var name_by_peer: Dictionary = {}
var job_by_peer: Dictionary = {}
var active_calls: Dictionary = {}
var next_call_id: int = 1
var network_timer: float = 0.0
var client_input_timer: float = 0.0
var chat_log: Label
var dispatch_log: Label
var chat_entry: LineEdit
var address_entry: LineEdit
var name_entry: LineEdit
var status_label: Label
var connection_panel: PanelContainer


func _ready() -> void:
	_register_input()
	_build_city()
	_build_interface()
	if "--server" in OS.get_cmdline_user_args():
		_start_server(true)


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null:
		return

	var local_id := multiplayer.get_unique_id()
	if Input.is_action_just_pressed("interact"):
		_roleplay_action()
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if multiplayer.is_server():
		if players.has(local_id):
			input_by_peer[local_id] = direction
		_simulate_players(delta)
		network_timer += delta
		if network_timer >= 0.08:
			network_timer = 0.0
			_broadcast_positions()
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		client_input_timer += delta
		if client_input_timer >= 0.05:
			client_input_timer = 0.0
			submit_input.rpc_id(1, direction)


func _register_input() -> void:
	var actions := {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_back": KEY_S
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = actions[action]
		InputMap.action_add_event(action, event)
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
	var interact_key := InputEventKey.new()
	interact_key.physical_keycode = KEY_E
	InputMap.action_add_event("interact", interact_key)


func _build_city() -> void:
	var environment := WorldEnvironment.new()
	var world_environment := Environment.new()
	world_environment.background_mode = Environment.BG_SKY
	world_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.ambient_light_color = Color(0.72, 0.79, 0.83)
	world_environment.ambient_light_energy = 0.65
	environment.environment = world_environment
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 1.1
	add_child(sun)

	_add_box("City Ground", Vector3(0, -0.5, 0), Vector3(100, 1, 100),
		Color(0.28, 0.42, 0.29))
	_add_box("Main Road", Vector3(0, 0.02, 0), Vector3(12, 0.08, 68),
		Color(0.16, 0.17, 0.18))
	_add_box("Cross Street", Vector3(0, 0.03, 0), Vector3(100, 0.08, 12),
		Color(0.16, 0.17, 0.18))
	for side in [-1, 1]:
		for z in [-17.0, 17.0]:
			_add_box("City Building", Vector3(float(side * 20), 4.0, z),
				Vector3(13, 8, 13), Color(0.48, 0.38, 0.30))
			_add_box("City Building", Vector3(float(side * 37), 3.0, z),
				Vector3(11, 6, 12), Color(0.43, 0.48, 0.53))
	_add_box("Town Hall", Vector3(0, 3.5, -31), Vector3(17, 7, 11),
		Color(0.63, 0.54, 0.39))
	_add_location("POLICE HEADQUARTERS", Vector3(-35, 0, -40), Vector3(16, 8, 12),
		Color(0.20, 0.31, 0.47), Color(0.57, 0.78, 1.0))
	_add_location("FBI FIELD OFFICE", Vector3(35, 0, -40), Vector3(16, 9, 12),
		Color(0.25, 0.29, 0.34), Color(0.86, 0.88, 0.92))
	_add_location("BRI UNIT", Vector3(0, 0, -40), Vector3(16, 7, 12),
		Color(0.31, 0.35, 0.31), Color(0.85, 0.83, 0.64))
	_add_location("MAFIA HQ", Vector3(-35, 0, 40), Vector3(16, 7, 12),
		Color(0.34, 0.23, 0.22), Color(0.93, 0.66, 0.59))
	_add_location("GANG HQ", Vector3(35, 0, 40), Vector3(16, 6, 12),
		Color(0.30, 0.25, 0.39), Color(0.78, 0.68, 0.98))

	_add_box("Hidden Villa", Vector3(0, 1.8, 40), Vector3(16, 3.6, 12),
		Color(0.68, 0.60, 0.43))
	_add_box("Underground Black Market Room", Vector3(0, -4.0, 40),
		Vector3(14, 5, 10), Color(0.17, 0.16, 0.15))
	_add_box("Villa Cellar Floor", Vector3(0, -6.6, 40), Vector3(14, 0.2, 10),
		Color(0.30, 0.28, 0.25))
	_add_box("Villa Cellar Rear Wall", Vector3(0, -4.0, 44.8), Vector3(14, 5, 0.3),
		Color(0.24, 0.22, 0.20))
	_add_box("Villa Cellar Side Wall", Vector3(-6.8, -4.0, 40), Vector3(0.3, 5, 10),
		Color(0.24, 0.22, 0.20))
	_add_box("Villa Cellar Side Wall", Vector3(6.8, -4.0, 40), Vector3(0.3, 5, 10),
		Color(0.24, 0.22, 0.20))
	_add_box("Villa Entrance Hatch", Vector3(0, 0.06, 32.8), Vector3(3, 0.15, 2.4),
		Color(0.20, 0.18, 0.15))
	_add_sign("UNDERGROUND BLACK MARKET", Vector3(0, 1.6, 32.0), Color(1.0, 0.72, 0.36))
	_add_sign("HIDDEN VILLA", Vector3(0, 4.2, 40), Color(0.95, 0.84, 0.61))

	for z in range(-26, 27, 8):
		_add_box("Road Marking", Vector3(0, 0.08, float(z)), Vector3(0.22, 0.03, 3.2),
			Color(0.86, 0.78, 0.48))


func _add_location(title: String, position: Vector3, size: Vector3,
		building_color: Color, sign_color: Color) -> void:
	_add_box(title, position + Vector3(0, size.y / 2.0, 0), size, building_color)
	_add_sign(title, position + Vector3(0, size.y + 1.2, size.z / 2.0), sign_color)


func _add_sign(title: String, position: Vector3, color: Color) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.position = position
	sign.font_size = 34
	sign.outline_size = 9
	sign.modulate = color
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)


func _add_box(node_name: String, position: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	add_child(mesh_instance)


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	connection_panel = PanelContainer.new()
	connection_panel.position = Vector2(18, 18)
	connection_panel.custom_minimum_size = Vector2(320, 0)
	root.add_child(connection_panel)
	var connection_box := VBoxContainer.new()
	connection_panel.add_child(connection_box)

	var title := Label.new()
	title.text = "THE LEGENDS ROLE PLAY  |  CITY RP"
	connection_box.add_child(title)
	name_entry = LineEdit.new()
	name_entry.placeholder_text = "Character name"
	name_entry.text = "Citizen"
	connection_box.add_child(name_entry)
	address_entry = LineEdit.new()
	address_entry.placeholder_text = "Server IP"
	address_entry.text = "127.0.0.1"
	connection_box.add_child(address_entry)
	var buttons := HBoxContainer.new()
	connection_box.add_child(buttons)
	var host_button := Button.new()
	host_button.text = "Host"
	host_button.pressed.connect(_host_game)
	buttons.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "Join"
	join_button.pressed.connect(_join_game)
	buttons.add_child(join_button)
	status_label = Label.new()
	status_label.text = "Host a local game or enter a server address."
	connection_box.add_child(status_label)

	var chat_panel := PanelContainer.new()
	chat_panel.anchor_left = 0.0
	chat_panel.anchor_top = 1.0
	chat_panel.anchor_right = 0.0
	chat_panel.anchor_bottom = 1.0
	chat_panel.offset_left = 18
	chat_panel.offset_top = -184
	chat_panel.offset_right = 390
	chat_panel.offset_bottom = -18
	root.add_child(chat_panel)
	var chat_box := VBoxContainer.new()
	chat_panel.add_child(chat_box)
	var chat_title := Label.new()
	chat_title.text = "PROXIMITY ROLEPLAY CHAT"
	chat_box.add_child(chat_title)
	chat_log = Label.new()
	chat_log.text = "Welcome to the city. Press T to chat."
	chat_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_box.add_child(chat_log)
	chat_entry = LineEdit.new()
	chat_entry.placeholder_text = "Type a message and press Enter"
	chat_entry.text_submitted.connect(_send_chat)
	chat_box.add_child(chat_entry)

	var dispatch_panel := PanelContainer.new()
	dispatch_panel.anchor_left = 1.0
	dispatch_panel.anchor_top = 0.0
	dispatch_panel.anchor_right = 1.0
	dispatch_panel.anchor_bottom = 0.0
	dispatch_panel.offset_left = -340
	dispatch_panel.offset_top = 18
	dispatch_panel.offset_right = -18
	dispatch_panel.offset_bottom = 178
	root.add_child(dispatch_panel)
	var dispatch_box := VBoxContainer.new()
	dispatch_panel.add_child(dispatch_box)
	var dispatch_title := Label.new()
	dispatch_title.text = "POLICE DISPATCH  |  /job police"
	dispatch_box.add_child(dispatch_title)
	dispatch_log = Label.new()
	dispatch_log.text = "No active calls. Use /crime <report> to test dispatch."
	dispatch_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dispatch_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dispatch_box.add_child(dispatch_log)

	_add_touch_button(root, "▲", "move_forward", Vector2(92, -212))
	_add_touch_button(root, "◀", "move_left", Vector2(20, -140))
	_add_touch_button(root, "▼", "move_back", Vector2(92, -140))
	_add_touch_button(root, "▶", "move_right", Vector2(164, -140))
	var act_button := Button.new()
	act_button.text = "ACT"
	act_button.anchor_left = 1.0
	act_button.anchor_top = 1.0
	act_button.anchor_right = 1.0
	act_button.anchor_bottom = 1.0
	act_button.offset_left = -116
	act_button.offset_top = -150
	act_button.offset_right = -24
	act_button.offset_bottom = -58
	act_button.pressed.connect(_roleplay_action)
	root.add_child(act_button)
	var interaction_hint := Label.new()
	interaction_hint.text = "E / ACT: INTERACT"
	interaction_hint.anchor_left = 1.0
	interaction_hint.anchor_top = 1.0
	interaction_hint.anchor_right = 1.0
	interaction_hint.anchor_bottom = 1.0
	interaction_hint.offset_left = -230
	interaction_hint.offset_top = -42
	interaction_hint.offset_right = -20
	interaction_hint.offset_bottom = -12
	interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(interaction_hint)


func _add_touch_button(root: Control, text: String, action: String, offset: Vector2) -> void:
	var button := Button.new()
	button.text = text
	button.anchor_left = 0.0
	button.anchor_top = 1.0
	button.anchor_right = 0.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + 68
	button.offset_bottom = offset.y + 68
	button.button_down.connect(Input.action_press.bind(action))
	button.button_up.connect(Input.action_release.bind(action))
	root.add_child(button)


func _host_game() -> void:
	_start_server(false)
	if multiplayer.multiplayer_peer != null and multiplayer.is_server():
		_spawn_player(1, _requested_name())
		status_label.text = "Hosting on port %d. Share your public IP to invite players." % PORT


func _start_server(headless: bool) -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_PLAYERS)
	if error != OK:
		push_error("Could not start the roleplay server: %s" % error_string(error))
		if not headless:
			status_label.text = "Server failed to start (error %d)." % error
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if headless:
		print("THE LEGENDS ROLE PLAY dedicated server listening on UDP port %d" % PORT)


func _join_game() -> void:
	var host := address_entry.text.strip_edges()
	if host.is_empty():
		status_label.text = "Enter the server IP address first."
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host, PORT)
	if error != OK:
		status_label.text = "Could not connect (error %d)." % error
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	status_label.text = "Connecting to %s:%d..." % [host, PORT]


func _requested_name() -> String:
	var value := name_entry.text.strip_edges().left(16)
	return value if not value.is_empty() else "Citizen"


func _on_connected_to_server() -> void:
	status_label.text = "Connected. Welcome to the city."
	request_join.rpc_id(1, _requested_name())


func _on_connection_failed() -> void:
	status_label.text = "Connection failed. Check the address and server."
	multiplayer.multiplayer_peer = null


func _on_server_disconnected() -> void:
	status_label.text = "Disconnected from the server."
	multiplayer.multiplayer_peer = null
	for peer_id in players.keys():
		_remove_player(peer_id)


func _on_peer_connected(peer_id: int) -> void:
	rpc("spawn_player", peer_id, "Citizen")


func _on_peer_disconnected(peer_id: int) -> void:
	rpc("remove_player", peer_id)


@rpc("any_peer", "call_remote", "reliable")
func request_join(display_name: String) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if peer_id <= 1:
		return
	var safe_name := display_name.strip_edges().left(16)
	if safe_name.is_empty():
		safe_name = "Citizen"
	name_by_peer[peer_id] = safe_name
	if not job_by_peer.has(peer_id):
		job_by_peer[peer_id] = "Resident"
	if not players.has(peer_id):
		rpc("spawn_player", peer_id, safe_name)
	else:
		rpc("set_player_name", peer_id, safe_name, str(job_by_peer[peer_id]))


@rpc("any_peer", "call_remote", "unreliable")
func submit_input(direction: Vector2) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not players.has(peer_id):
		return
	input_by_peer[peer_id] = direction.limit_length(1.0)


@rpc("any_peer", "call_remote", "reliable")
func request_chat(text: String) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var message := text.strip_edges().left(100)
	if not players.has(peer_id) or message.is_empty():
		return
	var sender := str(name_by_peer.get(peer_id, "Citizen"))
	var line := "%s: %s" % [sender, message]
	_add_chat_line(line)
	rpc("receive_chat", line)


@rpc("any_peer", "call_remote", "reliable")
func request_job_change(job: String) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	_change_job(peer_id, job)


@rpc("any_peer", "call_remote", "reliable")
func request_crime_report(description: String) -> void:
	if not multiplayer.is_server():
		return
	_create_crime_report(multiplayer.get_remote_sender_id(), description)


@rpc("any_peer", "call_remote", "reliable")
func request_accept_call(call_id: int) -> void:
	if not multiplayer.is_server():
		return
	_accept_call(multiplayer.get_remote_sender_id(), call_id)


@rpc("authority", "call_local", "reliable")
func spawn_player(peer_id: int, display_name: String) -> void:
	if players.has(peer_id):
		return
	_spawn_player(peer_id, display_name)


@rpc("authority", "call_local", "reliable")
func remove_player(peer_id: int) -> void:
	_remove_player(peer_id)


@rpc("authority", "call_local", "reliable")
func set_player_name(peer_id: int, display_name: String, job: String) -> void:
	if players.has(peer_id):
		players[peer_id].set_display_name(display_name)
		players[peer_id].set_job(job)


@rpc("authority", "call_remote", "unreliable")
func sync_player(peer_id: int, player_position: Vector3, facing: float) -> void:
	if not players.has(peer_id):
		return
	players[peer_id].global_position = player_position
	players[peer_id].rotation.y = facing


@rpc("authority", "call_remote", "reliable")
func receive_chat(line: String) -> void:
	_add_chat_line(line)


@rpc("authority", "call_remote", "reliable")
func receive_dispatch(line: String) -> void:
	_add_dispatch_line(line)


func _spawn_player(peer_id: int, display_name: String) -> void:
	if players.has(peer_id):
		return
	var avatar := CharacterBody3D.new()
	avatar.set_script(AVATAR_SCRIPT)
	avatar.peer_id = peer_id
	avatar.display_name = display_name
	avatar.job_title = str(job_by_peer.get(peer_id, "Resident"))
	avatar.is_local_player = peer_id == multiplayer.get_unique_id()
	avatar.name = "Player_%d" % peer_id
	add_child(avatar)
	avatar.global_position = Vector3(float((peer_id % 4) * 2), 0.0, 4.0)
	players[peer_id] = avatar
	input_by_peer[peer_id] = Vector2.ZERO
	name_by_peer[peer_id] = display_name
	if not job_by_peer.has(peer_id):
		job_by_peer[peer_id] = "Resident"


func _remove_player(peer_id: int) -> void:
	if players.has(peer_id):
		players[peer_id].queue_free()
		players.erase(peer_id)
	input_by_peer.erase(peer_id)
	name_by_peer.erase(peer_id)
	job_by_peer.erase(peer_id)
	for call_id in active_calls.keys():
		if active_calls[call_id].get("assigned_to", 0) == peer_id:
			active_calls[call_id]["assigned_to"] = 0


func _simulate_players(delta: float) -> void:
	for peer_id in players:
		var avatar: CharacterBody3D = players[peer_id]
		var direction: Vector2 = input_by_peer.get(peer_id, Vector2.ZERO)
		var velocity := Vector3(direction.x, 0.0, direction.y) * PLAYER_SPEED
		avatar.velocity = velocity
		avatar.move_and_slide()
		avatar.global_position.x = clampf(avatar.global_position.x, -46.0, 46.0)
		avatar.global_position.z = clampf(avatar.global_position.z, -46.0, 46.0)
		if direction.length_squared() > 0.01:
			avatar.rotation.y = atan2(direction.x, direction.y)


func _broadcast_positions() -> void:
	for peer_id in players:
		var avatar: CharacterBody3D = players[peer_id]
		var position := avatar.global_position
		var facing := avatar.rotation.y
		if peer_id == 1:
			sync_player_local(peer_id, position, facing)
		sync_player.rpc(peer_id, position, facing)


func sync_player_local(peer_id: int, player_position: Vector3, facing: float) -> void:
	if players.has(peer_id):
		players[peer_id].global_position = player_position
		players[peer_id].rotation.y = facing


func _send_chat(text: String) -> void:
	var message := text.strip_edges().left(100)
	if message.is_empty() or multiplayer.multiplayer_peer == null:
		return
	if message.begins_with("/job "):
		_request_job_change(message.trim_prefix("/job ").strip_edges().to_lower())
		chat_entry.clear()
		chat_entry.release_focus()
		return
	if message.begins_with("/crime "):
		_request_crime_report(message.trim_prefix("/crime "))
		chat_entry.clear()
		chat_entry.release_focus()
		return
	if message.begins_with("/accept "):
		_request_accept_call(int(message.trim_prefix("/accept ").strip_edges()))
		chat_entry.clear()
		chat_entry.release_focus()
		return
	if multiplayer.is_server():
		var peer_id := multiplayer.get_unique_id()
		var line := "%s: %s" % [str(name_by_peer.get(peer_id, "Citizen")), message]
		_add_chat_line(line)
		rpc("receive_chat", line)
	else:
		request_chat.rpc_id(1, message)
	chat_entry.clear()
	chat_entry.release_focus()


func _add_chat_line(line: String) -> void:
	if chat_log:
		var lines := (chat_log.text + "\n" + line).split("\n")
		chat_log.text = "\n".join(lines.slice(maxi(0, lines.size() - 5)))


func _add_dispatch_line(line: String) -> void:
	if dispatch_log:
		var lines := (dispatch_log.text + "\n" + line).split("\n")
		dispatch_log.text = "\n".join(lines.slice(maxi(0, lines.size() - 5)))


func _request_job_change(job: String) -> void:
	if multiplayer.is_server():
		_change_job(multiplayer.get_unique_id(), job)
	else:
		request_job_change.rpc_id(1, job)


func _change_job(peer_id: int, job: String) -> void:
	if not players.has(peer_id):
		return
	var job_title := "Police Officer" if job == "police" else "Resident"
	job_by_peer[peer_id] = job_title
	rpc("set_player_name", peer_id, str(name_by_peer.get(peer_id, "Citizen")), job_title)
	_add_chat_line("%s is now a %s." % [str(name_by_peer.get(peer_id, "Citizen")), job_title])
	rpc("receive_chat", "%s is now a %s." % [str(name_by_peer.get(peer_id, "Citizen")), job_title])


func _request_crime_report(description: String) -> void:
	if multiplayer.is_server():
		_create_crime_report(multiplayer.get_unique_id(), description)
	else:
		request_crime_report.rpc_id(1, description)


func _create_crime_report(peer_id: int, description: String) -> void:
	if not players.has(peer_id):
		return
	var details := description.strip_edges().left(80)
	if details.is_empty():
		return
	var call_id := next_call_id
	next_call_id += 1
	var avatar: CharacterBody3D = players[peer_id]
	active_calls[call_id] = {
		"caller": str(name_by_peer.get(peer_id, "Citizen")),
		"description": details,
		"position": avatar.global_position,
		"assigned_to": 0
	}
	var line := "#%d  %s  |  %s  |  X %.0f, Z %.0f" % [
		call_id,
		str(name_by_peer.get(peer_id, "Citizen")),
		details,
		avatar.global_position.x,
		avatar.global_position.z
	]
	_add_dispatch_line(line)
	rpc("receive_dispatch", line)


func _request_accept_call(call_id: int) -> void:
	if multiplayer.is_server():
		_accept_call(multiplayer.get_unique_id(), call_id)
	else:
		request_accept_call.rpc_id(1, call_id)


func _accept_call(peer_id: int, call_id: int) -> void:
	if str(job_by_peer.get(peer_id, "")) != "Police Officer" or not active_calls.has(call_id):
		return
	var report: Dictionary = active_calls[call_id]
	if report["assigned_to"] != 0:
		return
	report["assigned_to"] = peer_id
	var line := "%s accepted call #%d (%s)." % [
		str(name_by_peer.get(peer_id, "Officer")),
		call_id,
		str(report["description"])
	]
	_add_dispatch_line(line)
	rpc("receive_dispatch", line)


func _roleplay_action() -> void:
	if multiplayer.multiplayer_peer == null:
		status_label.text = "Connect to a server to roleplay."
		return
	if multiplayer.is_server():
		_interact_at_landmark(multiplayer.get_unique_id())
	else:
		request_landmark_interaction.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func request_landmark_interaction() -> void:
	if multiplayer.is_server():
		_interact_at_landmark(multiplayer.get_remote_sender_id())


func _interact_at_landmark(peer_id: int) -> void:
	if not players.has(peer_id):
		return
	var avatar: CharacterBody3D = players[peer_id]
	if avatar.global_position.y < -1.0:
		avatar.global_position = Vector3(0, 0, 31)
		_broadcast_positions()
		_broadcast_roleplay_line("%s left the underground market." % str(name_by_peer.get(peer_id, "Citizen")))
		return

	var landmarks := {
		"Police Headquarters": Vector3(-35, 0, -40),
		"FBI Field Office": Vector3(35, 0, -40),
		"BRI Unit": Vector3(0, 0, -40),
		"Mafia HQ": Vector3(-35, 0, 40),
		"Gang HQ": Vector3(35, 0, 40),
		"Hidden Villa": Vector3(0, 0, 40)
	}
	for landmark in landmarks:
		if avatar.global_position.distance_to(landmarks[landmark]) < 12.0:
			if landmark == "Hidden Villa":
				avatar.global_position = Vector3(0, -3.0, 40)
				_broadcast_positions()
				_broadcast_roleplay_line("%s entered the hidden villa cellar." % str(name_by_peer.get(peer_id, "Citizen")))
			else:
				_broadcast_roleplay_line("%s entered %s." % [
					str(name_by_peer.get(peer_id, "Citizen")),
					landmark
				])
			return
	_broadcast_roleplay_line("%s looks around the city." % str(name_by_peer.get(peer_id, "Citizen")))


func _broadcast_roleplay_line(line: String) -> void:
	_add_chat_line(line)
	rpc("receive_chat", line)
